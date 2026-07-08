// _shared/llmProxy.ts
// Unified LLM proxy for Edge Functions.
// Routes calls to Groq (primary) with structured error handling and JSON parsing.
// Created: 2026-07-08 — fixes 6 broken Edge Functions that imported this module.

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

const DEFAULT_MODEL = "llama-3.3-70b-versatile";
const DEFAULT_MAX_TOKENS = 2000;
const DEFAULT_TEMPERATURE = 0.3;

/**
 * Calls the LLM (Groq) with the given messages and returns parsed JSON.
 * Falls back to a raw response if JSON parsing fails.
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

  const apiKey = Deno.env.get("GROQ_API_KEY");
  if (!apiKey) {
    throw new Error("GROQ_API_KEY environment variable not set");
  }

  const model = DEFAULT_MODEL;
  const provider = "groq";

  console.log(`[llmProxy] feature=${feature} userId=${userId} messages=${messages.length} jsonMode=${jsonMode}`);

  const body: Record<string, any> = {
    model,
    messages,
    temperature,
    max_tokens: maxTokens,
  };

  if (jsonMode) {
    body.response_format = { type: "json_object" };
  }

  const response = await fetch("https://api.groq.com/openai/v1/chat/completions", {
    method: "POST",
    headers: {
      Authorization: `Bearer ${apiKey}`,
      "Content-Type": "application/json",
    },
    body: JSON.stringify(body),
  });

  if (!response.ok) {
    const errorBody = await response.json().catch(() => ({}));
    throw new Error(
      `Groq API error ${response.status}: ${errorBody?.error?.message || response.statusText}`
    );
  }

  const data = await response.json();
  const content = data.choices?.[0]?.message?.content ?? "";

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
    // If JSON parse fails and jsonMode was requested, return null parsedJson
    // so the caller can handle the error appropriately
    console.warn(`[llmProxy] JSON parse failed for feature=${feature}, returning raw content`);
  }

  return {
    parsedJson,
    raw: content,
    fallbackUsed: false,
    provider,
    model,
  };
}
