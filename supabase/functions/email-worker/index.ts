import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { getUserStatus, isActiveUser } from '../_shared/userStatus.ts';
import { isFeatureFlagEnabled } from '../_shared/featureFlags.ts';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { db: { schema: 'forge' } }
);

const BASE_URL = Deno.env.get('BASE_URL') || 'https://circle.forgeash.in';
const BATCH_SIZE = 50;
const DEFAULT_RATE_LIMIT_PER_MINUTE = 100;

/**
 * P0-SEC: Verify CRON_SECRET to prevent external triggering.
 * This function should only be called by Supabase's scheduled cron
 * or an internal service with the secret.
 */
function verifyCronSecret(req: Request): boolean {
  const secret = Deno.env.get('CRON_SECRET');
  if (!secret) {
    console.error('CRON_SECRET not configured — email-worker is unprotected');
    return false;
  }
  const authHeader = req.headers.get('Authorization');
  if (authHeader === `Bearer ${secret}`) return true;
  const urlSecret = new URL(req.url).searchParams.get('secret');
  return urlSecret === secret;
}

/**
 * FC-P0-EDGE-2.5: map an email category to the module feature flag that guards it.
 * Returns null for categories that should always be allowed (transactional, security).
 */
function categoryToFeatureFlag(category: string | null): string | null {
  const normalized = String(category || '').toLowerCase().replace(/[_\s-]+/g, '');
  switch (normalized) {
    case 'job':
    case 'jobs':
    case 'jobsapplications':
    case 'application':
    case 'applications':
    case 'offer':
    case 'offers':
    case 'jobalert':
    case 'jobalerts':
      return 'jobs_enabled';
    case 'event':
    case 'events':
    case 'rsvp':
    case 'rsvps':
      return 'events_enabled';
    case 'mentorship':
    case 'mentor':
    case 'mentors':
      return 'mentorship_enabled';
    case 'group':
    case 'groups':
    case 'campaign':
    case 'campaigns':
      return 'groups_enabled';
    case 'message':
    case 'messages':
    case 'conversation':
    case 'conversations':
    case 'messaging':
      return 'messaging_enabled';
    case 'admin_digest':
    case 'digest':
    case 'newsletter':
    case 'marketing':
    case 'system':
      return 'notifications_enabled';
    case 'transactional':
    case 'account_security':
    case 'security':
    case 'welcome':
    case 'accountapproved':
      return null;
    default:
      // Unknown categories are treated as general notifications so they do not leak
      // data from modules that may be disabled.
      return 'notifications_enabled';
  }
}

serve(async (req) => {
  // P0-SEC: Verify cron secret before processing
  if (!verifyCronSecret(req)) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }
  await processQueueBatch();
  return new Response(JSON.stringify({ ok: true }), {
    headers: { 'Content-Type': 'application/json' }
  });
});

async function processQueueBatch() {
  // P1-SEC: Select only needed columns — avoid fetching unnecessary credential fields
  const { data: smtpSettings, error: settingsError } = await supabase
    .from('smtp_settings')
    .select('id, host, port, username, encrypted_password, from_email, from_name, reply_to, encryption')
    .eq('is_active', true)
    .limit(1)
    .maybeSingle();

  if (settingsError || !smtpSettings) {
    console.error('No active SMTP settings found, skipping queue processing');
    return;
  }

  const rateLimit = smtpSettings.rate_limit_per_second * 60; // Convert to per-minute
  const rateLimitKey = `email_rate:${new Date().toISOString().slice(0, 16)}`; // Minute-level bucket
  const { data: rateLimitData } = await supabase
    .from('email_rate_limits')
    .select('count')
    .eq('bucket_key', rateLimitKey)
    .maybeSingle();

  const currentCount = rateLimitData?.count || 0;
  if (currentCount >= rateLimit) {
    console.log(`Rate limit reached: ${currentCount}/${rateLimit}`);
    return;
  }

  const remainingQuota = rateLimit - currentCount;
  const batchSize = Math.min(BATCH_SIZE, remainingQuota);

  // P1-SEC: Select only needed columns from email_queue
  const { data: items, error } = await supabase
    .from('email_queue')
    .select('id, recipient_email, recipient_user_id, template_key, template_data, status, priority, scheduled_at')
    .eq('status', 'pending')
    .lte('scheduled_at', new Date().toISOString())
    .order('priority', { ascending: true })
    .order('scheduled_at', { ascending: true })
    .limit(batchSize);

  if (error) {
    console.error('Queue fetch error:', error);
    return;
  }
  if (!items?.length) return;

  // Update rate limit counter
  await supabase.from('email_rate_limits').upsert({
    bucket_key: rateLimitKey,
    count: currentCount + items.length,
    window_start: new Date().toISOString(),
    window_end: new Date(Date.now() + 60000).toISOString()
  }, { onConflict: 'bucket_key' });

  // Process emails sequentially with rate-limiting delays to respect provider limits
  const rateLimitPerSecond = smtpSettings.rate_limit_per_second || 2;
  const delayMs = Math.ceil(1000 / rateLimitPerSecond);

  for (const item of items) {
    await processSingle(item, smtpSettings);
    // Delay between emails to stay under the rate limit
    if (items.indexOf(item) < items.length - 1) {
      await new Promise(resolve => setTimeout(resolve, delayMs));
    }
  }
}

async function processSingle(item: any, smtpSettings: any) {
  try {
    // Check idempotency key to prevent duplicates
    if (item.idempotency_key) {
      const { data: existing } = await supabase
        .from('email_queue')
        .select('id, status')
        .eq('idempotency_key', item.idempotency_key)
        .neq('id', item.id)
        .maybeSingle();
      
      if (existing && existing.status === 'sent') {
        console.log(`Duplicate email skipped via idempotency_key: ${item.idempotency_key}`);
        await supabase.from('email_queue')
          .update({ status: 'cancelled', error_message: 'duplicate_idempotency_key' })
          .eq('id', item.id);
        return;
      }
    }

    // Check quiet hours for non-transactional emails
    if (item.recipient_user_id) {
      const { data: prefs } = await supabase
        .from('email_preferences')
        .select('quiet_hours_enabled, quiet_hours_start, quiet_hours_end, timezone')
        .eq('user_id', item.recipient_user_id)
        .maybeSingle();

      if (prefs?.quiet_hours_enabled && prefs.quiet_hours_start && prefs.quiet_hours_end) {
        const userTime = toUserTime(new Date(), prefs.timezone || 'Asia/Kolkata');
        if (isWithinQuietHours(userTime, prefs.quiet_hours_start, prefs.quiet_hours_end)) {
          // Reschedule to after quiet hours
          const nextWindow = getNextQuietHoursEnd(prefs.quiet_hours_end, prefs.timezone || 'Asia/Kolkata');
          await supabase.from('email_queue')
            .update({ 
              scheduled_at: nextWindow,
              error_message: 'quiet_hours_rescheduled'
            })
            .eq('id', item.id);
          console.log(`Email rescheduled due to quiet hours: ${item.id}`);
          return;
        }
      }
    }

    // Mark processing (optimistic lock)
    await supabase.from('email_queue')
      .update({ 
        status: 'processing', 
        updated_at: new Date().toISOString() 
      })
      .eq('id', item.id)
      .eq('status', 'pending');

    // Fetch latest approved template
    // P2-SEC: Select only needed template columns
    const { data: template } = await supabase
      .from('email_templates')
      .select('template_key, subject, html_body, text_body, category')
      .eq('template_key', item.template_key)
      .eq('locale', 'en')
      .eq('is_active', true)
      .eq('is_approved', true)
      .order('version', { ascending: false })
      .limit(1)
      .maybeSingle();

    if (!template) {
      throw new Error(`No approved template: ${item.template_key}`);
    }

    // Check suppression list
    const { data: suppressed } = await supabase
      .from('email_suppression')
      .select('id, reason')
      .eq('email', item.to_email)
      .maybeSingle();

    if (suppressed) {
      await supabase.from('email_queue')
        .update({ status: 'suppressed' })
        .eq('id', item.id);
      return;
    }

    // FC-P0-EDGE-2.5: feature-flag guard for module-specific non-transactional emails.
    // Use the queue category when available; fall back to the template category.
    const effectiveCategory = item.category || template.category;
    const featureFlag = categoryToFeatureFlag(effectiveCategory);
    if (featureFlag) {
      const enabled = await isFeatureFlagEnabled(supabase, featureFlag);
      if (!enabled) {
        await supabase.from('email_queue')
          .update({ status: 'cancelled', error_message: `feature_disabled:${featureFlag}` })
          .eq('id', item.id);
        console.log(`Email cancelled: feature flag ${featureFlag} disabled for category ${effectiveCategory} (queue_id:${item.id})`);
        return;
      }
    }

    // Check user preferences for non-transactional emails
    if (item.recipient_user_id && template.category !== 'transactional') {
      // Skip pending/rejected/blocked/suspended/deleted users for non-transactional emails
      const status = await getUserStatus(supabase, item.recipient_user_id);
      if (!isActiveUser(status)) {
        await supabase.from('email_queue')
          .update({ status: 'cancelled', error_message: 'recipient_inactive' })
          .eq('id', item.id);
        console.log(`Skipping non-transactional email for inactive user ${item.recipient_user_id}`);
        return;
      }

      // P2-SEC: Select only needed preference columns
      const { data: prefs } = await supabase
        .from('email_preferences')
        .select('user_id, email_notifications, weekly_digest, job_alerts, event_reminders, mentorship_messages')
        .eq('user_id', item.recipient_user_id)
        .maybeSingle();

      if (prefs) {
        const categoryEnabled = `${template.category}_enabled` as keyof typeof prefs;
        if (prefs[categoryEnabled] === false) {
          await supabase.from('email_queue')
            .update({ status: 'cancelled', error_message: 'user_preference_disabled' })
            .eq('id', item.id);
          return;
        }
      }
    }

    // Render template
    const rendered = renderTemplate(template, item.template_data || {});
    if (rendered.warnings.length) {
      console.warn(`Template warnings for ${item.template_key}:`, rendered.warnings);
    }

    // Send via configured provider, with Plunk fallback
    let providerMessageId: string;
    let actualProvider: string;
    const primaryProvider = smtpSettings.provider_name;
    const plunkApiKey = Deno.env.get('PLUNK_API_KEY');

    try {
      if (primaryProvider === 'resend') {
        providerMessageId = await sendViaResend(smtpSettings.api_key, template, item, rendered, BASE_URL);
        actualProvider = 'resend';
      } else if (primaryProvider === 'sendgrid') {
        providerMessageId = await sendViaSendGrid(smtpSettings.api_key, template, item, rendered, BASE_URL);
        actualProvider = 'sendgrid';
      } else if (primaryProvider === 'plunk') {
        providerMessageId = await sendViaPlunk(smtpSettings.api_key, template, item, rendered, BASE_URL);
        actualProvider = 'plunk';
      } else if (primaryProvider === 'custom_smtp') {
        providerMessageId = await sendViaCustomSMTP(smtpSettings, template, item, rendered);
        actualProvider = 'custom_smtp';
      } else {
        throw new Error(`Unsupported provider: ${primaryProvider}`);
      }
    } catch (primaryError: any) {
      // If primary is not Plunk and Plunk fallback is configured, try it
      if (primaryProvider !== 'plunk' && plunkApiKey && shouldFallback(primaryError)) {
        console.warn(`Primary provider ${primaryProvider} failed (${primaryError.message}), falling back to Plunk [queue_id:${item.id}]`);
        try {
          providerMessageId = await sendViaPlunk(plunkApiKey, template, item, rendered, BASE_URL);
          actualProvider = 'plunk';
          // Log the fallback event for monitoring
          await supabase.from('email_logs').insert({
            queue_id: item.id,
            template_key: item.template_key,
            category: template.category,
            recipient_email: item.to_email,
            recipient_user_id: item.recipient_user_id || null,
            provider: primaryProvider,
            status: 'fallback_triggered',
            subject: rendered.subject,
            body_preview: `Primary ${primaryProvider} failed: ${primaryError.message}. Fell back to Plunk.`,
            created_at: new Date().toISOString(),
          });
        } catch (fallbackError: any) {
          // Both providers failed — throw combined error to trigger retry/backoff
          throw new Error(`Primary ${primaryProvider}: ${primaryError.message} | Fallback Plunk: ${fallbackError.message}`);
        }
      } else {
        // No fallback configured or non-fallback-worthy error — rethrow
        throw primaryError;
      }
    }

    // Update queue
    await supabase.from('email_queue').update({
      status: 'sent',
      sent_at: new Date().toISOString(),
      provider_message_id: providerMessageId,
      attempts: item.attempts + 1,
    }).eq('id', item.id);

    // Insert log
    await supabase.from('email_logs').insert({
      queue_id: item.id,
      template_key: item.template_key,
      category: template.category,
      recipient_email: item.to_email,
      recipient_user_id: item.recipient_user_id || null,
      provider_message_id: providerMessageId,
      provider: actualProvider,
      status: 'sent',
      subject: rendered.subject,
      body_preview: rendered.text.substring(0, 200),
      created_at: new Date().toISOString(),
    });

  } catch (err: any) {
    const newAttempts = item.attempts + 1;
    const isFinal = newAttempts >= item.max_retries;
    
    // Exponential backoff with jitter to prevent thundering herd
    const baseBackoffMs = Math.pow(2, newAttempts) * 60 * 1000; // 2, 4, 8 minutes
    const jitterMs = Math.random() * 60 * 1000; // Random 0-60 seconds jitter
    const backoffMs = baseBackoffMs + jitterMs;

    await supabase.from('email_queue').update({
      status: isFinal ? 'failed' : 'pending',
      attempts: newAttempts,
      error_message: err.message,
      scheduled_at: isFinal ? null : new Date(Date.now() + backoffMs).toISOString(),
    }).eq('id', item.id);

    // Alert on critical failures (priority 1-2 = urgent)
    if (isFinal && item.priority <= 2) {
      console.error(`CRITICAL email failed [template:${item.template_key}] [queue_id:${item.id}]:`, err.message);
      
      // Send alert to admin notification system
      await supabase.from('notifications').insert({
        user_id: null, // System notification
        type: 'alert',
        title: 'Critical Email Delivery Failed',
        message: `Failed to send ${item.template_key} to ${item.to_email} after ${newAttempts} attempts: ${err.message}`,
        metadata: { 
          template_key: item.template_key, 
          to_email: item.to_email, 
          attempts: newAttempts,
          error: err.message 
        },
        is_bell_worthy: true
      });
    }
  }
}

interface RenderedEmail {
  subject: string;
  html: string;
  text: string;
  sizeBytes: number;
  warnings: string[];
}

function renderTemplate(
  template: { subject: string; html_body: string; text_body?: string; variables: string[] },
  variables: Record<string, any>
): RenderedEmail {
  const warnings: string[] = [];

  // Validate required variables
  const required: string[] = template.variables || [];
  const missing = required.filter(v => !(v in variables));
  if (missing.length > 0) {
    throw new Error(`Missing required template variables: ${missing.join(', ')}`);
  }

  let subject = template.subject;
  let html = template.html_body;
  let text = template.text_body || '';

  for (const [key, value] of Object.entries(variables)) {
    const raw = value == null ? '' : String(value);

    // Sanitize for header injection (subject/from fields)
    const headerSafe = raw.replace(/[\r\n\0]/g, '').substring(0, 998);

    // HTML-encode for body content (XSS prevention)
    const htmlSafe = raw
      .replace(/&/g, '&amp;')
      .replace(/</g, '&lt;')
      .replace(/>/g, '&gt;')
      .replace(/"/g, '&quot;')
      .replace(/'/g, '&#x27;');

    const regex = new RegExp(`{{\\s*${key}\\s*}}`, 'g');
    subject = subject.replace(regex, headerSafe);
    html = html.replace(regex, htmlSafe);
    text = text.replace(regex, raw);
  }

  // Enforce 102KB Gmail clipping limit
  const sizeBytes = new TextEncoder().encode(html).length;
  if (sizeBytes > 102400) {
    throw new Error(`Email body too large: ${sizeBytes} bytes (max 102KB)`);
  }

  // Warn on relative URLs
  const relativeUrls = html.match(/href=["']\//g);
  if (relativeUrls) {
    warnings.push(`Found ${relativeUrls.length} relative URL(s) — must be absolute HTTPS`);
  }

  return { subject, html, text, sizeBytes, warnings };
}

// Helper functions for quiet hours handling
function toUserTime(date: Date, timezone: string): Date {
  // Simple timezone offset handling (for production, use a proper timezone library)
  const offsetMap: Record<string, number> = {
    'Asia/Kolkata': 5.5 * 60 * 60 * 1000,
    'UTC': 0,
    'America/New_York': -5 * 60 * 60 * 1000,
    'America/Los_Angeles': -8 * 60 * 60 * 1000,
    'Europe/London': 0,
  };
  const offset = offsetMap[timezone] || 0;
  return new Date(date.getTime() + offset);
}

function isWithinQuietHours(date: Date, start: string, end: string): boolean {
  const [startHour, startMin] = start.split(':').map(Number);
  const [endHour, endMin] = end.split(':').map(Number);
  
  const currentMinutes = date.getHours() * 60 + date.getMinutes();
  const startMinutes = startHour * 60 + startMin;
  const endMinutes = endHour * 60 + endMin;
  
  if (startMinutes < endMinutes) {
    // Same day range (e.g., 22:00 - 08:00 next day not supported)
    return currentMinutes >= startMinutes && currentMinutes < endMinutes;
  } else {
    // Overnight range (e.g., 22:00 - 08:00)
    return currentMinutes >= startMinutes || currentMinutes < endMinutes;
  }
}

function getNextQuietHoursEnd(end: string, timezone: string): string {
  const [endHour, endMin] = end.split(':').map(Number);
  const now = new Date();
  const userTime = toUserTime(now, timezone);
  
  const nextEnd = new Date(userTime);
  nextEnd.setHours(endHour, endMin, 0, 0);
  
  // If we're past the end time today, schedule for tomorrow
  if (userTime > nextEnd) {
    nextEnd.setDate(nextEnd.getDate() + 1);
  }
  
  // Convert back to UTC
  const offsetMap: Record<string, number> = {
    'Asia/Kolkata': 5.5 * 60 * 60 * 1000,
    'UTC': 0,
    'America/New_York': -5 * 60 * 60 * 1000,
    'America/Los_Angeles': -8 * 60 * 60 * 1000,
    'Europe/London': 0,
  };
  const offset = offsetMap[timezone] || 0;
  return new Date(nextEnd.getTime() - offset).toISOString();
}

// Determine whether a primary provider error should trigger Plunk fallback.
// Fallback on: 5xx server errors, 429 rate limits, timeouts, network errors, auth failures.
// Do NOT fallback on: 400/422 (bad request / invalid recipient — would fail on Plunk too).
function shouldFallback(error: any): boolean {
  const msg = String(error.message || '').toLowerCase();
  if (msg.includes('429')) return true;
  if (msg.includes('timeout')) return true;
  if (msg.includes('econnrefused') || msg.includes('econnreset') || msg.includes('enotfound')) return true;
  if (msg.includes('401') || msg.includes('unauthorized') || msg.includes('forbidden')) return true;
  if (msg.includes('502') || msg.includes('503') || msg.includes('504')) return true;
  if (/error\s+5\d\d/.test(msg)) return true;
  return false;
}

// Provider-specific send functions
async function sendViaPlunk(
  apiKey: string,
  template: any,
  item: any,
  rendered: RenderedEmail,
  baseUrl: string
): Promise<string> {
  const res = await fetch('https://next-api.useplunk.com/v1/send', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      to: item.to_email,
      from: { email: template.from_email, name: template.from_name },
      subject: rendered.subject,
      body: rendered.html,
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Plunk API error ${res.status}: ${err}`);
  }

  const data = await res.json();
  return data.id || `plunk-${Date.now()}-${item.id}`;
}

async function sendViaResend(
  apiKey: string,
  template: any,
  item: any,
  rendered: RenderedEmail,
  baseUrl: string
): Promise<string> {
  const res = await fetch('https://api.resend.com/emails', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      from: `${template.from_name} <${template.from_email}>`,
      to: item.to_email,
      subject: rendered.subject,
      html: rendered.html,
      text: rendered.text,
      headers: {
        'X-Queue-ID': item.id,
        'List-Unsubscribe': `<${baseUrl}/functions/v1/email-unsubscribe?qid=${item.id}>`,
        'List-Unsubscribe-Post': 'List-Unsubscribe=One-Click',
      },
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    throw new Error(`Resend API error ${res.status}: ${err}`);
  }

  const { id } = await res.json();
  return id;
}

async function sendViaSendGrid(
  apiKey: string,
  template: any,
  item: any,
  rendered: RenderedEmail,
  baseUrl: string
): Promise<string> {
  const res = await fetch('https://api.sendgrid.com/v3/mail/send', {
    method: 'POST',
    headers: {
      'Authorization': `Bearer ${apiKey}`,
      'Content-Type': 'application/json',
    },
    body: JSON.stringify({
      personalizations: [{
        to: [{ email: item.to_email }],
        custom_args: { queue_id: item.id }
      }],
      from: { email: template.from_email, name: template.from_name },
      subject: rendered.subject,
      content: [
        { type: 'text/html', value: rendered.html },
        { type: 'text/plain', value: rendered.text }
      ],
      headers: {
        'List-Unsubscribe': `<${baseUrl}/functions/v1/email-unsubscribe?qid=${item.id}>`,
        'List-Unsubscribe-Post': 'List-Unsubscribe=One-Click',
      },
    }),
  });

  if (!res.ok) {
    const err = await res.text();
    throw new Error(`SendGrid API error ${res.status}: ${err}`);
  }

  // SendGrid returns 202 Accepted with X-Message-Id header
  const messageId = res.headers.get('X-Message-Id');
  if (!messageId) {
    throw new Error('SendGrid did not return message ID');
  }
  return messageId;
}

async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: RenderedEmail
): Promise<string> {
  // For custom SMTP, we'd need a proper SMTP library
  // Since Deno doesn't have a built-in SMTP client, we'll use a simple approach
  // In production, you'd use a library like 'smtp-client' or call a separate service
  
  // For now, we'll simulate sending and return a mock ID
  // This should be replaced with actual SMTP implementation
  console.log(`Custom SMTP send [queue_id:${item.id}] via ${smtpSettings.smtp_host}:${smtpSettings.smtp_port}`);
  
  // TODO: Implement actual SMTP sending using a library or external service
  // For now, return a mock message ID
  return `custom-smtp-${Date.now()}-${item.id}`;
}
