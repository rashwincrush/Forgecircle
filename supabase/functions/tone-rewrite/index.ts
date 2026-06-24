// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { text, tone, userId, context } = await req.json();
    if (!text?.trim()) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing text to rewrite' }), {
        status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    // Rate limit: max 20 calls/minute per user
    if (userId) {
      const limit = await checkRateLimit('tone-rewrite', userId, 20);
      if (!limit.allowed) {
        return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
          status: 429, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        });
      }
    }

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a tone rewriter for an Indian alumni networking platform.
Rewrite the following text in a "${tone || 'professional'}" tone for a ${context || 'message'} context.
Return STRICT JSON only (no markdown):
{
  "rewritten": "the rewritten text",
  "changesMade": "brief note on what changed (e.g., 'Made more formal', 'Softened tone')"
}
Keep the same meaning. Do not add new facts. Keep it concise.

Original text: """${text}"""`,
      },
    ];

    const result = await callLLM({
      feature: 'tone-rewrite',
      messages,
      userId,
      jsonMode: true,
    });

    if (!result.parsedJson) {
      throw new Error('AI response was not valid JSON');
    }

    if (!validateRequiredFields(result.parsedJson, ['rewritten', 'changesMade'])) {
      throw new Error('AI response missing required fields');
    }

    const output = {
      rewritten: result.parsedJson.rewritten,
      changesMade: result.parsedJson.changesMade,
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
        provider: result.provider,
        model: result.model,
      },
    };

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('tone-rewrite error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not rewrite right now. Your original text is great.' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
