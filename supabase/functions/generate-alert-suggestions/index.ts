// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.
import { serve } from "https://deno.land/std@0.168.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { redactObject } from "../_shared/pii.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      status: 204,
      headers: {
        ...corsHeaders,
        'Access-Control-Allow-Methods': 'POST, OPTIONS',
        'Access-Control-Max-Age': '86400',
      }
    });
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });
  }

  try {
    // Authenticate
    const authHeader = req.headers.get('Authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ success: false, error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } }
    });

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ success: false, error: 'Invalid token' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    // Rate limit: max 5 requests/minute per user
    const limit = await checkRateLimit('generate-alert-suggestions', user.id, 5);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ success: false, error: 'Rate limit exceeded. Try again later.' }), {
        status: 429,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    const body = await req.json();
    const { description, profile } = body;

    if (!description || typeof description !== 'string' || description.trim().length === 0) {
      return new Response(JSON.stringify({ success: false, error: 'Please describe what you are looking for' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    if (description.length > 2000) {
      return new Response(JSON.stringify({ success: false, error: 'Description too long (max 2000 characters)' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    const redactedProfile = profile ? redactObject(profile) : {};

    const messages: LLMMessage[] = [
      {
        role: 'user',
        content: `You are a career advisor for an Indian alumni platform.
Based on the user's description and profile, suggest job alert parameters.

User description: "${description.trim()}"
User profile: ${JSON.stringify(redactedProfile)}

Return STRICT JSON only with this schema:
{
  "keywords": ["string"],
  "experience_level": "entry|mid|senior|lead",
  "job_type": "full-time|part-time|contract|internship",
  "location": "string or null",
  "min_salary": number or null,
  "max_salary": number or null,
  "alert_name": "string"
}

Rules:
1. keywords: extract 3-5 relevant skills or role terms from the description
2. experience_level: infer from description words like "fresher", "senior", "5+ years"
3. job_type: infer from description
4. location: extract Indian city names or "Remote" if mentioned, otherwise null
5. salary: extract only if explicitly mentioned (INR, LPA, etc.), otherwise null
6. alert_name: create a short descriptive name for this alert
7. Never invent data not present in the description`,
      },
    ];

    const result = await callLLM({
      feature: 'generate-alert-suggestions',
      messages,
      userId: user.id,
      jsonMode: true,
    });

    let suggestions;
    if (result.parsedJson) {
      suggestions = {
        keywords: Array.isArray(result.parsedJson.keywords) ? result.parsedJson.keywords.slice(0, 5) : ['software engineer'],
        experience_level: ['entry', 'mid', 'senior', 'lead'].includes(result.parsedJson.experience_level)
          ? result.parsedJson.experience_level
          : 'entry',
        job_type: ['full-time', 'part-time', 'contract', 'internship'].includes(result.parsedJson.job_type)
          ? result.parsedJson.job_type
          : 'full-time',
        location: result.parsedJson.location || null,
        min_salary: typeof result.parsedJson.min_salary === 'number' ? result.parsedJson.min_salary : null,
        max_salary: typeof result.parsedJson.max_salary === 'number' ? result.parsedJson.max_salary : null,
        alert_name: result.parsedJson.alert_name || 'Job Alert',
      };
    } else {
      suggestions = {
        keywords: ['software engineer', 'developer'],
        experience_level: 'entry',
        job_type: 'full-time',
        location: null,
        min_salary: null,
        max_salary: null,
        alert_name: 'Job Alert',
      };
    }

    return new Response(JSON.stringify({
      success: true,
      suggestions,
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
        provider: result.provider,
        model: result.model,
      }
    }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });

  } catch (error) {
    console.error('generate-alert-suggestions error:', error);

    return new Response(JSON.stringify({
      success: true,
      suggestions: {
        keywords: ['software engineer', 'developer'],
        experience_level: 'entry',
        job_type: 'full-time',
        location: null,
        min_salary: null,
        max_salary: null,
        alert_name: 'Job Alert',
      },
      _meta: { source: 'fallback', note: 'AI service temporarily unavailable' }
    }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });
  }
});
