# ForgeCircle Batch 2 Edge Function Fixes
## Notifications + News + Messaging APIs

**Date:** 2026-07-21  
**Scope:** PROJ-FORGECIRCLE only

---

## Issue 1: Unimplemented SMTP in email-worker

### Location
`supabase/functions/email-worker/index.ts` lines 657-674

### Problem
The `sendViaCustomSMTP()` function is a stub that returns a mock message ID instead of actually sending emails. This breaks email delivery for users with custom SMTP configured.

### Current Code (BROKEN)
```typescript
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
```

### Solution

Use the `deno-smtp` library (available on deno.land/x) or call an external SMTP relay service. Here's the implementation:

```typescript
import { SmtpClient } from "https://deno.land/x/smtp@v0.16.2/mod.ts";

async function sendViaCustomSMTP(
  smtpSettings: any,
  template: any,
  item: any,
  rendered: RenderedEmail
): Promise<string> {
  if (!smtpSettings.smtp_host || !smtpSettings.smtp_port) {
    throw new Error('SMTP host and port are required');
  }

  if (!smtpSettings.smtp_username || !smtpSettings.smtp_password) {
    throw new Error('SMTP username and password are required');
  }

  const client = new SmtpClient();

  try {
    // Connect to SMTP server
    await client.connectTLS({
      hostname: smtpSettings.smtp_host,
      port: smtpSettings.smtp_port,
      username: smtpSettings.smtp_username,
      password: smtpSettings.smtp_password,
    });

    // Send email
    await client.send({
      from: smtpSettings.from_email || 'noreply@forgecircle.com',
      to: item.to_email,
      subject: rendered.subject,
      content: rendered.text,
      html: rendered.html,
    });

    // Close connection
    await client.close();

    // Generate message ID (use timestamp + random)
    const messageId = `${Date.now()}-${Math.random().toString(36).substr(2, 9)}@${smtpSettings.smtp_host}`;
    console.log(`SMTP email sent [queue_id:${item.id}] [message_id:${messageId}]`);
    
    return messageId;
  } catch (err) {
    console.error(`SMTP error [queue_id:${item.id}]:`, err.message);
    throw new Error(`SMTP send failed: ${err.message}`);
  }
}
```

### Testing
```bash
# Test SMTP connection
curl -X POST http://localhost:54321/functions/v1/email-worker \
  -H "Authorization: Bearer $CRON_SECRET" \
  -H "Content-Type: application/json" \
  -d '{"test": true}'
```

### Verification
- Check `email_queue` table for `status = 'sent'` with `provider = 'custom_smtp'`
- Check `email_logs` table for successful SMTP sends
- Verify `provider_message_id` is not a mock ID

---

## Issue 2: Missing Validation in send-job-notification

### Location
`supabase/functions/send-job-notification/index.ts` lines 66-107

### Problem
The function doesn't validate that the job exists before checking authorization. This could leak job IDs via timing attacks and causes unhandled errors.

### Current Code (BROKEN)
```typescript
const { data: jobRow } = await serviceSupabase
  .from('jobs')
  .select('created_by, posted_by, user_id')
  .eq('id', jobId)
  .single();  // <-- No error handling if job doesn't exist

const { data: callerProfile } = await serviceSupabase
  .from('profiles')
  .select('role')
  .eq('id', user.id)
  .single();  // <-- No error handling
```

### Solution

Add proper validation and error handling:

```typescript
// Validate job exists
const { data: jobRow, error: jobError } = await serviceSupabase
  .from('jobs')
  .select('created_by, posted_by, user_id')
  .eq('id', jobId)
  .single();

if (jobError || !jobRow) {
  return new Response(
    JSON.stringify({ error: 'Job not found' }),
    { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate caller profile exists
const { data: callerProfile, error: profileError } = await serviceSupabase
  .from('profiles')
  .select('role')
  .eq('id', user.id)
  .single();

if (profileError || !callerProfile) {
  return new Response(
    JSON.stringify({ error: 'User profile not found' }),
    { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

const isCallerAdmin = callerProfile.role === 'admin' || callerProfile.role === 'super_admin';
const isCallerJobOwner = jobRow && (
  jobRow.created_by === user.id ||
  jobRow.posted_by === user.id ||
  jobRow.user_id === user.id
);
const isCallerApplicant = applicantId && applicantId === user.id;

// For application_submitted: the applicant sends it (to employer)
// For application_confirmation: the applicant sends it (to themselves)
// For status_changed/job_approved/job_rejected: the employer/admin sends it (to applicant)
const isAuthorized = isCallerAdmin || isCallerJobOwner || isCallerApplicant;
if (!isAuthorized) {
  return new Response(
    JSON.stringify({ error: 'Forbidden: you are not authorized to send this notification' }),
    { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}
```

### Additional: Add Rate Limiting

```typescript
// Add rate limiting to prevent notification spam
const rateLimitKey = `job_notif:${user.id}:${new Date().toISOString().slice(0, 13)}`; // Per hour
const { data: rateLimitData } = await supabase
  .from('notification_rate_limits')
  .select('count')
  .eq('key', rateLimitKey)
  .maybeSingle();

const currentCount = rateLimitData?.count || 0;
if (currentCount >= 50) { // Max 50 job notifications per hour
  return new Response(
    JSON.stringify({ error: 'Rate limit exceeded: maximum 50 notifications per hour' }),
    { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Increment rate limit counter
await supabase.from('notification_rate_limits').upsert({
  key: rateLimitKey,
  count: currentCount + 1,
  window_start: new Date().toISOString(),
  window_end: new Date(Date.now() + 3600000).toISOString()
}, { onConflict: 'key' });
```

---

## Issue 3: Missing Error Handling in email-worker Template Rendering

### Location
`supabase/functions/email-worker/index.ts` lines 424-474

### Problem
The `renderTemplate()` function throws on missing variables, causing the email queue to fail silently without proper error logging.

### Current Code (INCOMPLETE)
```typescript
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
  // ... rest of function
}
```

### Solution

Add graceful degradation with fallback values:

```typescript
function renderTemplate(
  template: { subject: string; html_body: string; text_body?: string; variables: string[] },
  variables: Record<string, any>
): RenderedEmail {
  const warnings: string[] = [];

  // Validate required variables with fallback
  const required: string[] = template.variables || [];
  const missing = required.filter(v => !(v in variables));
  
  if (missing.length > 0) {
    // Log warning but don't fail — use fallback values
    console.warn(`Missing template variables for ${template.subject}: ${missing.join(', ')}`);
    warnings.push(`Missing variables: ${missing.join(', ')}`);
    
    // Add fallback values for missing variables
    for (const v of missing) {
      variables[v] = `[${v}]`; // Placeholder value
    }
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
```

---

## Issue 4: Missing Validation in send-external-notification

### Location
`supabase/functions/send-external-notification/index.ts`

### Problem
Similar to send-job-notification, missing input validation and error handling.

### Solution

Add validation for all required fields:

```typescript
// Validate required fields
const requiredFields = ['recipient_id', 'type', 'title', 'message'];
const missingFields = requiredFields.filter(f => !body[f]);

if (missingFields.length > 0) {
  return new Response(
    JSON.stringify({ error: `Missing required fields: ${missingFields.join(', ')}` }),
    { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate recipient exists
const { data: recipient, error: recipientError } = await supabase
  .from('profiles')
  .select('id, email')
  .eq('id', body.recipient_id)
  .single();

if (recipientError || !recipient) {
  return new Response(
    JSON.stringify({ error: 'Recipient not found' }),
    { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate notification type
const validTypes = ['job', 'mentorship', 'event', 'message', 'system', 'alert'];
if (!validTypes.includes(body.type)) {
  return new Response(
    JSON.stringify({ error: `Invalid notification type: ${body.type}` }),
    { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate message length
if (body.message.length > 1000) {
  return new Response(
    JSON.stringify({ error: 'Message too long (max 1000 characters)' }),
    { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}
```

---

## Issue 5: Missing Idempotency in Notification Functions

### Location
Multiple notification creation functions

### Problem
Notification functions don't use idempotency keys, leading to duplicate notifications on retry.

### Solution

Add idempotency key support:

```typescript
// In send-job-notification
const idempotencyKey = `job_notif:${jobId}:${type}:${applicantId || data.employerEmail}:${Date.now()}`;

// Check if notification already sent
const { data: existing } = await supabase
  .from('notifications')
  .select('id')
  .eq('idempotency_key', idempotencyKey)
  .maybeSingle();

if (existing) {
  console.log(`Notification already sent [idempotency_key:${idempotencyKey}]`);
  return new Response(
    JSON.stringify({ success: true, id: existing.id, duplicate: true }),
    { status: 200, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Create notification with idempotency key
const { data: notification } = await supabase
  .from('notifications')
  .insert({
    recipient_id: recipientId,
    type: body.type,
    title: body.title,
    message: body.message,
    idempotency_key: idempotencyKey,
    metadata: body.metadata || {}
  })
  .select('id')
  .single();
```

---

## Issue 6: Missing Request Validation in send-mentorship-notification

### Location
`supabase/functions/send-mentorship-notification/index.ts`

### Problem
No validation of mentorship relationship before sending notification.

### Solution

```typescript
// Validate mentorship relationship exists
const { data: mentorship, error: mentorshipError } = await supabase
  .from('mentorship_relationships')
  .select('id, mentor_id, mentee_id, status')
  .eq('id', body.mentorship_id)
  .single();

if (mentorshipError || !mentorship) {
  return new Response(
    JSON.stringify({ error: 'Mentorship relationship not found' }),
    { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate caller is mentor or mentee
const isMentor = mentorship.mentor_id === user.id;
const isMentee = mentorship.mentee_id === user.id;
const isAdmin = callerProfile?.role === 'admin' || callerProfile?.role === 'super_admin';

if (!isMentor && !isMentee && !isAdmin) {
  return new Response(
    JSON.stringify({ error: 'Forbidden: you are not part of this mentorship' }),
    { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}

// Validate mentorship status allows notifications
if (mentorship.status !== 'active') {
  return new Response(
    JSON.stringify({ error: 'Mentorship is not active' }),
    { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } }
  );
}
```

---

## Testing Checklist

- [ ] SMTP implementation sends real emails
- [ ] Job notification validates job exists
- [ ] Job notification validates authorization
- [ ] Job notification respects rate limits
- [ ] Template rendering handles missing variables gracefully
- [ ] Mentorship notification validates relationship
- [ ] External notification validates recipient
- [ ] All notifications use idempotency keys
- [ ] Email queue processes successfully
- [ ] No duplicate notifications sent

---

## Deployment Notes

1. Update `deno.json` to include `deno-smtp` dependency
2. Test SMTP configuration with test email
3. Monitor email queue for failures
4. Verify notification logs for proper error messages
5. Test rate limiting with load testing

