// AI Edge Function — deployment marker v1.0.0 (2026-06-24)
// Runbook: deploy via `supabase functions deploy`, verify with frontend/tests/e2e/ai-edge-smoke.spec.ts
// Status: proposal/deploy-ready — not production-claimed until smoke test passes on deployed function.

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { callLLM, LLMMessage } from "../_shared/llmProxy.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";
import { redactFreeText } from "../_shared/pii.ts";

serve(async (req) => {
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  // P1-SEC: Validate Content-Type and body size
  const validationError = validateRequest(req);
  if (validationError) return validationError;

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
    });
  }

  try {
    const authHeader = req.headers.get('Authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ success: false, error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } }
    });

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ success: false, error: 'Invalid token' }), {
        status: 401,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    const supabaseAdmin = createClient(supabaseUrl, supabaseServiceKey);

    // Check role (employer, admin, or super_admin allowed)
    const { data: profile } = await supabaseAdmin
      .from('profiles')
      .select('role, is_admin')
      .eq('id', user.id)
      .single();

    const allowedRoles = ['employer', 'admin', 'super_admin'];
    if (!profile || (!allowedRoles.includes(profile.role) && !profile.is_admin)) {
      return new Response(JSON.stringify({ success: false, error: 'Only employers and admins can use this feature' }), {
        status: 403,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    // Rate limit: 10 requests per user per minute
    const limit = await checkRateLimit('ai-job-post-assistant', user.id, 10);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ success: false, error: 'Rate limit exceeded. Please try again in a moment.' }), {
        status: 429,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    const body = await req.json();
    const { jobText } = body;

    if (!jobText || typeof jobText !== 'string') {
      return new Response(JSON.stringify({ success: false, error: 'jobText is required' }), {
        status: 400,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    if (jobText.length > 8000) {
      return new Response(JSON.stringify({ success: false, error: 'Job description too long (max 8000 characters)' }), {
        status: 400,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    if (jobText.trim().length < 50) {
      return new Response(JSON.stringify({ success: false, error: 'Add more details — role, location, requirements — for AI to work with.' }), {
        status: 400,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    // P2-SEC: Redact PII from job text before sending to LLM
    const sanitizedJobText = redactFreeText(jobText);

    const messages: LLMMessage[] = [
      {
        role: 'system',
        content: `You are a job posting assistant for ForgeCircle, an alumni career platform focused on marine engineering, naval architecture, shipping, logistics, and offshore industries.

Read the pasted job text and return a structured analysis.

RULES:
1. Extract only what is present or reasonably implied. DO NOT invent salary, deadline, company name, email, phone, URL, or benefits.
2. If a field is missing, return null/empty and add it to missing_fields.
3. Improve wording for description, responsibilities, and requirements while preserving meaning.
4. Map departments and industries to the ForgeCircle taxonomy below.
5. Return ONLY valid JSON matching the schema exactly. No markdown, no extra text.

FORGECIRCLE TAXONOMY:
Departments: Marine Engineering, Naval Architecture, Nautical Science, Ocean Engineering, Petroleum Engineering, Logistics & Supply Chain, Mechanical Engineering, Electrical Engineering, Computer Science, General Engineering
Industries: Shipping, Shipbuilding, Offshore Oil & Gas, Port Operations, Maritime Logistics, Naval Defence, Marine Insurance, IT & Software, Manufacturing, Consulting, Education, Other
Job Types: full_time, part_time, internship, contract, temporary
Work Modes: onsite, remote, hybrid
Experience Levels: fresher, entry, mid, senior, leadership

Required JSON schema:
{
  "job_title": "string",
  "company_name": "string",
  "location": "string",
  "work_mode": "onsite|remote|hybrid|unspecified",
  "job_type": "full_time|part_time|internship|contract|temporary|unspecified",
  "experience_level": "fresher|entry|mid|senior|leadership|unspecified",
  "min_experience_years": "number|null",
  "max_experience_years": "number|null",
  "department": "string",
  "industry": "string",
  "eligible_degrees": ["string"],
  "eligible_departments": ["string"],
  "salary_min": "number|null",
  "salary_max": "number|null",
  "salary_currency": "INR|USD|AED|GBP|EUR|unspecified",
  "salary_period": "monthly|yearly|unspecified",
  "salary_is_negotiable": "boolean",
  "job_description": "string",
  "improved_description": "string",
  "responsibilities": ["string"],
  "requirements": ["string"],
  "improved_requirements": ["string"],
  "skills": ["string"],
  "benefits": ["string"],
  "application_deadline": "YYYY-MM-DD|null",
  "contact_name": "string",
  "contact_email": "string",
  "contact_phone": "string",
  "application_url": "string",
  "missing_fields": ["string"],
  "clarity_warnings": ["string"],
  "recommended_tags": ["string"],
  "readiness_status": "ready_to_submit|needs_minor_review|missing_important_details|too_incomplete",
  "readiness_summary": "string",
  "source_evidence": {
    "salary": "string",
    "deadline": "string",
    "location": "string",
    "contact_email": "string"
  },
  "field_confidence": {
    "job_title": "high|medium|low|missing",
    "company_name": "high|medium|low|missing",
    "location": "high|medium|low|missing",
    "job_type": "high|medium|low|missing",
    "experience_level": "high|medium|low|missing",
    "department": "high|medium|low|missing",
    "industry": "high|medium|low|missing",
    "salary": "high|medium|low|missing",
    "deadline": "high|medium|low|missing",
    "contact_email": "high|medium|low|missing",
    "application_url": "high|medium|low|missing"
  }
}`
      },
      { role: 'user', content: sanitizedJobText }
    ];

    const result = await callLLM({
      feature: 'ai-job-post-assistant',
      messages,
      userId: user.id,
      jsonMode: true,
    });

    if (!result.parsedJson || typeof result.parsedJson !== 'object') {
      return new Response(JSON.stringify({ success: false, error: 'Unexpected AI response. Please try again.' }), {
        status: 500,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    const suggestions = result.parsedJson;

    return new Response(JSON.stringify({
      success: true,
      suggestions,
      _meta: {
        source: result.fallbackUsed ? 'fallback' : 'ai',
        provider: result.provider,
        model: result.model,
      }
    }), {
      status: 200,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
    });

  } catch (error) {
    if (error instanceof Error && error.name === 'AbortError') {
      return new Response(JSON.stringify({ success: false, error: 'Request took too long. Try a shorter description.' }), {
        status: 408,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
      });
    }

    return new Response(JSON.stringify({ success: false, error: error instanceof Error ? error.message : 'Failed to process request' }), {
      status: 500,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
    });
  }
});
