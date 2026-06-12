// @ts-nocheck
// Supabase Edge Function — runs on Deno runtime, not Node.js.
// IDE TypeScript errors for Deno/jsr imports are expected false positives.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

const GROQ_API_KEY = Deno.env.get("GROQ_API_KEY");
const GROQ_API_URL = 'https://api.groq.com/openai/v1/chat/completions';
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;
const SUPABASE_SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY")!;

// Service-role client for internal ops (analytics, lookups without RLS)
const supabaseAdmin = createClient(SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY);

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

// Rate limiting: 10 requests per user per minute
const rateLimitMap = new Map<string, { count: number; resetTime: number }>();

Deno.serve(async (req: Request) => {
  // Handle CORS preflight
  if (req.method === 'OPTIONS') {
    return new Response(null, {
      status: 204,
      headers: {
        'Access-Control-Allow-Origin': '*',
        'Access-Control-Allow-Methods': 'POST, OPTIONS',
        'Access-Control-Allow-Headers': 'Authorization, Content-Type',
        'Access-Control-Max-Age': '86400',
      }
    });
  }

  // Only POST allowed
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ success: false, error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });
  }

  try {
    // Validate JWT — create a user-scoped client with the request's auth header
    const authHeader = req.headers.get('Authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ success: false, error: 'Unauthorized' }), {
        status: 401,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    const supabaseUser = createClient(SUPABASE_URL, SUPABASE_ANON_KEY, {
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
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    // Rate limiting check
    const now = Date.now();
    const userRateLimit = rateLimitMap.get(user.id);
    
    if (userRateLimit) {
      if (now > userRateLimit.resetTime) {
        // Reset window
        rateLimitMap.set(user.id, { count: 1, resetTime: now + 60000 });
      } else if (userRateLimit.count >= 10) {
        return new Response(JSON.stringify({ success: false, error: 'Rate limit exceeded. Please try again in a moment.' }), {
          status: 429,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        });
      } else {
        userRateLimit.count++;
      }
    } else {
      rateLimitMap.set(user.id, { count: 1, resetTime: now + 60000 });
    }

    // Parse request body
    const body = await req.json();
    const { jobText } = body;

    if (!jobText || typeof jobText !== 'string') {
      return new Response(JSON.stringify({ success: false, error: 'jobText is required' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    if (jobText.length > 8000) {
      return new Response(JSON.stringify({ success: false, error: 'Job description too long (max 8000 characters)' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    if (jobText.trim().length < 50) {
      return new Response(JSON.stringify({ success: false, error: 'Add more details — role, location, requirements — for AI to work with.' }), {
        status: 400,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    if (!GROQ_API_KEY) {
      return new Response(JSON.stringify({ success: false, error: 'AI service not configured' }), {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    // Call Groq API with timeout
    const startTime = Date.now();
    const controller = new AbortController();
    const timeoutId = setTimeout(() => controller.abort(), 15000);

    const response = await fetch(GROQ_API_URL, {
      method: 'POST',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': `Bearer ${GROQ_API_KEY}`,
      },
      body: JSON.stringify({
        model: 'llama-3.3-70b-versatile',
        messages: [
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
          { role: 'user', content: jobText }
        ],
        temperature: 0.2,
        max_tokens: 2000,
        response_format: { type: "json_object" }
      }),
      signal: controller.signal
    });

    clearTimeout(timeoutId);

    if (!response.ok) {
      const errorData = await response.json();
      throw new Error(errorData.error?.message || 'Failed to parse job text');
    }

    const data = await response.json();
    let content = data.choices[0]?.message?.content;

    if (!content) {
      return new Response(JSON.stringify({ success: false, error: 'No response from AI' }), {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    // Strip markdown code blocks if present
    content = content.replace(/```json\n?/g, '').replace(/```\n?/g, '').trim();

    // Parse JSON response
    const suggestions = JSON.parse(content);

    // Log usage analytics (fire and forget, don't block response)
    const latency = Date.now() - startTime;
    const fieldsExtracted = Object.keys(suggestions).filter(key => 
      suggestions[key] !== null && suggestions[key] !== undefined && suggestions[key] !== ''
    ).length;
    const missingFieldsCount = suggestions.missing_fields?.length || 0;

    // Log usage analytics (fire and forget, don't block response)
    try {
      await supabaseAdmin.from('ai_usage_logs').insert({
        feature_name: 'ai-job-post-assistant',
        user_id: user.id,
        action: 'extract',
        input_length: jobText.length,
        fields_extracted: fieldsExtracted,
        missing_fields_count: missingFieldsCount,
        readiness_status: suggestions.readiness_status,
        latency_ms: latency,
        model_used: 'llama-3.3-70b-versatile'
      });
    } catch (err: unknown) {
      console.error('Failed to log AI usage:', err);
    }

    return new Response(JSON.stringify({ success: true, suggestions }), {
      status: 200,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });

  } catch (error: unknown) {
    if (error instanceof Error && error.name === 'AbortError') {
      return new Response(JSON.stringify({ success: false, error: 'Request took too long. Try a shorter description.' }), {
        status: 408,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    if (error instanceof SyntaxError) {
      return new Response(JSON.stringify({ success: false, error: 'Unexpected AI response. Please try again.' }), {
        status: 500,
        headers: { ...corsHeaders, 'Content-Type': 'application/json' }
      });
    }

    return new Response(JSON.stringify({ success: false, error: error instanceof Error ? error.message : 'Failed to process request' }), {
      status: 500,
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });
  }
});
