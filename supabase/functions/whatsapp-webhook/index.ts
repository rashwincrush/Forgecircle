import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { checkRateLimit } from '../_shared/rateLimit.ts';

/**
 * WhatsApp Business API Webhook Handler (STUB)
 *
 * Receives webhooks from Meta/WhatsApp Business API:
 *   - Message status updates (sent, delivered, read, failed)
 *   - Inbound messages from users (opt-in, replies)
 *   - Verification handshake (GET with hub.challenge)
 *
 * STUB MODE: Logs all webhook events to `whatsapp_webhook_log` table.
 * Does not process messages yet — just acknowledges and stores.
 *
 * WhatsApp Business API webhook verification:
 *   GET  /whatsapp-webhook?hub.mode=subscribe&hub.challenge=XXX&hub.verify_token=YYY
 *   POST /whatsapp-webhook  (with X-Hub-Signature-256 header)
 *
 * Required env vars:
 *   - WHATSAPP_APP_SECRET     — Meta App Secret for signature verification
 *   - WHATSAPP_VERIFY_TOKEN   — Your custom verify token (set in Meta dashboard)
 *   - SUPABASE_URL
 *   - SUPABASE_SERVICE_ROLE_KEY
 *
 * When ready to go live:
 *   1. Set WHATSAPP_APP_SECRET and WHATSAPP_VERIFY_TOKEN as edge function secrets
 *   2. Configure webhook URL in Meta Business dashboard:
 *      https://<your-project>.supabase.co/functions/v1/whatsapp-webhook
 *   3. Subscribe to message_status and messages webhook fields
 *   4. Implement message processing in the POST handler below
 */

// ── Webhook signature verification ───────────────────────────────────────────
// Constant-time comparison to prevent timing attacks
function constantTimeCompare(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

async function verifySignature(req: Request, appSecret: string): Promise<boolean> {
  const signature = req.headers.get('X-Hub-Signature-256');
  if (!signature || !signature.startsWith('sha256=')) return false;

  const expected = signature.substring(7);
  const body = await req.clone().text();

  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(appSecret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );

  const sig = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(body));
  const computed = Array.from(new Uint8Array(sig))
    .map(b => b.toString(16).padStart(2, '0'))
    .join('');

  // Use constant-time comparison to prevent timing attacks
  return constantTimeCompare(computed, expected);
}

Deno.serve(async (req: Request) => {
  // ── GET: Webhook verification handshake ──────────────────────────────────
  if (req.method === 'GET') {
    const url = new URL(req.url);
    const mode = url.searchParams.get('hub.mode');
    const challenge = url.searchParams.get('hub.challenge');
    const verifyToken = url.searchParams.get('hub.verify_token');

    const expectedVerifyToken = Deno.env.get('WHATSAPP_VERIFY_TOKEN');

    if (mode === 'subscribe' && verifyToken === expectedVerifyToken && challenge) {
      return new Response(challenge, { status: 200 });
    }

    return new Response('Forbidden', { status: 403 });
  }

  // ── POST: Incoming webhook event ─────────────────────────────────────────
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  try {
    // P0-SEC: Rate limit by client IP to prevent webhook flooding
    // Meta sends from known IP ranges, so 100 req/min is generous
    const clientIp = req.headers.get('x-forwarded-for')?.split(',')[0]?.trim() || 'unknown';
    const rateLimit = await checkRateLimit('whatsapp-webhook', clientIp, 100);
    if (!rateLimit.allowed) {
      return new Response('Too Many Requests', { status: 429 });
    }

    // P0-SEC: Verify Meta webhook signature — fail hard if secret not configured
    const appSecret = Deno.env.get('WHATSAPP_APP_SECRET');
    if (!appSecret) {
      console.error('WHATSAPP_APP_SECRET not set — rejecting webhook for security');
      return new Response('Server misconfigured', { status: 503 });
    }
    const isValid = await verifySignature(req, appSecret);
    if (!isValid) {
      console.error('WhatsApp webhook signature verification failed');
      return new Response('Unauthorized', { status: 401 });
    }

    const payload = await req.json();

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey, { db: { schema: 'public' } });

    // P1-SEC: Timestamp-based replay protection (60-second window)
    // Meta webhooks include entry[].changes[].value.metadata.timestamp
    const webhookTimestamp = payload?.entry?.[0]?.changes?.[0]?.value?.metadata?.timestamp;
    if (webhookTimestamp) {
      const ts = typeof webhookTimestamp === 'number' ? webhookTimestamp : parseInt(webhookTimestamp, 10);
      if (!isNaN(ts)) {
        const now = Math.floor(Date.now() / 1000);
        if (Math.abs(now - ts) > 60) {
          console.warn('[whatsapp-webhook] Rejected: timestamp outside 60s window', { ts, now, diff: now - ts });
          return new Response(JSON.stringify({ error: 'stale webhook' }), {
            status: 401,
            headers: { 'Content-Type': 'application/json' },
          });
        }
      }
    }

    // ── Replay protection: check for duplicate webhook IDs ────────────────
    // Meta webhooks include entry[].id and entry[].changes[].field which
    // together form a unique event identifier. We store hashes to detect
    // replayed webhooks within a 24h window.
    const webhookEventId = payload?.entry?.[0]?.id
      ? `${payload.entry[0].id}_${payload.entry?.[0]?.changes?.[0]?.field || 'unknown'}_${payload.entry?.[0]?.changes?.[0]?.value?.metadata?.message_id || Date.now()}`
      : `unknown_${Date.now()}`;

    try {
      const { data: existing } = await supabase
        .from('whatsapp_webhook_log')
        .select('id')
        .eq('webhook_event_id', webhookEventId)
        .limit(1);
      if (existing && existing.length > 0) {
        console.log('Duplicate WhatsApp webhook detected, skipping:', webhookEventId);
        return new Response(JSON.stringify({ ok: true }), {
          status: 200,
          headers: { 'Content-Type': 'application/json' },
        });
      }
    } catch {
      // Table may not exist yet in stub mode — continue processing
    }

    // ── STUB: Log the webhook event ────────────────────────────────────────
    // When ready to go live, parse payload.entry[].changes[] for:
    //   - message statuses (sent/delivered/read/failed)
    //   - inbound messages (text, button replies, opt-in keywords)
    //   - template delivery status
    // Log summary only — full payload may contain PII (phone numbers, message text)
    console.log('WhatsApp webhook received (STUB):', JSON.stringify({
      entry_count: payload?.entry?.length || 0,
      changes_count: payload?.entry?.[0]?.changes?.length || 0,
    }));

    // Store raw webhook payload for debugging/audit
    // Table `whatsapp_webhook_log` must be created via migration before going live
    try {
      await supabase.from('whatsapp_webhook_log').insert({
        webhook_event_id: webhookEventId,
        raw_payload: payload,
        received_at: new Date().toISOString(),
        processed: false,
      });
    } catch (e) {
      // Table may not exist yet in stub mode — just log
      console.log('whatsapp_webhook_log table not available, skipping insert');
    }

    // Always return 200 OK to Meta — failing to acknowledge causes retries
    return new Response(JSON.stringify({ ok: true }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' },
    });

  } catch (err) {
    console.error('WhatsApp webhook error:', err);
    // Still return 200 to prevent Meta from retrying
    return new Response(JSON.stringify({ ok: true }), { status: 200 });
  }
});
