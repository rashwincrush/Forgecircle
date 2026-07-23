// @ts-nocheck — Deno Edge Function module. IDE TS server cannot resolve jsr: imports or Deno globals.
// _shared/llmProxy.ts
// Unified LLM proxy for Edge Functions.
// Routes calls to Groq (primary) → OpenRouter (fallback 1) → Cerebras (fallback 2)
// with circuit breaker pattern and structured error handling.
//
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.
// Updated: 2026-07-23 — P1 security: multi-provider fallback + circuit breaker.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";

export interface LLMMessage {
  role: "system" | "user" | "assistant";
  content: string;
}

export interface LLMCallParams {
  feature: string;
  messages: LLMMessage[];
  userId: string;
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

      return {
        parsedJson,
        raw: content,
        fallbackUsed: provider.name !== "groq",
        provider: provider.name,
        model: provider.model,
      };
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
