import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { validateRequest } from '../_shared/requestValidation.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

interface EmailPayload {
  template_key: string;
  to: string;
  variables?: Record<string, string>;
}

export default async function handler(req: Request) {
  if (req.method === 'OPTIONS') {
    return handleOptionsRequest(req);
  }

  // P1-SEC: Validate Content-Type and body size
  const validationError = validateRequest(req);
  if (validationError) return validationError;

  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405, headers: corsHeaders(req) });
  }

  try {
    // 1. Parse body
    const body = await req.json() as EmailPayload;
    const { template_key, to, variables = {} } = body;

    if (!template_key || !to) {
      return new Response(
        JSON.stringify({ error: 'Missing required fields: template_key, to' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // 2. Verify the request has a valid auth token (prevent anonymous abuse)
    const authHeader = req.headers.get('authorization');
    const apikey = req.headers.get('apikey');
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(
        JSON.stringify({ error: 'Authentication required' }),
        { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // 3. Initialize Supabase service client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY');
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const resendApiKey = Deno.env.get('RESEND_API_KEY');

    if (!supabaseUrl || !supabaseAnonKey || !serviceRoleKey) {
      return new Response(
        JSON.stringify({ error: 'Server configuration error' }),
        { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    if (!resendApiKey) {
      return new Response(
        JSON.stringify({ error: 'RESEND_API_KEY not configured' }),
        { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const userSupabase = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } },
    });

    // FC-SEC-P1: Verify the caller is an admin — only admins can send templated emails
    // to arbitrary recipients. Prevents any authenticated user from sending phishing/spam.
    const { data: { user }, error: authError } = await userSupabase.auth.getUser();
    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid or expired session' }),
        { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const ctx = await getAppContext(userSupabase);
    if (!hasAnyPermission(ctx, [PERMISSIONS.platform.emailTemplated, PERMISSIONS.tenant.messaging])) {
      return new Response(
        JSON.stringify({ error: 'Forbidden: only administrators can send templated emails' }),
        { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const supabase = createClient(supabaseUrl, serviceRoleKey, { db: { schema: 'public' } });

    // Rate limit: 50 emails per admin per minute
    const limit = await checkRateLimit('send-templated-email', user.id, 50);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // 4. Fetch template from DB
    // P2-SEC: Select only needed template columns
    const { data: template, error: templateErr } = await supabase
      .from('email_templates')
      .select('template_key, subject, html_body, text_body, category, locale, from_name, from_email')
      .eq('template_key', template_key)
      .eq('is_active', true)
      .single();

    if (templateErr || !template) {
      return new Response(
        JSON.stringify({ error: 'Template not found or inactive' }),
        { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // 5. Render template
    let subject = template.subject;
    let html = template.html_body;
    let text = template.text_body || '';

    for (const [key, value] of Object.entries(variables)) {
      const regex = new RegExp(`{{\\s*${key}\\s*}}`, 'g');
      const safeValue = String(value).replace(/[\r\n\0]/g, '').substring(0, 998);
      const htmlSafe = String(value)
        .replace(/&/g, '&amp;')
        .replace(/</g, '&lt;')
        .replace(/>/g, '&gt;')
        .replace(/"/g, '&quot;')
        .replace(/'/g, '&#x27;');

      subject = subject.replace(regex, safeValue);
      html = html.replace(regex, htmlSafe);
      text = text.replace(regex, value as string);
    }

    // P2-SEC: Validate recipient email format
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(to)) {
      return new Response(
        JSON.stringify({ error: 'Invalid recipient email address' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // P2-SEC: Daily send limit — 500 emails per admin per day (tracked via DB)
    const today = new Date().toISOString().split('T')[0];
    const { count: dailyCount } = await supabase
      .from('activity_events')
      .select('*', { count: 'exact', head: true })
      .eq('actor_id', user.id)
      .eq('action_code', 'email_sent')
      .gte('created_at', today + 'T00:00:00Z');
    if (dailyCount && dailyCount >= 500) {
      return new Response(
        JSON.stringify({ error: 'Daily email limit exceeded (500/day). Please try again tomorrow.' }),
        { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // 6. Send via Resend
    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: `${template.from_name} <${template.from_email}>`,
        to: [to],
        subject,
        html,
        text: text || undefined,
      }),
    });

    const result = await resendResponse.json();

    if (!resendResponse.ok) {
      console.error('Resend error:', result);
      return new Response(
        JSON.stringify({ error: 'Failed to send email' }),
        { status: 502, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    return new Response(
      JSON.stringify({ success: true, message_id: result.id }),
      { status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );

  } catch (error) {
    console.error('Send templated email error:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to send email. Please try again later.' }),
      { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }
}
