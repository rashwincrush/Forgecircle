import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { isFeatureFlagEnabled, isTenantFeatureEnabled } from '../_shared/featureFlags.ts';
import { callLLM } from '../_shared/llmProxy.ts';
import { redactName } from '../_shared/pii.ts';

const GROQ_API_KEY = Deno.env.get('GROQ_API_KEY');
const RESEND_API_KEY = Deno.env.get('RESEND_API_KEY');
const RESEND_API_URL = 'https://api.resend.com/emails';

// Escape HTML to prevent XSS in email bodies
function escapeHtml(str: string | null | undefined): string {
  if (str == null) return '';
  return String(str)
    .replace(/&/g, '&amp;')
    .replace(/</g, '&lt;')
    .replace(/>/g, '&gt;')
    .replace(/"/g, '&quot;')
    .replace(/'/g, '&#x27;');
}

interface UserProfile {
  id: string;
  email: string;
  full_name: string | null;
  current_job_title: string | null;
}

interface JobNotification {
  id: string;
  title: string;
  message: string;
  data: {
    job_id: string;
    alert_id: string;
    ai_score: number;
    ai_reason: string;
  };
  created_at: string;
}

interface EmailIntroResult {
  intro: string;
}

Deno.serve(async (req: Request) => {
  // Only allow POST requests
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  // AUTHORIZATION: Only callable by Supabase cron or with CRON_SECRET
  // P0-SEC fix (2026-08-02): Fail closed when CRON_SECRET is not set.
  // Previously, if CRON_SECRET was unset, any caller could bypass by setting
  // x-supabase-cron: 1 header. Now requires CRON_SECRET to be configured.
  const cronSecret = Deno.env.get('CRON_SECRET');
  if (!cronSecret) {
    console.error('CRON_SECRET not configured — send-weekly-digest is unprotected');
    return new Response(JSON.stringify({ error: 'Server misconfigured' }), {
      status: 503,
      headers: { 'Content-Type': 'application/json' }
    });
  }
  const reqSecret = req.headers.get('x-cron-secret') || '';
  const isSupabaseCron = req.headers.get('x-supabase-cron') === '1';

  if (!isSupabaseCron && reqSecret !== cronSecret) {
    return new Response(JSON.stringify({ error: 'Forbidden: cron-only endpoint' }), {
      status: 403,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  try {
    // Initialize Supabase client
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey, { db: { schema: 'public' } });

    // Feature flag guard: weekly digest requires jobs and job alerts to be enabled
    const jobsEnabled = await isFeatureFlagEnabled(supabase, 'jobs_enabled');
    const jobAlertsEnabled = await isFeatureFlagEnabled(supabase, 'job_alerts_enabled');
    if (!jobsEnabled || !jobAlertsEnabled) {
      console.log('Weekly digest skipped: feature flags disabled', { jobsEnabled, jobAlertsEnabled });
      return new Response(JSON.stringify({
        success: false,
        message: 'Weekly digest disabled by feature flags',
        skipped: true
      }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    console.log('Starting weekly digest generation...');

    // Fetch all users with active job alerts
    const { data: usersWithAlerts, error: usersError } = await supabase
      .from('job_alerts')
      .select('user_id')
      .eq('is_active', true);

    if (usersError) {
      console.error('Error fetching users with alerts');
      return new Response(JSON.stringify({ error: 'Failed to fetch users' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    if (!usersWithAlerts || usersWithAlerts.length === 0) {
      console.log('No users with active alerts');
      return new Response(JSON.stringify({ message: 'No users to process', processed: 0 }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    // Get unique user IDs
    const uniqueUserIds = [...new Set(usersWithAlerts.map(a => a.user_id))];
    console.log(`Processing ${uniqueUserIds.length} users...`);

    // Cache per-tenant feature checks to avoid N+1 RPC calls across users in the same tenant.
    const tenantFeatureCache = new Map<string, Map<string, boolean>>();

    let totalEmailsSent = 0;

    for (const userId of uniqueUserIds) {
      // P2-SEC: Select only needed columns instead of select('*')
      const { data: profile } = await supabase
        .from('profiles')
        .select('id, email, full_name, current_job_title, tenant_id')
        .eq('id', userId)
        .single();

      if (!profile || !profile.email) {
        console.log(`Skipping user ${userId}: no profile or email`);
        continue;
      }

      // Tenant-aware feature flag check: skip users whose tenant doesn't have jobs_enabled or job_alerts_enabled
      if (profile.tenant_id) {
        let tenantCache = tenantFeatureCache.get(profile.tenant_id);
        if (!tenantCache) {
          tenantCache = new Map<string, boolean>();
          tenantFeatureCache.set(profile.tenant_id, tenantCache);
        }

        const features = ['jobs_enabled', 'job_alerts_enabled'];
        for (const feature of features) {
          if (!tenantCache.has(feature)) {
            tenantCache.set(feature, await isTenantFeatureEnabled(supabase, profile.tenant_id, feature));
          }
        }

        const tenantJobsOk = tenantCache.get('jobs_enabled') ?? false;
        const tenantAlertsOk = tenantCache.get('job_alerts_enabled') ?? false;
        if (!tenantJobsOk || !tenantAlertsOk) {
          console.log(`Skipping user ${userId}: tenant ${profile.tenant_id} does not have jobs_enabled or job_alerts_enabled`);
          continue;
        }
      }

      // Fetch job notifications from the past week
      const oneWeekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();

      // P2-SEC: Select only needed columns
      const { data: notifications } = await supabase
        .from('notifications')
        .select('id, notification_type, title, message:body, data:payload, created_at')
        .eq('user_id', userId)
        .eq('notification_type', 'job_alert')
        .gte('created_at', oneWeekAgo)
        .order('created_at', { ascending: false })
        .limit(5);

      if (!notifications || notifications.length === 0) {
        console.log(`No job notifications for user ${userId} this week`);
        continue;
      }

      console.log(`Found ${notifications.length} job matches for user ${userId}`);

      // Generate personalized email intro
      const introResult = await generateEmailIntro(profile, notifications);

      // Build email content
      const emailContent = buildEmailContent(profile, notifications, introResult.intro);

      // Send email via Resend
      const emailSent = await sendEmail(profile.email, emailContent);

      if (emailSent) {
        totalEmailsSent++;
        console.log(`Weekly digest sent to user ${userId}`);
      } else {
        console.error(`Failed to send email to user ${userId}`);
      }
    }

    console.log(`Weekly digest complete. Sent ${totalEmailsSent} emails.`);

    return new Response(JSON.stringify({
      message: 'Weekly digest sent successfully',
      processed: uniqueUserIds.length,
      emails_sent: totalEmailsSent
    }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' }
    });

  } catch (error) {
    console.error('Error in send-weekly-digest');
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' }
    });
  }
});

async function generateEmailIntro(
  profile: UserProfile,
  notifications: JobNotification[]
): Promise<EmailIntroResult> {
  // P0-SEC: Redact user name before sending to LLM
  const userName = redactName(profile.full_name) || 'there';
  const bestMatch = notifications[0]; // Highest score due to ordering
  const jobCount = notifications.length;

  const systemPrompt = `You are a job search assistant. Write a personalized 3-sentence email intro for a weekly job digest.

Return ONLY a valid JSON object with this exact structure:
{
  "intro": "3-sentence personalized email intro"
}

Guidelines:
- Exactly 3 sentences
- Mention the user's name
- Highlight the best match (highest score)
- Provide one insight about the jobs found
- Be factual, no hype
- Professional tone`;

  const userPrompt = `User: ${userName}
Best Match: ${bestMatch.title} (Score: ${bestMatch.data.ai_score}/100)
Total Jobs This Week: ${jobCount}

Write a 3-sentence email intro. Return ONLY the JSON object.`;

  try {
    // P0-SEC: Use centralized llmProxy with circuit breaker + provider fallback
    const result = await callLLM({
      feature: 'weekly-digest-intro',
      userId: profile.id,
      messages: [
        { role: 'system', content: systemPrompt },
        { role: 'user', content: userPrompt },
      ],
      jsonMode: true,
      maxTokens: 150,
      temperature: 0.5,
    });

    // P2-SEC: Explicit fallback text if LLM fails or returns empty
    const fallbackIntro = 'Here are your job matches from this week.';
    if (result.fallbackUsed || !result.raw) {
      console.warn('[weekly-digest] LLM fallback used for intro, using default text');
      return { intro: fallbackIntro };
    }

    const cleaned = result.raw.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/\s*```$/i, '').trim();
    const parsed = JSON.parse(cleaned);
    return { intro: parsed.intro || 'Here are your job matches from this week.' };
  } catch (error) {
    console.error('Error calling LLM for email intro:', error);
    return { intro: 'Here are your job matches from this week.' };
  }
}

function buildEmailContent(
  profile: UserProfile,
  notifications: JobNotification[],
  intro: string
): string {
  const userName = escapeHtml(profile.full_name) || 'there';
  
  let content = `
    <div style="font-family: Arial, sans-serif; max-width: 600px; margin: 0 auto; padding: 20px;">
      <h2 style="color: #1a365d;">Your Weekly Job Digest</h2>
      <p style="color: #4a5568; line-height: 1.6;">${escapeHtml(intro)}</p>
      
      <div style="margin-top: 30px;">
        <h3 style="color: #2d3748; border-bottom: 2px solid #e2e8f0; padding-bottom: 10px;">Top Job Matches This Week</h3>
  `;

  notifications.forEach((notif, index) => {
    content += `
      <div style="margin: 20px 0; padding: 15px; background: #f7fafc; border-left: 4px solid #3182ce; border-radius: 4px;">
        <h4 style="color: #2d3748; margin: 0 0 5px 0;">${escapeHtml(notif.title)}</h4>
        <p style="color: #4a5568; margin: 0 0 10px 0; font-size: 14px;">${escapeHtml(notif.message)}</p>
      </div>
    `;
  });

  content += `
      </div>
      
      <div style="margin-top: 30px; padding: 15px; background: #ebf8ff; border-radius: 4px;">
        <p style="color: #2c5282; margin: 0; font-size: 14px;">
          <strong>Tip:</strong> Adjust your job alert settings to get more relevant matches.
        </p>
      </div>
      
      <div style="margin-top: 30px; text-align: center; color: #718096; font-size: 12px;">
        <p>You're receiving this because you have active job alerts.</p>
        <p>Alumni Portal - Your Career Network</p>
      </div>
    </div>
  `;

  return content;
}

async function sendEmail(to: string, htmlContent: string): Promise<boolean> {
  if (!RESEND_API_KEY) {
    console.error('RESEND_API_KEY not configured');
    return false;
  }

  try {
    const response = await fetch(RESEND_API_URL, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${RESEND_API_KEY}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'Alumni Portal <noreply@alumniportal.com>',
        to: [to],
        subject: 'Your Weekly Job Digest',
        html: htmlContent,
      }),
    });

    if (!response.ok) {
      const errorData = await response.json();
      console.error('Resend API error:', errorData);
      return false;
    }

    return true;
  } catch (error) {
    console.error('Error sending email:', error);
    return false;
  }
}
