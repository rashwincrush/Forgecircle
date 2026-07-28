// @ts-nocheck — Deno Edge Function module. IDE TS server cannot resolve jsr: imports or Deno globals.
// _shared/llmProxy.ts
// Unified LLM proxy for Edge Functions.
// Routes calls to Groq (primary) → OpenRouter (fallback 1) → Cerebras (fallback 2)
// with circuit breaker pattern and structured error handling.
//
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.
// Updated: 2026-07-23 — P1 security: multi-provider fallback + circuit breaker.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";

// P0-SEC: Centralized AI usage logging — all LLM calls and AI outputs logged for audit trail
export async function logAIUsage(params: {
  userId: string | null;
  feature: string;
  provider: string;
  model: string;
  status: 'success' | 'error';
  fallbackUsed: boolean;
  action?: string;
  outputSummary?: string;
  extraMetadata?: Record<string, any>;
  error?: string;
}): Promise<void> {
  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL');
    const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    if (!supabaseUrl || !serviceKey) return;
    const body: Record<string, any> = {
      user_id: params.userId,
      feature: params.feature,
      action: params.action ?? 'llm_call',
      model_used: params.model,
      status: params.status,
      ...(params.outputSummary ? { output_summary: params.outputSummary.slice(0, 500) } : {}),
      metadata: {
        provider: params.provider,
        fallback_used: params.fallbackUsed,
        ...(params.error && { error: params.error.slice(0, 200) }),
        ...(params.extraMetadata || {}),
      },
    };
    await fetch(`${supabaseUrl}/rest/v1/ai_usage_logs`, {
      method: 'POST',
      headers: {
        'apikey': serviceKey,
        'Authorization': `Bearer ${serviceKey}`,
        'Content-Type': 'application/json',
        'Prefer': 'return=minimal',
      },
      body: JSON.stringify(body),
    });
  } catch {
    // Non-blocking — don't fail the LLM call if logging fails
  }
}

export interface LLMMessage {
  role: "system" | "user" | "assistant";
  content: string;
}

export interface LLMCallParams {
  feature: string;
  messages: LLMMessage[];
  userId: string | null;
  jsonMode?: boolean;
  maxTokens?: number;
  temperature?: number;
}

export interface LLMCallResult {
  parsedJson: any;
  raw: string;
  fallbackUsed: boolean;
  provider: string;
  model: string;
}

interface ProviderConfig {
  name: string;
  apiKeyEnv: string;
  endpoint: string;
  model: string;
  circuitOpen: boolean;
  failureCount: number;
  lastFailureTime: number;
}

const CIRCUIT_BREAKER_THRESHOLD = 3;
const CIRCUIT_BREAKER_RESET_MS = 60_000; // 1 min cooldown

// P1-SEC: SSRF protection — allowlist of valid LLM provider domains
const ALLOWED_LLM_DOMAINS = new Set([
  'api.groq.com',
  'openrouter.ai',
  'api.cerebras.ai',
]);

function validateLlmEndpoint(endpoint: string): boolean {
  try {
    const parsed = new URL(endpoint);
    return ALLOWED_LLM_DOMAINS.has(parsed.hostname) && parsed.protocol === 'https:';
  } catch {
    return false;
  }
}

const providers: ProviderConfig[] = [
  {
    name: "groq",
    apiKeyEnv: "GROQ_API_KEY",
    endpoint: "https://api.groq.com/openai/v1/chat/completions",
    model: "llama-3.3-70b-versatile",
    circuitOpen: false,
    failureCount: 0,
    lastFailureTime: 0,
  },
  {
    name: "openrouter",
    apiKeyEnv: "OPENROUTER_API_KEY",
    endpoint: "https://openrouter.ai/api/v1/chat/completions",
    model: "meta-llama/llama-3.3-70b-instruct",
    circuitOpen: false,
    failureCount: 0,
    lastFailureTime: 0,
  },
  {
    name: "cerebras",
    apiKeyEnv: "CEREBRAS_API_KEY",
    endpoint: "https://api.cerebras.ai/v1/chat/completions",
    model: "llama-3.3-70b",
    circuitOpen: false,
    failureCount: 0,
    lastFailureTime: 0,
  },
];

function isCircuitOpen(p: ProviderConfig): boolean {
  if (!p.circuitOpen) return false;
  // Auto-reset after cooldown
  if (Date.now() - p.lastFailureTime > CIRCUIT_BREAKER_RESET_MS) {
    p.circuitOpen = false;
    p.failureCount = 0;
    return false;
  }
  return true;
}

function recordFailure(p: ProviderConfig) {
  p.failureCount++;
  p.lastFailureTime = Date.now();
  if (p.failureCount >= CIRCUIT_BREAKER_THRESHOLD) {
    p.circuitOpen = true;
    console.warn(`[llmProxy] Circuit breaker opened for ${p.name} after ${p.failureCount} failures`);
  }
}

function recordSuccess(p: ProviderConfig) {
  p.failureCount = 0;
  p.circuitOpen = false;
}

const DEFAULT_MAX_TOKENS = 2000;
const DEFAULT_TEMPERATURE = 0.3;
const MAX_MESSAGE_LENGTH = 50000; // Max chars per message content
const MAX_MESSAGES = 50; // Max messages per request
const VALID_ROLES = new Set(['system', 'user', 'assistant', 'function', 'tool']);

// P0-SEC: Prompt injection patterns to detect and reject
const INJECTION_PATTERNS = [
  /ignore\s+(all\s+)?(previous|prior|above)\s+instructions/i,
  /disregard\s+(all\s+)?(previous|prior|above)\s+(instructions|prompts|rules)/i,
  /you\s+are\s+now\s+(a|an)\s+/i, // "you are now a different AI"
  /system\s*:\s*you\s+/i,
  /\[SYSTEM\]|\[ADMIN\]|\[ROOT\]/i,
  /reveal\s+(your|the)\s+(system\s+)?prompt/i,
  /show\s+me\s+your\s+(instructions|rules|prompt)/i,
];

/**
 * Validates and sanitizes messages before sending to LLM provider.
 * Returns null if messages pass validation, or an error message string.
 */
function validateMessages(messages: any[]): string | null {
  if (!Array.isArray(messages) || messages.length === 0) {
    return 'Messages array is empty or invalid';
  }
  if (messages.length > MAX_MESSAGES) {
    return `Too many messages (${messages.length}), max ${MAX_MESSAGES}`;
  }
  for (let i = 0; i < messages.length; i++) {
    const msg = messages[i];
    if (!msg || typeof msg !== 'object') {
      return `Message ${i} is not a valid object`;
    }
    if (!msg.role || !VALID_ROLES.has(msg.role)) {
      return `Message ${i} has invalid role: ${msg.role}`;
    }
    if (typeof msg.content !== 'string') {
      return `Message ${i} content is not a string`;
    }
    if (msg.content.length > MAX_MESSAGE_LENGTH) {
      return `Message ${i} content exceeds max length (${msg.content.length} > ${MAX_MESSAGE_LENGTH})`;
    }
    // P0-SEC: Check for prompt injection in user AND system messages
    // System messages can also be manipulated if user input is concatenated into them
    if (msg.role === 'user' || msg.role === 'system') {
      for (const pattern of INJECTION_PATTERNS) {
        if (pattern.test(msg.content)) {
          console.warn(`[llmProxy] Prompt injection detected in ${msg.role} message ${i}: ${pattern.source}`);
          return `Potential prompt injection detected in ${msg.role} input`;
        }
      }
    }
  }
  return null;
}

/**
 * Calls the LLM with multi-provider fallback and circuit breaker.
 * Tries providers in order: Groq → OpenRouter → Cerebras.
 * If a provider's circuit breaker is open, it is skipped.
 */
export async function callLLM(params: LLMCallParams): Promise<LLMCallResult> {
  const {
    feature,
    messages,
    userId,
    jsonMode = true,
    maxTokens = DEFAULT_MAX_TOKENS,
    temperature = DEFAULT_TEMPERATURE,
  } = params;

  // P0-SEC: Validate messages before sending to LLM
  const validationError = validateMessages(messages);
  if (validationError) {
    console.error(`[llmProxy] Validation failed: ${validationError}`);
    return {
      content: '',
      provider: 'none',
      model: 'none',
      fallbackUsed: true,
      error: validationError,
    };
  }

  console.log(`[llmProxy] feature=${feature} userId=${userId} messages=${messages.length} jsonMode=${jsonMode}`);

  const body: Record<string, any> = {
    messages,
    temperature,
    max_tokens: maxTokens,
  };

  if (jsonMode) {
    body.response_format = { type: "json_object" };
  }

  let lastError: Error | null = null;

  for (const provider of providers) {
    if (isCircuitOpen(provider)) {
      console.log(`[llmProxy] Skipping ${provider.name} — circuit breaker open`);
      continue;
    }

    const apiKey = Deno.env.get(provider.apiKeyEnv);
    if (!apiKey) {
      continue; // Provider not configured, skip
    }

    const providerBody = { ...body, model: provider.model };

    try {
      // P1-SEC: Validate endpoint before fetching (SSRF defense-in-depth)
      if (!validateLlmEndpoint(provider.endpoint)) {
        console.error(`[llmProxy] Blocked invalid endpoint for ${provider.name}: ${provider.endpoint}`);
        continue;
      }
      const response = await fetch(provider.endpoint, {
        method: "POST",
        headers: {
          Authorization: `Bearer ${apiKey}`,
          "Content-Type": "application/json",
          ...(provider.name === "openrouter" && {
            "HTTP-Referer": Deno.env.get("SUPABASE_URL") || "https://forgecircle.app",
            "X-Title": "ForgeCircle",
          }),
        },
        body: JSON.stringify(providerBody),
        signal: AbortSignal.timeout(30_000), // 30s timeout
      });

      if (!response.ok) {
        const errorBody = await response.json().catch(() => ({}));
        const err = new Error(
          `${provider.name} API error ${response.status}: ${errorBody?.error?.message || response.statusText}`
        );
        recordFailure(provider);
        console.warn(`[llmProxy] ${provider.name} failed: ${err.message}`);
        lastError = err;
        continue;
      }

      const data = await response.json();
      const content = data.choices?.[0]?.message?.content ?? "";

      recordSuccess(provider);

      // Attempt JSON parse — strip markdown fences if present
      const cleaned = content
        .replace(/^```json\s*/i, "")
        .replace(/^```\s*/i, "")
        .replace(/\s*```$/i, "")
        .trim();

      let parsedJson: any = null;
      try {
        parsedJson = JSON.parse(cleaned);
      } catch {
        console.warn(`[llmProxy] JSON parse failed for feature=${feature}, returning raw content`);
      }

      // P0-SEC: Log AI usage for audit trail
      const result = {
        parsedJson,
        raw: content,
        fallbackUsed: provider.name !== "groq",
        provider: provider.name,
        model: provider.model,
      };
      await logAIUsage({
        userId,
        feature,
        provider: provider.name,
        model: provider.model,
        status: 'success',
        fallbackUsed: result.fallbackUsed,
      });

      return result;
    } catch (err) {
      recordFailure(provider);
      console.warn(`[llmProxy] ${provider.name} error: ${(err as Error).message}`);
      lastError = err as Error;
      continue;
    }
  }

  // All providers failed
  throw new Error(
    `All LLM providers failed. Last error: ${lastError?.message || "unknown"}. ` +
    `Checked: ${providers.map(p => p.name).join(", ")}. ` +
    `Circuits open: ${providers.filter(p => p.circuitOpen).map(p => p.name).join(", ") || "none"}`
  );
}
