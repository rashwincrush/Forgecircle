import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { isFeatureFlagEnabled, isTenantFeatureEnabled } from '../_shared/featureFlags.ts';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

function isValidEmail(email: string) {
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

// Escape HTML to prevent XSS in email bodies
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
  

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders(req) });
  }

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

    // Feature flag guard: job notifications require the jobs module to be enabled
    // First check global flag (fast path)
    const jobsEnabled = await isFeatureFlagEnabled(serviceSupabase, 'jobs_enabled');
    if (!jobsEnabled) {
      console.log('Job notification skipped: jobs_enabled is false');
      return new Response(
        JSON.stringify({ error: 'Job notifications are currently disabled' }),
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
    const limit = await checkRateLimit('send-job-notification', user.id, 20);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    const body = await req.json();
    const { type, jobId, applicationId, applicantId, status, ...data } = body;

    if (!type || !jobId) {
      return new Response(
        JSON.stringify({ error: 'Missing required fields: type, jobId' }),
        { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
      );
    }

    // FC-SEC-P1: Verify the caller is authorized to send this notification.
    // The caller must be the job owner, the applicant, or have canonical tenant.jobs.manage or tenant.messaging.send permission.
    // This prevents any authenticated user from triggering emails to arbitrary recipients.
    const { data: jobRow } = await serviceSupabase
      .from('jobs')
      .select('created_by, posted_by, user_id, tenant_id')
      .eq('id', jobId)
      .single();

    const ctx = await getAppContext(supabase);
    const hasJobPermission = hasAnyPermission(ctx, [PERMISSIONS.tenant.jobsManage, PERMISSIONS.tenant.messaging]);
    const sameTenant =
      ctx?.active_tenant_id === jobRow?.tenant_id ||
      ctx?.tenant_roles?.some((m) => m.is_active && m.tenant_id === jobRow?.tenant_id);
    const isCallerJobOwner = jobRow && (
      jobRow.created_by === user.id ||
      jobRow.posted_by === user.id ||
      jobRow.user_id === user.id
    );
    const isCallerApplicant = applicantId && applicantId === user.id;

    // Tenant-aware feature flag check: verify the job's tenant has jobs_enabled
    if (jobRow?.tenant_id) {
      const tenantJobsEnabled = await isTenantFeatureEnabled(serviceSupabase, jobRow.tenant_id, 'jobs_enabled');
      if (!tenantJobsEnabled) {
        console.log(`Job notification skipped: jobs_enabled is false for tenant ${jobRow.tenant_id}`);
        return new Response(
          JSON.stringify({ error: 'Job notifications are not enabled for this tenant' }),
          { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
        );
      }
    }

    // For application_submitted: the applicant sends it (to employer)
    // For application_confirmation: the applicant sends it (to themselves)
    // For status_changed/job_approved/job_rejected: the employer/admin sends it (to applicant)
    const isAdminOrOwner = sameTenant && (hasJobPermission || isCallerJobOwner);
    const isApplicantSendingOwnApplication =
      sameTenant &&
      isCallerApplicant &&
      (type === 'application_submitted' || type === 'application_confirmation');
    const isAuthorized = isAdminOrOwner || isApplicantSendingOwnApplication;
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
    let variables = {};

    switch (type) {
      case 'application_submitted':
        templateKey = 'jobs_application_submitted';
        to = data.employerEmail;
        variables = {
          employer_name: data.employerName,
          job_title: data.jobTitle,
          company_name: data.companyName,
          applicant_name: data.applicantName,
          applicant_email: data.applicantEmail,
          applied_at: new Date().toLocaleString()
        };
        break;
      case 'application_confirmation':
        templateKey = 'jobs_application_confirmation';
        to = data.applicantEmail;
        variables = {
          applicant_name: data.applicantName,
          job_title: data.jobTitle,
          company_name: data.companyName,
          job_location: data.jobLocation,
          applied_at: new Date().toLocaleString()
        };
        break;
      case 'status_changed':
        templateKey = 'jobs_application_status_changed';
        to = data.applicantEmail;
        variables = {
          applicant_name: data.applicantName,
          job_title: data.jobTitle,
          company_name: data.companyName,
          application_status: status,
          status_message: data.message || ''
        };
        break;
      case 'job_approved':
        templateKey = 'jobs_approved';
        to = data.employerEmail;
        variables = {
          employer_name: data.employerName,
          job_title: data.jobTitle
        };
        break;
      case 'job_rejected':
        templateKey = 'jobs_rejected';
        to = data.employerEmail;
        variables = {
          employer_name: data.employerName,
          job_title: data.jobTitle,
          rejection_reason: data.rejectionReason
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

    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'Forgecircle <noreply@circle.forgeash.in>',
        to: [to],
        subject: getSubject(templateKey, variables),
        html: generateHtml(templateKey, variables),
      }),
    });

    if (!resendResponse.ok) {
      const error = await resendResponse.text();
      throw new Error(`Resend API error: ${error}`);
    }

    const result = await resendResponse.json();

    return new Response(
      JSON.stringify({ success: true, id: result.id, templateKey }),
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
    'jobs_application_submitted': `New Job Application: ${vars.job_title}`,
    'jobs_application_confirmation': `Application Submitted: ${vars.job_title}`,
    'jobs_application_status_changed': `Application Update: ${vars.job_title}`,
    'jobs_approved': `Job Approved: ${vars.job_title}`,
    'jobs_rejected': `Job Update: ${vars.job_title}`
  };
  return sanitizeSubject(subjects[templateKey] || 'Job Notification');
}

function generateHtml(templateKey: string, vars: Record<string, any>) {
  return `<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px;">
  <h2>Job Notification</h2>
  <p>This is an automated notification about your job posting.</p>
  <p style="font-size: 12px; color: #666;">This is an automated notification. Please do not reply to this email unless instructed.</p>
</body>
</html>`;
}
