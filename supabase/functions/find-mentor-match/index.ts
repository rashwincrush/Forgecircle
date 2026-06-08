import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Methods': 'GET, POST, PUT, DELETE, OPTIONS',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
};

async function callGroq(prompt: string, model: string, temperature = 0.4, maxTokens = 1500): Promise<any> {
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
    const { userId } = await req.json();
    if (!userId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing userId' }), {
        status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(Deno.env.get('SUPABASE_URL')!, Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!);

    // Rate limit: max 5 calls/minute per user
    const oneMinuteAgo = new Date(Date.now() - 60000).toISOString();
    const { count } = await supabase
      .from('ai_usage_logs').select('*', { count: 'exact', head: true })
      .eq('user_id', userId).eq('feature', 'find-mentor-match').gte('created_at', oneMinuteAgo);
    if ((count ?? 0) >= 5) {
      return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
        status: 429, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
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
        status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
      });
    }

    const prompt = `You are a mentorship matching engine for an Indian alumni platform.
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

Mentee: ${JSON.stringify(mentee)}
Mentors: ${JSON.stringify(mentors)}`;

    const result = await callGroq(prompt, GROQ_MODEL);

    if (result.noMatch) {
      return new Response(JSON.stringify(result), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
    }

    await supabase.from('ai_usage_logs').insert({
      user_id: userId, feature: 'find-mentor-match', action: 'match',
      model_used: GROQ_MODEL, status: 'success',
      metadata: { mentor_id: result.mentorId, match_score: result.compatibilityScore },
    });

    return new Response(JSON.stringify(result), { headers: { ...corsHeaders, 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('find-mentor-match error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not find a mentor match right now. Browse mentors instead.' }), {
      status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' },
    });
  }
});
