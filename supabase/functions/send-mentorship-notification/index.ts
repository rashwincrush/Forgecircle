import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { isFeatureFlagEnabled } from '../_shared/featureFlags.ts';
import { corsHeaders, handleOptionsRequest } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

function isValidEmail(email: string) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

// XSS-safe HTML escaping
function escapeHtml(str: string) {
  if (str == null) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#x27;');
}

// Strip CRLF and control chars to prevent header injection in subject lines
function sanitizeSubject(str: string) {
  if (str == null) return '';
  return String(str).replace(/[\r\n\0\x00-\x1F\x7F]/g, '').substring(0, 998);
}

export default async function handler(req: Request) {
  

  if (req.method === 'OPTIONS') return handleOptionsRequest(req);

  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405, headers: corsHeaders(req) });
  }

  // AUTHENTICATION: Require Bearer token
  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(
      JSON.stringify({ error: 'Authentication required' }),
      { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;

    // Service-role client for server-side checks (feature flags are admin-only readable)
    const serviceSupabase = createClient(
      supabaseUrl,
      Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
      { db: { schema: 'public' } }
    );

    // Feature flag guard: mentorship notifications require the mentorship module to be enabled
    const mentorshipEnabled = await isFeatureFlagEnabled(serviceSupabase, 'mentorship_enabled');
    if (!mentorshipEnabled) {
      console.log('Mentorship notification skipped: mentorship_enabled is false');
      return new Response(
        JSON.stringify({ error: 'Mentorship notifications are currently disabled' }),
        { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const supabase = createClient(
      supabaseUrl,
      Deno.env.get('SUPABASE_ANON_KEY')!,
      {
        db: { schema: 'public' },
        auth: { persistSession: false, autoRefreshToken: false },
        global: { headers: { Authorization: authHeader } }
      }
    );

    // Verify the user's session
    const { data: { user }, error: authError } = await supabase.auth.getUser(
      authHeader.replace('Bearer ', '')
    );

    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid or expired session' }),
        { status: 401, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // Rate limit: 20 notifications per user per minute
    const limit = await checkRateLimit('send-mentorship-notification', user.id, 20);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const body = await req.json();
    const { type, mentorId, menteeId, requestId, status, message, ...data } = body;

    if (!type) {
      return new Response(
        JSON.stringify({ error: 'Missing required field: type' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // FC-SEC-P1: Verify the caller is authorized to send this notification.
    // The caller must be the mentor, the mentee, or have canonical tenant.mentorship.manage or tenant.messaging.send permission.
    // This prevents any authenticated user from triggering emails to arbitrary recipients.
    const ctx = await getAppContext(supabase);
    const hasMentorshipPermission = hasAnyPermission(ctx, [PERMISSIONS.tenant.mentorship, PERMISSIONS.tenant.messaging]);
    let isCallerMentor = mentorId && mentorId === user.id;
    let isCallerMentee = menteeId && menteeId === user.id;

    // Strengthen authorization: when a requestId is available, verify participation
    // against the persisted mentorship_requests record so client-supplied
    // mentorId/menteeId values cannot be spoofed.
    let requestTenantId = body?.tenant_id || ctx?.active_tenant_id || null;
    if (requestId) {
      const { data: mentorshipRow } = await serviceSupabase
        .from('mentorship_requests')
        .select('mentor_id, mentee_id, tenant_id')
        .eq('id', requestId)
        .single();
      if (mentorshipRow) {
        isCallerMentor = mentorshipRow.mentor_id === user.id;
        isCallerMentee = mentorshipRow.mentee_id === user.id;
        requestTenantId = mentorshipRow.tenant_id;
      } else if (!hasMentorshipPermission) {
        return new Response(
          JSON.stringify({ error: 'Mentorship request not found' }),
          { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
      }
    }

    const sameTenant =
      ctx?.active_tenant_id === requestTenantId ||
      ctx?.tenant_roles?.some((m) => m.is_active && m.tenant_id === requestTenantId);
    const isAuthorized = (sameTenant && hasMentorshipPermission) || isCallerMentor || isCallerMentee;
    if (!isAuthorized) {
      return new Response(
        JSON.stringify({ error: 'Forbidden: you are not authorized to send this notification' }),
        { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const resendApiKey = Deno.env.get('RESEND_API_KEY');
    if (!resendApiKey) {
      return new Response(
        JSON.stringify({ error: 'RESEND_API_KEY not configured' }),
        { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    let templateKey;
    let to;
    let variables: Record<string, any> = {};

    switch (type) {
      case 'request':
        templateKey = 'mentorship_request';
        to = data.mentorEmail;
        variables = {
          mentor_name: data.mentorName,
          mentee_name: data.menteeName,
          mentee_bio: data.menteeBio || 'No bio provided',
          mentee_goals: data.menteeGoals || 'Not specified',
          request_message: data.requestMessage || 'No message provided'
        };
        break;
      case 'accepted':
      case 'rejected':
        templateKey = 'mentorship_response';
        to = data.menteeEmail;
        variables = {
          mentee_name: data.menteeName,
          mentor_name: data.mentorName,
          response_status: type === 'accepted' ? 'Accepted' : 'Declined',
          is_accepted: type === 'accepted',
          response_message: message || ''
        };
        break;
      default:
        return new Response(
          JSON.stringify({ error: 'Invalid notification type' }),
          { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
    }

    if (!to || !isValidEmail(to)) {
      return new Response(
        JSON.stringify({ error: 'Invalid or missing recipient email' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // Sanitize all template variables before passing to HTML generator
    const safeVars = Object.fromEntries(
      Object.entries(variables).map(([k, v]) => [k, escapeHtml(v)])
    );
    // For subject lines, use raw vars with CRLF stripping (no HTML escaping)
    const subjectVars = Object.fromEntries(
      Object.entries(variables).map(([k, v]) => [k, sanitizeSubject(v)])
    );

    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'Forgecircle <noreply@circle.forgeash.in>',
        to: [to],
        subject: getSubject(templateKey, subjectVars),
        html: generateHtml(templateKey, safeVars),
      }),
    });

    if (!resendResponse.ok) {
      const error = await resendResponse.text();
      throw new Error(`Resend API error: ${error}`);
    }

    const result = await resendResponse.json();

    return new Response(
      JSON.stringify({ success: true, id: result.id, templateKey, type }),
      { status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  } catch (err) {
    console.error('Function error:', err);
    return new Response(
      JSON.stringify({ error: 'Failed to send notification' }),
      { status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
    );
  }
}

function getSubject(templateKey: string, vars: Record<string, any>) {
  const subjects: Record<string, string> = {
    'mentorship_request': `New Mentorship Request from ${vars.mentee_name}`,
    'mentorship_response': `Mentorship Request ${vars.response_status} - ${vars.mentor_name}`
  };
  return subjects[templateKey] || 'Mentorship Notification';
}

function generateHtml(templateKey: string, vars: Record<string, any>) {
  if (templateKey === 'mentorship_request') {
    return `<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px;">
  <h2>New Mentorship Request</h2>
  <p>Hi ${vars.mentor_name},</p>
  <p><strong>${vars.mentee_name}</strong> has requested mentorship from you.</p>
  <div style="background: #f3f4f6; padding: 20px; border-radius: 6px; margin: 20px 0;">
    <p><strong>About:</strong> ${vars.mentee_bio}</p>
    <p><strong>Goals:</strong> ${vars.mentee_goals}</p>
    <p><strong>Message:</strong> ${vars.request_message}</p>
  </div>
  <a href="https://circle.forgeash.in/mentorship" style="display: inline-block; padding: 12px 24px; background: #2563eb; color: white; text-decoration: none; border-radius: 6px;">View Request</a>
  <p style="font-size: 12px; color: #666; margin-top: 30px;">This is an automated notification. Please do not reply to this email unless instructed.</p>
</body>
</html>`;
  }

  return `<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px;">
  <h2>Mentorship Request Update</h2>
  <p>Hi ${vars.mentee_name},</p>
  <p><strong>${vars.mentor_name}</strong> has ${vars.response_status.toLowerCase()} your mentorship request.</p>
  ${vars.response_message ? `<p><strong>Message:</strong> ${vars.response_message}</p>` : ''}
  <a href="https://circle.forgeash.in/mentorship" style="display: inline-block; padding: 12px 24px; background: #2563eb; color: white; text-decoration: none; border-radius: 6px;">View Details</a>
  <p style="font-size: 12px; color: #666; margin-top: 30px;">This is an automated notification. Please do not reply to this email unless instructed.</p>
</body>
</html>`;
}
