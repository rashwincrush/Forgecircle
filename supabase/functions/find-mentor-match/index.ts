// AI Edge Function — deployment marker v2.0.0 (2026-07-16)
// HYBRID: Deterministic pre-filter via recommend_mentors_for_user RPC + AI narrative only.
// ~75% LLM token reduction vs v1 (sends top 3 mentors instead of 20).
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { callLLM, LLMMessage, logAIUsage } from "../_shared/llmProxy.ts";
import { validateApiVersion } from "../_shared/apiVersion.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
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

  // FIX: Save userId before try block so the fallback catch block can use it
  // without re-reading the consumed request body (Fetch API spec: body can only be read once)
  let requestUserId: string | null = null;

  try {
    const { userId } = await req.json();
    requestUserId = userId;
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

    const supabase = createClient(supabaseUrl, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!, { db: { schema: 'public' } });

    // Rate limit: max 5 calls/minute per user
    const limit = await checkRateLimit('find-mentor-match', userId, 5);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // Fetch mentee profile (canonical forge columns)
    const { data: rawMentee, error: menteeErr } = await supabase.from('profiles')
      .select('id, first_name, last_name, bio, mentorship_topics, graduation_year, current_job_title, company_name, location, departments!left(name)')
      .eq('id', userId).single();
    if (menteeErr || !rawMentee) throw new Error('Profile not found');
    const rawDepartments = (rawMentee as any).departments;
    const mentee = {
      ...rawMentee,
      skills: rawMentee.mentorship_topics || [],
      interests: rawMentee.mentorship_topics || [],
      department: Array.isArray(rawDepartments) ? rawDepartments[0]?.name : rawDepartments?.name || null,
    };
    delete (mentee as any).departments;
    delete (mentee as any).mentorship_topics;

    // HYBRID v2: deterministic RPC returns pre-ranked mentors with full canonical fields.
    const { data: rpcData, error: rpcErr } = await supabase.rpc('recommend_mentors_for_user', {
      p_user_id: userId,
      p_limit: 3,
      p_offset: 0,
    });
    if (rpcErr) throw rpcErr;
    const rankedMentors: any[] = (rpcData && Array.isArray(rpcData.items)) ? rpcData.items : [];
    if (rankedMentors.length === 0) {
      // P2-AI: Log the noMatch output for provenance.
      await logAIUsage({
        userId,
        feature: 'find-mentor-match',
        provider: 'deterministic',
        model: 'hybrid-v2',
        status: 'success',
        fallbackUsed: false,
        action: 'ai_output',
        outputSummary: 'No approved mentors available yet. Check back soon.',
        extraMetadata: { source: 'no-match', mentorCount: 0 },
      });
      return new Response(JSON.stringify({ noMatch: true, message: 'No approved mentors available yet. Check back soon.' }), {
        status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const mentors = rankedMentors.map((m: any) => ({
      id: m.user_id,
      first_name: m.first_name,
      last_name: m.last_name,
      headline: m.headline,
      bio: m.bio || m.mentoring_statement,
      skills: m.skills,
      interests: m.interests,
      department: m.department,
      graduation_year: m.graduation_year,
      current_job_title: m.current_job_title,
      company_name: m.company_name,
      location: m.location,
      mentor_status: m.mentor_status,
    }));

    const scoreMap = new Map<string, any>(rankedMentors.map((m: any) => [m.user_id, m]));
    const mentorsWithScores = mentors.map((m: any) => ({
      ...m,
      _deterministicScore: (scoreMap.get(m.id) as any)?.match_score || 0,
      _matchReasons: (scoreMap.get(m.id) as any)?.match_reasons || [],
    }));

    const redactedMentee = redactObject(mentee);
    const redactedMentors = redactArray(mentorsWithScores);

    // HYBRID: LLM only generates narrative (12-week plan, conversation starters, match reason).
    // Mentor selection is already deterministic. LLM picks from pre-ranked top 3.
    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a mentorship narrative engine for an Indian alumni platform.
Given a mentee profile and a PRE-RANKED list of top 3 mentors (already scored deterministically), generate the narrative output for the BEST match only.
Return STRICT JSON only (no markdown):
{
  "mentorId": "uuid-of-best-match (must be one of the provided mentor IDs)",
  "mentorName": "Full Name",
  "mentorHeadline": "Current Role at Company",
  "compatibilityScore": <use the _deterministicScore from the mentor, 0-100 integer>,
  "matchReason": "1-2 sentence explanation of why this mentor is a great fit, referencing shared skills/industry/department",
  "twelveWeekPlan": [
    { "week": 1, "topic": "Topic name", "milestone": "Achievable milestone", "suggestedQuestions": ["question 1", "question 2"] }
  ],
  "conversationStarters": ["starter 1", "starter 2"]
}
Rules:
- compatibilityScore: use the _deterministicScore value from the chosen mentor
- twelveWeekPlan: exactly 12 items, weeks 1-12
- Frame everything as growth opportunities
- Pick the mentor with the highest _deterministicScore
- If no good match exists, return { "noMatch": true, "message": "..." }

Mentee: ${JSON.stringify(redactedMentee)}
Top 3 Pre-Ranked Mentors: ${JSON.stringify(redactedMentors)}`,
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

    if (!validateRequiredFields(result.parsedJson, ['mentorName', 'mentorHeadline', 'matchReason', 'twelveWeekPlan', 'conversationStarters'])) {
      throw new Error('AI response missing required fields');
    }

    // FIX: Override LLM's mentorId with the actual deterministic top mentor ID.
    // The LLM receives redacted IDs (id: "[REDACTED]") so it cannot return the correct UUID.
    // We use the highest-scored mentor from the deterministic ranking instead.
    const topMentor = mentorsWithScores.sort((a: any, b: any) => b._deterministicScore - a._deterministicScore)[0];

    const output = {
      mentorId: topMentor.id,
      mentorName: result.parsedJson.mentorName,
      mentorHeadline: result.parsedJson.mentorHeadline,
      compatibilityScore: Math.min(100, Math.round((topMentor._deterministicScore || 0) * 10)),
      matchReason: result.parsedJson.matchReason,
      twelveWeekPlan: Array.isArray(result.parsedJson.twelveWeekPlan) ? result.parsedJson.twelveWeekPlan : [],
      conversationStarters: Array.isArray(result.parsedJson.conversationStarters) ? result.parsedJson.conversationStarters : [],
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'hybrid',
        provider: result.provider,
        model: result.model,
      },
    };

    // P2-AI: Log the AI-generated match output for provenance.
    await logAIUsage({
      userId,
      feature: 'find-mentor-match',
      provider: result.provider,
      model: result.model,
      status: 'success',
      fallbackUsed: result.fallbackUsed,
      action: 'ai_output',
      outputSummary: output.matchReason,
      extraMetadata: { source: output._meta.source, mentorId: output.mentorId, compatibilityScore: output.compatibilityScore },
    });

    return new Response(JSON.stringify(output), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('find-mentor-match error:', error);
    // HYBRID fallback: if LLM fails but we have deterministic results, return them
    // This ensures the user still gets a mentor match even if the AI service is down
    try {
      const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
      const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
      const sb = createClient(supabaseUrl, serviceKey, { db: { schema: 'public' } });
      // FIX: Use saved requestUserId instead of re-reading consumed request body
      const { data: retryRpcData } = await sb.rpc('recommend_mentors_for_user', {
        p_user_id: requestUserId,
        p_limit: 1,
        p_offset: 0,
      });
      // FIX: RPC returns { items: [...], total_count: N }
      const retryRanked: any[] = (retryRpcData && Array.isArray(retryRpcData.items)) ? retryRpcData.items : [];
      if (retryRanked.length > 0) {
        const top = retryRanked[0];
        const fullName = `${top.first_name || ''} ${top.last_name || ''}`.trim() || top.full_name || 'Mentor';
        const matchReason = Array.isArray(top.match_reasons) ? top.match_reasons.map((r: any) => r.label || r).join(', ') : 'Matched based on your profile';
        const compatibilityScore = Math.min(100, Math.round((top.match_score || 0) * 10));
        if (requestUserId) {
          await logAIUsage({
            userId: requestUserId,
            feature: 'find-mentor-match',
            provider: 'deterministic',
            model: 'hybrid-v2',
            status: 'success',
            fallbackUsed: true,
            action: 'ai_output',
            outputSummary: matchReason,
            extraMetadata: { source: 'deterministic-fallback', mentorId: top.user_id, compatibilityScore },
          });
        }
        return new Response(JSON.stringify({
          mentorId: top.user_id,
          mentorName: fullName,
          mentorHeadline: top.headline || `${top.current_job_title || 'Professional'}${top.company_name ? ' at ' + top.company_name : ''}`,
          compatibilityScore,
          matchReason,
          twelveWeekPlan: Array.from({ length: 12 }, (_, i) => ({
            week: i + 1,
            topic: i < 4 ? 'Foundation' : i < 8 ? 'Growth' : 'Achievement',
            milestone: `Week ${i + 1} milestone`,
            suggestedQuestions: [`What should I focus on in week ${i + 1}?`],
          })),
          conversationStarters: [
            `Hi ${fullName}, I'm interested in learning about your experience in ${top.department || 'your field'}.`,
            `Could you share advice on transitioning from college to ${top.current_job_title || 'your role'}?`,
          ],
            _meta: { source: 'deterministic-fallback', note: 'AI narrative unavailable, showing deterministic match' },
          }), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
      }
    } catch (fallbackErr) {
      console.error('find-mentor-match fallback error:', fallbackErr);
    }
    return new Response(JSON.stringify({ fallback: true, message: 'Could not find a mentor match right now. Browse mentors instead.' }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
