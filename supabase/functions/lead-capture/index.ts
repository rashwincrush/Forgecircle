import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from "jsr:@supabase/supabase-js@2";
import { corsHeaders } from "../_shared/cors.ts";

/**
 * lead-capture — Public endpoint for landing page form submissions.
 * Stores demo requests, case study downloads, and contact messages in
 * the contact_submissions table.
 *
 * No auth required — this is a public landing page form. RLS allows
 * anon INSERT but blocks SELECT (admin reads via service role).
 *
 * Rate limited by IP to prevent spam (10 req/min per IP).
 */

const RATE_LIMIT_WINDOW_MS = 60_000;
const RATE_LIMIT_MAX = 10;
const ipCallTimestamps: Map<string, number[]> = new Map();

function checkRateLimit(ip: string): boolean {
  const now = Date.now();
  let timestamps = ipCallTimestamps.get(ip);
  if (!timestamps) {
    timestamps = [];
    ipCallTimestamps.set(ip, timestamps);
  }
  // Prune
  while (timestamps.length > 0 && timestamps[0] < now - RATE_LIMIT_WINDOW_MS) {
    timestamps.shift();
  }
  if (timestamps.length >= RATE_LIMIT_MAX) return false;
  timestamps.push(now);
  return true;
}

function isValidEmail(email: string): boolean {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email) && email.length <= 254;
}

const VALID_TYPES = ['demo', 'casestudy', 'contact'];

Deno.serve(async (req: Request) => {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders(req) });
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }

  try {
    // Rate limit by IP
    const clientIp = req.headers.get('x-forwarded-for')?.split(',')[0]?.trim() || 'unknown';
    if (!checkRateLimit(clientIp)) {
      return new Response(JSON.stringify({ error: 'Too many requests. Please try again later.' }), {
        status: 429,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const body = await req.json();
    const { name, email, institution, role, message, type } = body;

    // Validate required fields
    if (!name || typeof name !== 'string' || name.trim().length === 0 || name.length > 200) {
      return new Response(JSON.stringify({ error: 'Name is required' }), {
        status: 400,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }
    if (!email || !isValidEmail(email)) {
      return new Response(JSON.stringify({ error: 'Valid email is required' }), {
        status: 400,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }
    const submissionType = VALID_TYPES.includes(type) ? type : 'contact';

    // Build subject line
    const subjectMap: Record<string, string> = {
      demo: 'Demo Request — ForgeCircle',
      casestudy: 'Case Study Request — ForgeCircle',
      contact: 'Contact — ForgeCircle',
    };
    const subject = subjectMap[submissionType];

    // Insert into contact_submissions via anon key (RLS allows anon INSERT)
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY') || Deno.env.get('SUPABASE_PUBLISHABLE_KEY');
    if (!anonKey) {
      console.error('[lead-capture] No anon/publishable key configured');
      return new Response(JSON.stringify({ error: 'Server misconfigured' }), {
        status: 503,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, anonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const { error } = await supabase.from('contact_submissions').insert({
      name: name.trim(),
      email: email.trim().toLowerCase(),
      institution: institution?.trim() || null,
      role: role || null,
      subject,
      message: message || `Lead captured from landing page (${submissionType})`,
      submission_type: submissionType,
      source: 'landing_page',
    });

    if (error) {
      console.error('[lead-capture] Insert failed:', error.message);
      return new Response(JSON.stringify({ error: 'Failed to submit. Please try again.' }), {
        status: 500,
        headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    return new Response(JSON.stringify({ success: true, message: 'Thank you! We will be in touch soon.' }), {
      status: 200,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  } catch (err) {
    console.error('[lead-capture] Error:', err);
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
