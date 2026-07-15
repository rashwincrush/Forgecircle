// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequiredFields } from "../_shared/responseHelpers.ts";
import { redactObject, redactArray } from "../_shared/pii.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";

// FC-SEC-P1: Verify the caller's JWT and confirm they are the user they claim to be.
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
    const { userId } = await req.json();
    if (!userId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing userId' }), {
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
      return new Response(JSON.stringify({ fallback: true, message: 'Forbidden: you can only find mentor matches for yourself' }), {
        status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    // Rate limit: max 5 calls/minute per user
    const limit = await checkRateLimit('find-mentor-match', userId, 5);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // Fetch mentee profile
    const { data: mentee, error: menteeErr } = await supabase.from('profiles')
      .select('id, first_name, last_name, bio, skills, interests, department, graduation_year, current_job_title, company_name, location')
      .eq('id', userId).single();
    if (menteeErr || !mentee) throw new Error('Profile not found');

    // Fetch approved mentors
    const { data: mentors, error: mentorsErr } = await supabase.from('profiles')
      .select('id, first_name, last_name, headline, bio, skills, interests, department, graduation_year, current_job_title, company_name, location, mentor_status')
      .eq('role', 'alumni').eq('mentor_status', 'approved')
      .neq('id', userId)
      .limit(20);
    if (mentorsErr) throw mentorsErr;
    if (!mentors || mentors.length === 0) {
      return new Response(JSON.stringify({ noMatch: true, message: 'No approved mentors available yet. Check back soon.' }), {
        status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const redactedMentee = redactObject(mentee);
    const redactedMentors = redactArray(mentors);

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a mentorship matching engine for an Indian alumni platform.
Given a mentee profile and a list of mentors, return STRICT JSON only (no markdown):
{
  "mentorId": "uuid-of-best-match",
  "mentorName": "Full Name",
  "mentorHeadline": "Current Role at Company",
  "compatibilityScore": 85,
  "matchReason": "1-2 sentence explanation of why this mentor is a great fit",
  "twelveWeekPlan": [
    { "week": 1, "topic": "Topic name", "milestone": "Achievable milestone", "suggestedQuestions": ["question 1", "question 2"] }
  ],
  "conversationStarters": ["starter 1", "starter 2"]
}
Rules:
- compatibilityScore: 0-100 integer
- twelveWeekPlan: exactly 12 items, weeks 1-12
- Frame everything as growth opportunities
- If no good match exists, return { "noMatch": true, "message": "..." }

Mentee: ${JSON.stringify(redactedMentee)}
Mentors: ${JSON.stringify(redactedMentors)}`,
      },
    ];

    const result = await callLLM({
      feature: 'find-mentor-match',
      messages,
      userId,
      jsonMode: true,
    });

    if (!result.parsedJson) {
      throw new Error('AI response was not valid JSON');
    }

    if (result.parsedJson.noMatch) {
      return new Response(JSON.stringify(result.parsedJson), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
    }

    if (!validateRequiredFields(result.parsedJson, ['mentorId', 'mentorName', 'mentorHeadline', 'compatibilityScore', 'matchReason', 'twelveWeekPlan', 'conversationStarters'])) {
      throw new Error('AI response missing required fields');
    }

    const output = {
      mentorId: result.parsedJson.mentorId,
      mentorName: result.parsedJson.mentorName,
      mentorHeadline: result.parsedJson.mentorHeadline,
      compatibilityScore: Number(result.parsedJson.compatibilityScore) || 0,
      matchReason: result.parsedJson.matchReason,
      twelveWeekPlan: Array.isArray(result.parsedJson.twelveWeekPlan) ? result.parsedJson.twelveWeekPlan : [],
      conversationStarters: Array.isArray(result.parsedJson.conversationStarters) ? result.parsedJson.conversationStarters : [],
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
        provider: result.provider,
        model: result.model,
      },
    };

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('find-mentor-match error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not find a mentor match right now. Browse mentors instead.' }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
