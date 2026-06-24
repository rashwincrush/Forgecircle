// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";
import { redactObject } from "../_shared/pii.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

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
    const limit = await checkRateLimit('check-job-fit', userId, 10);
    if (!limit.allowed) {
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

    const redactedProfile = redactObject(profile);

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a career advisor for an Indian alumni platform. Compare the candidate profile to the job requirements. Return STRICT JSON only (no markdown):
{
  "matchPercentage": 75,
  "matchedSkills": ["skill1"],
  "missingSkills": ["skill1"],
  "suggestedActions": ["action1"],
  "confidence": "high",
  "summary": "1-2 encouraging sentences."
}
Frame missing skills as growth opportunities. Never say unqualified.
Candidate: ${JSON.stringify(redactedProfile)}
Job: ${JSON.stringify(job)}`,
      },
    ];

    const result = await callLLM({
      feature: 'check-job-fit',
      messages,
      userId,
      jsonMode: true,
    });

    if (!result.parsedJson) {
      throw new Error('AI response was not valid JSON');
    }

    if (!validateRequiredFields(result.parsedJson, ['matchPercentage', 'matchedSkills', 'missingSkills', 'suggestedActions', 'confidence', 'summary'])) {
      throw new Error('AI response missing required fields');
    }

    const output = {
      matchPercentage: Number(result.parsedJson.matchPercentage) || 0,
      matchedSkills: Array.isArray(result.parsedJson.matchedSkills) ? result.parsedJson.matchedSkills : [],
      missingSkills: Array.isArray(result.parsedJson.missingSkills) ? result.parsedJson.missingSkills : [],
      suggestedActions: Array.isArray(result.parsedJson.suggestedActions) ? result.parsedJson.suggestedActions : [],
      confidence: result.parsedJson.confidence,
      summary: result.parsedJson.summary,
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
        provider: result.provider,
        model: result.model,
      },
    };

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('Career Fit Copilot error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not analyse fit. You can still apply.' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
