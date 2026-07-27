import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { db: { schema: 'public' } }
);

const WEBHOOK_SECRET = Deno.env.get('RESEND_WEBHOOK_SECRET')!;

// Constant-time comparison to prevent timing attacks
function constantTimeCompare(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

/**
 * Verify Resend webhook signature using Standard Webhooks spec (svix).
 * Resend sends three headers: svix-id, svix-timestamp, svix-signature.
 * Signature = "v1," + base64(hmac_sha256(base64_decode(secret), svix_id + "." + svix_timestamp + "." + body))
 * The secret is base64-encoded, optionally prefixed with "whsec_".
 */
async function verifyResendWebhook(
  body: string,
  svixId: string,
  svixTimestamp: string,
  svixSignature: string,
  secret: string
): Promise<boolean> {
  if (!svixId || !svixTimestamp || !svixSignature) return false;

  // P0-SEC: Replay protection — tightened from 30s to 5s to minimize replay attack window
  const now = Math.floor(Date.now() / 1000);
  const ts = parseInt(svixTimestamp, 10);
  if (isNaN(ts) || Math.abs(now - ts) > 5) return false;

  // Strip whsec_ prefix and decode the base64 secret
  const secretB64 = secret.startsWith('whsec_') ? secret.slice(6) : secret;
  let keyBytes: Uint8Array;
  try {
    const binary = atob(secretB64);
    keyBytes = new Uint8Array(binary.length);
    for (let i = 0; i < binary.length; i++) keyBytes[i] = binary.charCodeAt(i);
  } catch {
    return false;
  }

  const signedContent = `${svixId}.${svixTimestamp}.${body}`;
  const key = await crypto.subtle.importKey(
    'raw',
    keyBytes,
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const signature = await crypto.subtle.sign(
    'HMAC',
    key,
    new TextEncoder().encode(signedContent)
  );
  // Base64 encode the signature
  const computedB64 = btoa(String.fromCharCode(...new Uint8Array(signature)));
  const expected = `v1,${computedB64}`;

  // The svix-signature header may contain multiple space-separated signatures (for rotation)
  const signatures = svixSignature.split(' ');
  for (const sig of signatures) {
    if (constantTimeCompare(sig, expected)) return true;
  }
  return false;
}

serve(async (req) => {
  const body = await req.text();

  // Verify Standard Webhooks (svix) signature — Resend uses this spec
  const svixId = req.headers.get('svix-id') || '';
  const svixTimestamp = req.headers.get('svix-timestamp') || '';
  const svixSignature = req.headers.get('svix-signature') || '';

  if (!await verifyResendWebhook(body, svixId, svixTimestamp, svixSignature, WEBHOOK_SECRET)) {
    return new Response('Unauthorized', { status: 401, headers: corsHeaders(req) });
  }

  const event = JSON.parse(body);
  const { id: eventId, type, data } = event;

  // P2-SEC: Validate webhook payload schema before processing
  if (!eventId || typeof eventId !== 'string') {
    return new Response('Invalid payload: missing event id', { status: 400, headers: corsHeaders(req) });
  }
  if (!type || typeof type !== 'string') {
    return new Response('Invalid payload: missing event type', { status: 400, headers: corsHeaders(req) });
  }
  // Only accept known Resend event types
  const VALID_EVENT_TYPES = [
    'email.sent', 'email.delivered', 'email.delivery_delayed',
    'email.bounced', 'email.complained', 'email.opened', 'email.clicked',
    'email.failed',
  ];
  if (!VALID_EVENT_TYPES.includes(type)) {
    console.warn(`[email-webhook] Unknown event type: ${type}`);
    // Still process unknown types but log them — don't reject (forward-compatible)
  }
  if (!data || typeof data !== 'object') {
    return new Response('Invalid payload: missing data object', { status: 400, headers: corsHeaders(req) });
  }

  // P2-SEC: Replay attack protection — reject webhooks older than 2 minutes
  const eventTimestamp = event.created_at || event.timestamp || data?.created_at;
  if (eventTimestamp) {
    const webhookTime = new Date(eventTimestamp).getTime();
    const now = Date.now();
    const maxAge = 2 * 60 * 1000; // 2 minutes (tightened from 5)
    if (!isNaN(webhookTime) && now - webhookTime > maxAge) {
      console.error('Email webhook timestamp too old, possible replay attack');
      return new Response('Invalid timestamp', { status: 401, headers: corsHeaders(req) });
    }
  }

  // Idempotency check — skip if already processed
  const { data: existing } = await supabase
    .from('email_webhook_events')
    .select('id')
    .eq('event_id', eventId)
    .maybeSingle();

  if (existing) {
    return new Response(JSON.stringify({ ok: true, note: 'already_processed' }), {
      headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
    });
  }

  // Log event immediately (idempotency record)
  await supabase.from('email_webhook_events').insert({
    event_id: eventId,
    provider: 'resend',
    event_type: type,
    recipient_email: data?.to,
    message_id: data?.email_id,
    payload: event,
    processed: false,
  });

  // Route by event type
  switch (type) {
    case 'email.delivered':
      if (data?.email_id) {
        await supabase.from('email_logs')
          .update({ 
            status: 'delivered',
            provider_response: data,
            esp_message_id: data.email_id
          })
          .eq('provider_message_id', data.email_id);
      }
      break;

    case 'email.bounced': {
      const isHard = data?.bounce?.type === 'permanent' ||
        ['550', '551', '552', '553', '554'].includes(String(data?.bounce?.code || '').substring(0, 3));

      await supabase.from('email_logs').update({
        status: 'bounced',
        bounced_at: new Date().toISOString(),
        bounce_type: isHard ? 'hard' : 'soft',
        bounce_code: String(data?.bounce?.code || ''),
        bounce_reason: data?.bounce?.message || '',
        provider_response: data,
        esp_message_id: data?.email_id
      }).eq('provider_message_id', data?.email_id);

      // Hard bounce → immediate suppression
      if (isHard && data?.to) {
        const { data: log } = await supabase
          .from('email_logs')
          .select('recipient_user_id, queue_id')
          .eq('provider_message_id', data.email_id)
          .maybeSingle();

        await supabase.from('email_suppression').upsert({
          email: data.to,
          user_id: log?.recipient_user_id,
          reason: 'hard_bounce',
          bounce_code: String(data?.bounce?.code || ''),
          bounce_reason: data?.bounce?.message || '',
          suppressed_by: 'system',
          source_queue_id: log?.queue_id,
        }, { onConflict: 'email' });
      }
      break;
    }

    case 'email.complained': {
      await supabase.from('email_logs').update({
        status: 'complained',
        complained_at: new Date().toISOString(),
        complaint_feedback_type: data?.complaint?.type || 'abuse',
        provider_response: data,
        esp_message_id: data?.email_id
      }).eq('provider_message_id', data?.email_id);

      // Complaint → immediate suppression + alert
      if (data?.to) {
        const { data: log } = await supabase
          .from('email_logs')
          .select('recipient_user_id, queue_id')
          .eq('provider_message_id', data.email_id)
          .maybeSingle();

        await supabase.from('email_suppression').upsert({
          email: data.to,
          user_id: log?.recipient_user_id,
          reason: 'spam_complaint',
          suppressed_by: 'system',
          source_queue_id: log?.queue_id,
        }, { onConflict: 'email' });

        // Log without PII — use user_id only, redact email
        const safeEmail = data.to ? data.to.replace(/^(.).*(@.*)$/, '$1***$2') : '[null]';
        console.error(`SPAM COMPLAINT [email:${safeEmail}] [user_id:${log?.recipient_user_id}]`);
        
        // Send alert to admin notification system
        await supabase.from('notifications').insert({
          user_id: null, // System notification
          type: 'alert',
          title: 'Spam Complaint Detected',
          message: `Spam complaint received for ${data.to ? data.to.replace(/^(.).*(@.*)$/, '$1***$2') : '[unknown]'}. User has been suppressed.`,
          // P0-SEC: Redact email in metadata to prevent PII storage in notifications
          metadata: { email: data.to ? data.to.replace(/^(.).*(@.*)$/, '$1***$2') : null, user_id: log?.recipient_user_id, complaint_type: data?.complaint?.type },
          is_bell_worthy: true
        });
      }
      break;
    }

    case 'email.opened':
      if (data?.email_id) {
        await supabase.from('email_logs').update({
          status: 'opened',
          opened_at: new Date().toISOString(),
          esp_message_id: data.email_id
        }).eq('provider_message_id', data.email_id);
      }
      break;

    case 'email.clicked':
      if (data?.email_id) {
        await supabase.from('email_logs').update({
          status: 'clicked',
          clicked_at: new Date().toISOString(),
          link_clicked: data?.click?.link || '',
          esp_message_id: data.email_id
        }).eq('provider_message_id', data.email_id);
      }
      break;

    case 'email.sent':
      // Already handled when we sent the email
      break;
  }

  // Mark processed
  await supabase.from('email_webhook_events')
    .update({ processed: true, processed_at: new Date().toISOString() })
    .eq('event_id', eventId);

  return new Response(JSON.stringify({ ok: true }), {
    headers: { ...corsHeaders(req), 'Content-Type': 'application/json' }
  });
});
