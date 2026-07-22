import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';

const ALLOWED_FROM_DOMAINS = [
  'forgecircle.in',
  'circle.forgeash.in',
  'forgecircle.com',
];

const ALLOWED_ROLES = ['admin', 'super_admin'];

function validateFromAddress(from: string): boolean {
  const domain = from.split('@')[1]?.toLowerCase();
  if (!domain) return false;
  return ALLOWED_FROM_DOMAINS.some(allowed => domain === allowed || domain.endsWith(`.${allowed}`));
}

// Sanitize display name to prevent spoofing and header injection
function sanitizeFromName(name: string): string {
  if (!name) return 'Forgecircle';
  // Remove angle brackets, control chars, and limit length
  const sanitized = String(name)
    .replace(/[<>]/g, '')
    .replace(/[\r\n\0\x00-\x1F\x7F]/g, '')
    .trim()
    .substring(0, 100);
  return sanitized || 'Forgecircle';
}

export default async function handler(req: Request) {
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  if (req.method !== 'POST') {
    return new Response('Method not allowed', {
      status: 405,
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }

  try {
    const authHeader = req.headers.get('authorization');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(
        JSON.stringify({ error: 'Authentication required' }),
        { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    // Verify the JWT token
    const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid or expired token' }),
        { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // Check user role — only admin/super_admin can send arbitrary emails
    const supabaseAdmin = createClient(supabaseUrl, supabaseServiceKey);
    const { data: profile } = await supabaseAdmin
      .from('profiles')
      .select('role, is_admin')
      .eq('id', user.id)
      .single();

    if (!profile || (!ALLOWED_ROLES.includes(profile.role) && !profile.is_admin)) {
      return new Response(
        JSON.stringify({ error: 'Only administrators can send emails through this endpoint' }),
        { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // Rate limit: 20 emails per admin per minute
    const limit = await checkRateLimit('send-resend-email', user.id, 20);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const body = await req.json();
    const { to, subject, html, from = 'noreply@forgecircle.in', fromName = 'Forgecircle' } = body;

    if (!to || !subject || !html) {
      return new Response(
        JSON.stringify({ error: 'Missing required fields: to, subject, html' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // Validate from address to prevent email spoofing
    if (!validateFromAddress(from)) {
      return new Response(
        JSON.stringify({ error: `From address domain not allowed. Allowed domains: ${ALLOWED_FROM_DOMAINS.join(', ')}` }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const resendApiKey = Deno.env.get('RESEND_API_KEY');
    if (!resendApiKey) {
      return new Response(
        JSON.stringify({ error: 'RESEND_API_KEY not configured' }),
        { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const recipients = Array.isArray(to) ? to : [to];

    // Limit batch size
    if (recipients.length > 50) {
      return new Response(
        JSON.stringify({ error: 'Maximum 50 recipients per request' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const results = [];
    for (const recipient of recipients) {
      const resendResponse = await fetch('https://api.resend.com/emails', {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${resendApiKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          from: `${sanitizeFromName(fromName)} <${from}>`,
          to: [recipient],
          subject,
          html,
        }),
      });

      const result = await resendResponse.json();
      results.push({ recipient, status: resendResponse.status, id: result.id });

      if (!resendResponse.ok) {
        console.error('Resend error:', result);
      }
    }

    return new Response(
      JSON.stringify({ success: true, results }),
      { status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );

  } catch (error) {
    console.error('Send email error:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to send email. Please try again later.' }),
      { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }
}
