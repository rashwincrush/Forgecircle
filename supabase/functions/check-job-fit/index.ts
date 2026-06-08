import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

async function callGroq(prompt: string, model: string, temperature = 0.3, maxTokens = 1000): Promise<any> {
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

const GROQ_MODEL = 'llama-3.3-70b-versatile';

serve(async (req) => {
  if (req.method === 'OPTIONS') return new Response('ok', { headers: corsHeaders });

  try {
    const { jobId, userId } = await req.json();
    if (!jobId || !userId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing jobId or userId' }), {
        status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    // Rate limit: max 10 calls/minute per user
    const oneMinuteAgo = new Date(Date.now() - 60000).toISOString();
    const { count } = await supabase
      .from('ai_usage_logs').select('*', { count: 'exact', head: true })
      .eq('user_id', userId).eq('feature', 'check-job-fit').gte('created_at', oneMinuteAgo);
    if ((count ?? 0) >= 10) {
      return new Response(JSON.stringify({ fallback: true, message: "You've reached the rate limit. Try again later." }), {
        status: 429, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const { data: job, error: jobErr } = await supabase.from('jobs')
      .select('id, title, company, description, requirements, skills, location, salary_min, salary_max')
      .eq('id', jobId).single();
    if (jobErr || !job) throw new Error('Job not found');

    const { data: profile, error: profileErr } = await supabase.from('profiles')
      .select('id, headline, bio, skills, department, graduation_year, current_job_title, company_name, location')
      .eq('id', userId).single();
    if (profileErr || !profile) throw new Error('Profile not found');

    const prompt = `You are a career advisor for an Indian alumni platform. Compare the candidate profile to the job requirements. Return STRICT JSON only (no markdown):
{
  "matchPercentage": 75,
  "matchedSkills": ["skill1"],
  "missingSkills": ["skill1"],
  "suggestedActions": ["action1"],
  "confidence": "high",
  "summary": "1-2 encouraging sentences."
}
Frame missing skills as growth opportunities. Never say unqualified.
Candidate: ${JSON.stringify(profile)}
Job: ${JSON.stringify(job)}`;

    const result = await callGroq(prompt, GROQ_MODEL);

    // FIXED: Changed feature name from 'career_fit_copilot' to 'check-job-fit'
    await supabase.from('ai_usage_logs').insert({
      user_id: userId, feature: 'check-job-fit', action: 'check_fit',
      model_used: GROQ_MODEL, status: 'success',
      metadata: { job_id: jobId, match_score: result.matchPercentage },
    });

    return new Response(JSON.stringify(result), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('Career Fit Copilot error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not analyse fit. You can still apply.' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
