import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

async function callGroq(prompt: string, model: string, temperature = 0.4, maxTokens = 800): Promise<any> {
  const apiKey = Deno.env.get('GROQ_API_KEY');
  if (!apiKey) throw new Error('GROQ_API_KEY not configured');
  const response = await fetch('https://api.groq.com/openai/v1/chat/completions', {
    method: 'POST',
    headers: { Authorization: `Bearer ${apiKey}`, 'Content-Type': 'application/json' },
    body: JSON.stringify({ model, messages: [{ role: 'user', content: prompt }], temperature, max_tokens: maxTokens }),
  });
  if (!response.ok) throw new Error(`Groq error ${response.status}`);
  const data = await response.json();
  const content = data.choices?.[0]?.message?.content?.trim();
  if (!content) throw new Error('Empty response from Groq');
  const cleaned = content.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/\s*```$/i, '').trim();
  try { return JSON.parse(cleaned); } catch { return { raw: content }; }
}

const GROQ_MODEL = 'llama-3.1-8b-instant';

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
      const oneMinuteAgo = new Date(Date.now() - 60000).toISOString();
      const { count } = await supabase
        .from('ai_usage_logs').select('*', { count: 'exact', head: true })
        .eq('user_id', userId).eq('feature', 'tone-rewrite').gte('created_at', oneMinuteAgo);
      if ((count ?? 0) >= 20) {
        return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
          status: 429, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
        });
      }
    }

    const prompt = `You are a tone rewriter for an Indian alumni networking platform.
Rewrite the following text in a "${tone || 'professional'}" tone for a ${context || 'message'} context.
Return STRICT JSON only (no markdown):
{
  "rewritten": "the rewritten text",
  "changesMade": "brief note on what changed (e.g., 'Made more formal', 'Softened tone')"
}
Keep the same meaning. Do not add new facts. Keep it concise.

Original text: """${text}"""`;

    const result = await callGroq(prompt, GROQ_MODEL);

    if (userId) {
      await supabase.from('ai_usage_logs').insert({
        user_id: userId, feature: 'tone-rewrite', action: 'rewrite',
        model_used: GROQ_MODEL, status: 'success',
        metadata: { tone, context, original_length: text.length },
      });
    }

    return new Response(JSON.stringify(result), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('tone-rewrite error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not rewrite right now. Your original text is great.' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
