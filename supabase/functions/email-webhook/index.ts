import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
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

serve(async (req) => {
  const body = await req.text();

  // Verify HMAC-SHA256 signature
  const sig = req.headers.get('x-resend-signature') || '';
  const encoder = new TextEncoder();
  const key = await crypto.subtle.importKey(
    'raw',
    encoder.encode(WEBHOOK_SECRET),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const signature = await crypto.subtle.sign('HMAC', key, encoder.encode(body));
  const computed = Array.from(new Uint8Array(signature))
    .map(b => b.toString(16).padStart(2, '0'))
    .join('');

  // Use constant-time comparison to prevent timing attacks
  if (!constantTimeCompare(sig, computed)) {
    return new Response('Unauthorized', { status: 401, headers: corsHeaders(req) });
  }

  const event = JSON.parse(body);
  const { id: eventId, type, data } = event;

  // Replay attack protection — reject webhooks older than 5 minutes
  const eventTimestamp = event.created_at || event.timestamp || data?.created_at;
  if (eventTimestamp) {
    const webhookTime = new Date(eventTimestamp).getTime();
    const now = Date.now();
    const maxAge = 5 * 60 * 1000; // 5 minutes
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
          message: `Spam complaint received for ${data.to}. User has been suppressed.`,
          metadata: { email: data.to, user_id: log?.recipient_user_id, complaint_type: data?.complaint?.type },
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
