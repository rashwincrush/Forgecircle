// @ts-nocheck
// Supabase Edge Function — runs on Deno runtime, not Node.js.
// Generates job alert suggestions based on user's profile and plain-text description.
// SECURITY: No Groq API key exposed to browser. All AI calls happen server-side.

import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

const GROQ_API_KEY = Deno.env.get("GROQ_API_KEY");
const GROQ_API_URL = 'https://api.groq.com/openai/v1/chat/completions';
const GROQ_MODEL = 'llama-3.3-70b-versatile';
const SUPABASE_URL = Deno.env.get("SUPABASE_URL")!;
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY")!;

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'Authorization, Content-Type',
};

// In-memory rate limiter: max 5 requests per user per minute
const rateLimitMap = new Map<string, { count: number; resetTime: number }>();

async function callGroq(prompt: string): Promise<any> {
  if (!GROQ_API_KEY) throw new Error('GROQ_API_KEY not configured');

  const controller = new AbortController();
  const timeoutId = setTimeout(() => controller.abort(), 10000);

  const response = await fetch(GROQ_API_URL, {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${GROQ_API_KEY}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      model: GROQ_MODEL,
      messages: [{ role: 'user', content: prompt }],
      temperature: 0.3,
      max_tokens: 500,
      response_format: { type: 'json_object' },
    }),
    signal: controller.signal,
  });

  clearTimeout(timeoutId);

  if (!response.ok) {
    throw new Error(`Groq API error: ${response.status}`);
  }

  const result = await response.json();
  const content = result.choices?.[0]?.message?.content;
  if (!content) throw new Error('Empty response from Groq');

  try {
    return JSON.parse(content);
  } catch {
    return { raw: content };
  }
}

Deno.serve(async (req: Request) => {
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

    // Rate limiting
    const now = Date.now();
    const userRate = rateLimitMap.get(user.id);
    if (userRate) {
      if (now > userRate.resetTime) {
        rateLimitMap.set(user.id, { count: 1, resetTime: now + 60000 });
      } else if (userRate.count >= 5) {
        return new Response(JSON.stringify({ success: false, error: 'Rate limit exceeded. Try again later.' }), {
          status: 429,
          headers: { ...corsHeaders, 'Content-Type': 'application/json' }
        });
      } else {
        userRate.count++;
      }
    } else {
      rateLimitMap.set(user.id, { count: 1, resetTime: now + 60000 });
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

    // Build prompt
    const prompt = `You are a career advisor for an Indian alumni platform.
Based on the user's description and profile, suggest job alert parameters.

User description: "${description.trim()}"
User profile: ${JSON.stringify(profile || {})}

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
7. Never invent data not present in the description`;

    const aiResult = await callGroq(prompt);

    // Validate response shape
    const suggestions = {
      keywords: Array.isArray(aiResult.keywords) ? aiResult.keywords.slice(0, 5) : ['software engineer'],
      experience_level: ['entry', 'mid', 'senior', 'lead'].includes(aiResult.experience_level)
        ? aiResult.experience_level
        : 'entry',
      job_type: ['full-time', 'part-time', 'contract', 'internship'].includes(aiResult.job_type)
        ? aiResult.job_type
        : 'full-time',
      location: aiResult.location || null,
      min_salary: typeof aiResult.min_salary === 'number' ? aiResult.min_salary : null,
      max_salary: typeof aiResult.max_salary === 'number' ? aiResult.max_salary : null,
      alert_name: aiResult.alert_name || 'Job Alert',
    };

    return new Response(JSON.stringify({
      success: true,
      suggestions,
      _meta: { source: 'edge-function', model: GROQ_MODEL }
    }), {
      headers: { ...corsHeaders, 'Content-Type': 'application/json' }
    });

  } catch (error) {
    console.error('generate-alert-suggestions error:', error);

    // Always return safe fallback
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
