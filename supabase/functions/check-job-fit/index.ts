// AI Edge Function — deployment marker v2.0.0 (2026-07-16)
// HYBRID: Deterministic skill matching (array overlap) + AI narrative only (summary + suggested actions).
// ~75% LLM token reduction vs v1 (no need to send full job description + profile to LLM for skill matching).
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { callLLM, LLMMessage, logAIUsage } from "../_shared/llmProxy.ts";
import { validateApiVersion } from "../_shared/apiVersion.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
import { redactObject } from "../_shared/pii.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";

// Deterministic skill matching: compare two skill arrays and return matched/missing
function computeSkillMatch(userSkills: string[], jobSkills: string[]): { matched: string[]; missing: string[] } {
  const normalize = (s: string) => s.trim().toLowerCase();
  const userSet = new Set((userSkills || []).map(normalize));
  const matched: string[] = [];
  const missing: string[] = [];
  for (const skill of (jobSkills || [])) {
    if (userSet.has(normalize(skill))) {
      matched.push(skill);
    } else {
      missing.push(skill);
    }
  }
  return { matched, missing };
}

// Deterministic match percentage based on skill overlap + department + experience
function computeMatchPercentage(matched: string[], missing: string[], userProfile: any, job: any): number {
  const totalJobSkills = matched.length + missing.length;
  let pct = 0;
  if (totalJobSkills > 0) {
    pct = Math.round((matched.length / totalJobSkills) * 70); // skills = 70% weight
  } else {
    pct = 40; // no skills listed on job — baseline
  }
  // Department match: +15%
  if (userProfile?.department && job?.department &&
      userProfile.department.toLowerCase() === job.department.toLowerCase()) {
    pct += 15;
  }
  // Location match: +10%
  if (userProfile?.location && job?.location) {
    const userLoc = userProfile.location.toLowerCase();
    const jobLoc = job.location.toLowerCase();
    if (userLoc === jobLoc || userLoc.includes(jobLoc) || jobLoc.includes(userLoc) ||
        (userLoc.includes('remote') && jobLoc.includes('remote'))) {
      pct += 10;
    }
  }
  // Experience alignment: +5%
  if (userProfile?.current_job_title && job?.title) {
    pct += 5; // baseline for having professional experience
  }
  return Math.min(100, Math.max(0, pct));
}

// FC-SEC-P1: Verify the caller's JWT and confirm they are the user they claim to be.
// Prevents unauthenticated users from accessing other users' profile PII.
async function verifyCaller(req: Request, supabaseUrl: string, anonKey: string) {
  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return { authorized: false, status: 401, error: 'Authentication required' };
  }
  const token = authHeader.replace('Bearer ', '');
  const supabase = createClient(supabaseUrl, anonKey, { db: { schema: 'public' } });
  const { data: { user }, error: authError } = await supabase.auth.getUser(token);
  if (authError || !user) {
    return { authorized: false, status: 401, error: 'Invalid or expired session' };
  }
  return { authorized: true, user };
}

serve(async (req) => {
  if (req.method === 'OPTIONS') return handleOptionsRequest(req);

  // P1-SEC: Validate Content-Type and body size
  const validationError = validateRequest(req);
  if (validationError) return validationError;

  // P2-CONTRACT: Validate X-API-Version header against api_versions.
  const versionError = await validateApiVersion(req);
  if (versionError) return versionError;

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

    const supabase = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { db: { schema: 'public' } });

    // Rate limit: max 10 calls/minute per user
    const limit = await checkRateLimit('check-job-fit', userId, 10);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ fallback: true, message: "You've reached the rate limit. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const { data: job, error: jobErr } = await supabase.from('jobs')
      .select('id, title, company_id, description, requirements, skills, location, salary_min, salary_max')
      .eq('id', jobId).single();
    if (jobErr || !job) throw new Error('Job not found');

    const { data: rawProfile, error: profileErr } = await supabase.from('profiles')
      .select('id, headline, bio, mentorship_topics, graduation_year, current_job_title, company_name, location, departments!left(name)')
      .eq('id', userId).single();
    if (profileErr || !rawProfile) throw new Error('Profile not found');
    const rawDepartments = (rawProfile as any).departments;
    const profile: any = {
      ...rawProfile,
      skills: rawProfile.mentorship_topics || [],
      department: Array.isArray(rawDepartments) ? rawDepartments[0]?.name : rawDepartments?.name || null,
    };
    delete profile.departments;
    delete profile.mentorship_topics;

    // HYBRID v2: Compute matched/missing skills and match percentage deterministically.
    // The LLM is only used for the natural language summary and suggested actions.
    const { matched, missing } = computeSkillMatch(
      Array.isArray(profile.skills) ? profile.skills : [],
      Array.isArray(job.skills) ? job.skills : []
    );
    const deterministicPct = computeMatchPercentage(matched, missing, profile, job);
    const confidence = deterministicPct >= 70 ? 'high' : deterministicPct >= 40 ? 'medium' : 'low';

    // HYBRID: LLM only generates summary + suggestedActions (narrative).
    // All numeric/structured data is deterministic.
    const redactedProfile = redactObject(profile);
    const llmInput = {
      jobTitle: job.title,
      jobCompany: job.company_id,
      matchedSkills: matched,
      missingSkills: missing,
      matchPercentage: deterministicPct,
      confidence,
      candidateHeadline: redactedProfile.headline,
      candidateDepartment: redactedProfile.department,
    };

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a career advisor for an Indian alumni platform.
Given the PRE-COMPUTED skill match data, write an encouraging summary and suggest 2-3 growth actions.
Return STRICT JSON only (no markdown):
{
  "summary": "1-2 encouraging sentences referencing the matched skills and growth areas.",
  "suggestedActions": ["2-3 actionable steps to bridge skill gaps"]
}
Rules:
- Frame missing skills as growth opportunities, never say "unqualified"
- Keep summary under 2 sentences
- Suggested actions should be specific and actionable
- Do NOT include matchPercentage, matchedSkills, or missingSkills — those are pre-computed

Pre-computed data: ${JSON.stringify(llmInput)}`,
      },
    ];

    let summary = '';
    let suggestedActions: string[] = [];
    let llmProvider = 'deterministic';
    let llmModel = 'hybrid-v2';
    let llmSource = 'deterministic';

    try {
      const result = await callLLM({
        feature: 'check-job-fit',
        messages,
        userId,
        jsonMode: true,
      });

      if (result.parsedJson) {
        summary = result.parsedJson.summary || '';
        suggestedActions = Array.isArray(result.parsedJson.suggestedActions) ? result.parsedJson.suggestedActions : [];
        llmProvider = result.provider || 'groq';
        llmModel = result.model || 'hybrid-v2';
        llmSource = result.fallbackUsed ? 'fallback' : 'hybrid';
      }
    } catch (llmErr) {
      console.error('check-job-fit LLM error (using deterministic fallback):', llmErr);
      // Deterministic fallback: generate generic summary without LLM
      summary = matched.length > 0
        ? `You have ${matched.length} of ${matched.length + missing.length} required skills${missing.length > 0 ? `. Growth area: ${missing.slice(0, 3).join(', ')}.` : '.'}`
        : 'This role could be a great opportunity to develop new skills.';
      suggestedActions = missing.length > 0
        ? [`Focus on building ${missing.slice(0, 2).join(' and ')} skills`, 'Connect with alumni in similar roles for guidance']
        : ['Highlight your matching skills in your application', 'Reach out to the hiring team with questions'];
      llmSource = 'deterministic-fallback';
    }

    const output = {
      matchPercentage: deterministicPct,
      matchedSkills: matched,
      missingSkills: missing,
      suggestedActions,
      confidence,
      summary,
      _meta: {
        source: llmSource,
        provider: llmProvider,
        model: llmModel,
      },
    };

    // P2-AI: Log every AI output (including deterministic fallback) for provenance.
    await logAIUsage({
      userId,
      feature: 'check-job-fit',
      provider: llmProvider,
      model: llmModel,
      status: 'success',
      fallbackUsed: llmSource !== 'hybrid',
      action: 'ai_output',
      outputSummary: summary,
      extraMetadata: { source: llmSource, matchPercentage: deterministicPct, confidence },
    });

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('Career Fit Copilot error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not analyse fit. You can still apply.' }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
