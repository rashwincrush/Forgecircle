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
  tenantId?: string | null;
  jsonMode?: boolean;
  maxTokens?: number;
  temperature?: number;
}

// P0 fix: Per-tenant AI quota tracking + global rate limiting
// Prevents one tenant from exhausting the AI budget for all tenants.
// P0-9 reverse audit fix: Quota is now persisted in the ai_tenant_quota table
// so it survives isolate restarts and is shared across all isolates.
const DEFAULT_TENANT_DAILY_LIMIT = 500; // AI calls per tenant per day
const DEFAULT_GLOBAL_PER_MINUTE_LIMIT = 60; // Global AI calls per minute across all tenants
const GLOBAL_RATE_WINDOW_MS = 60_000; // 1 minute rolling window

// In-memory global rate limiter (per Deno isolate) — fast path for burst protection.
// Per-isolate is sufficient for burst limiting since requests are distributed across isolates.
const globalCallTimestamps: number[] = [];

// In-memory cache for tenant quota — used as a fast-path before hitting the DB.
// The DB is the source of truth; this cache just avoids a round-trip on every call.
const tenantCallCache: Map<string, { count: number; date: string }> = new Map();

function checkGlobalRateLimit(): boolean {
  const now = Date.now();
  // Prune timestamps outside the window
  while (globalCallTimestamps.length > 0 && globalCallTimestamps[0] < now - GLOBAL_RATE_WINDOW_MS) {
    globalCallTimestamps.shift();
  }
  const globalLimit = parseInt(Deno.env.get('AI_GLOBAL_RATE_LIMIT_PER_MINUTE') || String(DEFAULT_GLOBAL_PER_MINUTE_LIMIT), 10);
  if (globalCallTimestamps.length >= globalLimit) {
    return false;
  }
  globalCallTimestamps.push(now);
  return true;
}

/**
 * P0-9 reverse audit fix: Persistent per-tenant quota check using the DB.
 * Uses the ai_tenant_quota table as the source of truth.
 * Atomically increments the count via UPSERT to handle concurrent isolates.
 */
async function checkTenantQuotaPersistent(tenantId: string | null | undefined): Promise<{ allowed: boolean; remaining: number; limit: number }> {
  if (!tenantId) {
    // Anonymous calls (no tenant) — allow but don't track quota
    return { allowed: true, remaining: Infinity, limit: 0 };
  }

  const tenantLimit = parseInt(Deno.env.get('AI_TENANT_DAILY_LIMIT') || String(DEFAULT_TENANT_DAILY_LIMIT), 10);
  const today = new Date().toISOString().slice(0, 10); // YYYY-MM-DD

  // Check in-memory cache first (fast path)
  const cached = tenantCallCache.get(tenantId);
  if (cached && cached.date === today && cached.count >= tenantLimit) {
    return { allowed: false, remaining: 0, limit: tenantLimit };
  }

  const supabaseUrl = Deno.env.get('SUPABASE_URL');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  if (!supabaseUrl || !serviceKey) {
    // If DB not configured, fall back to in-memory only
    return checkTenantQuotaInMemory(tenantId, tenantLimit, today);
  }

  try {
    // Atomic UPSERT: increment count for today, starting at 0 if new row.
    // Uses PostgREST's Prefer header for upsert behavior.
    const resp = await fetch(`${supabaseUrl}/rest/v1/rpc/increment_ai_tenant_quota`, {
      method: 'POST',
      headers: {
        'apikey': serviceKey,
        'Authorization': `Bearer ${serviceKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({ p_tenant_id: tenantId, p_daily_limit: tenantLimit }),
    });

    if (!resp.ok) {
      // DB error — fall back to in-memory
      console.warn(`[llmProxy] Quota DB check failed (${resp.status}), using in-memory fallback`);
      return checkTenantQuotaInMemory(tenantId, tenantLimit, today);
    }

    const result = await resp.json();
    const newCount = result?.new_count ?? 0;
    const allowed = result?.allowed ?? true;

    // Update cache
    tenantCallCache.set(tenantId, { count: newCount, date: today });

    return {
      allowed,
      remaining: Math.max(0, tenantLimit - newCount),
      limit: tenantLimit,
    };
  } catch (err) {
    console.warn(`[llmProxy] Quota DB check error, using in-memory fallback:`, err);
    return checkTenantQuotaInMemory(tenantId, tenantLimit, today);
  }
}

/**
 * In-memory fallback for quota checking when DB is unavailable.
 * Less reliable but provides defense-in-depth within a single isolate.
 */
function checkTenantQuotaInMemory(tenantId: string, tenantLimit: number, today: string): { allowed: boolean; remaining: number; limit: number } {
  let entry = tenantCallCache.get(tenantId);
  if (!entry || entry.date !== today) {
    entry = { count: 0, date: today };
    tenantCallCache.set(tenantId, entry);
  }

  if (entry.count >= tenantLimit) {
    return { allowed: false, remaining: 0, limit: tenantLimit };
  }

  entry.count++;
  return { allowed: true, remaining: tenantLimit - entry.count, limit: tenantLimit };
}

// Synchronous wrapper for backward compatibility (now async — callers must await)
async function checkTenantQuota(tenantId: string | null | undefined): Promise<{ allowed: boolean; remaining: number; limit: number }> {
  return checkTenantQuotaPersistent(tenantId);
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
const MAX_RETRIES_PER_PROVIDER = 2; // P0 fix: retry transient failures before moving to next provider
const RETRY_BACKOFF_MS = 500; // Initial backoff, doubles each retry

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
    tenantId = null,
    jsonMode = true,
    maxTokens = DEFAULT_MAX_TOKENS,
    temperature = DEFAULT_TEMPERATURE,
  } = params;

  // P0 fix: Global rate limit — prevents coordinated attacks from exhausting AI budget
  if (!checkGlobalRateLimit()) {
    console.warn(`[llmProxy] Global rate limit exceeded for feature=${feature} userId=${userId}`);
    await logAIUsage({
      userId,
      feature,
      provider: 'none',
      model: 'none',
      status: 'error',
      fallbackUsed: true,
      error: 'global_rate_limit_exceeded',
      extraMetadata: { tenantId },
    });
    return {
      content: '',
      provider: 'none',
      model: 'none',
      fallbackUsed: true,
      error: 'AI service is busy. Please try again in a moment.',
    };
  }

  // P0 fix: Per-tenant quota — prevents one tenant from exhausting budget for all
  // P0-9 reverse audit fix: now async (DB-backed persistent quota)
  const quota = await checkTenantQuota(tenantId);
  if (!quota.allowed) {
    console.warn(`[llmProxy] Tenant quota exceeded for tenant=${tenantId} feature=${feature} userId=${userId}`);
    await logAIUsage({
      userId,
      feature,
      provider: 'none',
      model: 'none',
      status: 'error',
      fallbackUsed: true,
      error: 'tenant_quota_exceeded',
      extraMetadata: { tenantId, limit: quota.limit },
    });
    return {
      content: '',
      provider: 'none',
      model: 'none',
      fallbackUsed: true,
      error: 'Your tenant has reached its daily AI usage limit. Please contact your administrator.',
    };
  }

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

    // P0 fix: Retry transient failures before recording a circuit breaker failure.
    // Only retry on 5xx and network errors — 4xx are permanent (bad request, auth).
    let providerSucceeded = false;
    for (let attempt = 0; attempt <= MAX_RETRIES_PER_PROVIDER && !providerSucceeded; attempt++) {
      try {
        // P1-SEC: Validate endpoint before fetching (SSRF defense-in-depth)
        if (!validateLlmEndpoint(provider.endpoint)) {
          console.error(`[llmProxy] Blocked invalid endpoint for ${provider.name}: ${provider.endpoint}`);
          break; // Skip to next provider — don't retry invalid endpoint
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
          // 4xx errors are permanent — don't retry, move to next provider
          if (response.status >= 400 && response.status < 500) {
            recordFailure(provider);
            console.warn(`[llmProxy] ${provider.name} permanent failure (${response.status}): ${err.message}`);
            lastError = err;
            break; // Don't retry 4xx — move to next provider
          }
          // 5xx errors are transient — retry with backoff
          if (attempt < MAX_RETRIES_PER_PROVIDER) {
            const backoff = RETRY_BACKOFF_MS * Math.pow(2, attempt);
            console.warn(`[llmProxy] ${provider.name} transient failure (${response.status}), retrying in ${backoff}ms (attempt ${attempt + 1}/${MAX_RETRIES_PER_PROVIDER})`);
            await new Promise(resolve => setTimeout(resolve, backoff));
            continue;
          }
          // Exhausted retries — record failure and move to next provider
          recordFailure(provider);
          console.warn(`[llmProxy] ${provider.name} failed after ${MAX_RETRIES_PER_PROVIDER + 1} attempts: ${err.message}`);
          lastError = err;
          break;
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
          extraMetadata: { tenantId },
        });

        providerSucceeded = true;
        return result;
      } catch (err) {
        // Network error, timeout, or abort — transient, retry with backoff
        if (attempt < MAX_RETRIES_PER_PROVIDER) {
          const backoff = RETRY_BACKOFF_MS * Math.pow(2, attempt);
          console.warn(`[llmProxy] ${provider.name} network error, retrying in ${backoff}ms (attempt ${attempt + 1}/${MAX_RETRIES_PER_PROVIDER}): ${(err as Error).message}`);
          await new Promise(resolve => setTimeout(resolve, backoff));
          continue;
        }
        // Exhausted retries — record failure and move to next provider
        recordFailure(provider);
        console.warn(`[llmProxy] ${provider.name} error after ${MAX_RETRIES_PER_PROVIDER + 1} attempts: ${(err as Error).message}`);
        lastError = err as Error;
        break;
      }
    }
  }

  // All providers failed
  throw new Error(
    `All LLM providers failed. Last error: ${lastError?.message || "unknown"}. ` +
    `Checked: ${providers.map(p => p.name).join(", ")}. ` +
    `Circuits open: ${providers.filter(p => p.circuitOpen).map(p => p.name).join(", ") || "none"}`
  );
}
