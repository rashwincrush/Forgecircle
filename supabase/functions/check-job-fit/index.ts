// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";
import { redactObject } from "../_shared/pii.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";

// FC-SEC-P1: Verify the caller's JWT and confirm they are the user they claim to be.
// Prevents unauthenticated users from accessing other users' profile PII.
async function verifyCaller(req: Request, supabaseUrl: string, anonKey: string) {
  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return { authorized: false, status: 401, error: 'Authentication required' };
  }
  const token = authHeader.replace('Bearer ', '');
  const supabase = createClient(supabaseUrl, anonKey);
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);
  if (authError || !user) {
    return { authorized: false, status: 401, error: 'Invalid or expired session' };
  }
  return { authorized: true, user };
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return handleOptionsRequest(req);

  try {
    const { jobId, userId } = await req.json();
    if (!jobId || !userId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing jobId or userId' }), {
        status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

    // FC-SEC-P1: Verify the caller is authenticated and matches the requested userId
    const authResult = await verifyCaller(req, supabaseUrl, anonKey);
    if (!authResult.authorized) {
      return new Response(JSON.stringify({ fallback: true, message: authResult.error }), {
        status: authResult.status, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }
    if (authResult.user!.id !== userId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Forbidden: you can only check job fit for yourself' }), {
        status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    // Rate limit: max 10 calls/minute per user
    const limit = await checkRateLimit('check-job-fit', userId, 10);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ fallback: true, message: "You've reached the rate limit. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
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

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('Career Fit Copilot error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not analyse fit. You can still apply.' }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
