import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { getAppContext, hasPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

/**
 * Generic External Notification Dispatcher
 * Routes to: email (Resend), whatsapp, push (FCM), sms
 * Respects feature flags, user preferences, rate limits, dedupe keys
 * Mock mode for dev/test: logs to outbox tables instead of sending
 */

interface DispatchPayload {
  user_id: string;
  category: string;
  severity?: 'P0_critical' | 'P1_high' | 'P2_medium' | 'P3_low' | 'P4_bulk';
  channels: ('email' | 'whatsapp' | 'push' | 'sms' | 'in_app')[];
  template_key?: string;
  context?: Record<string, any>;
  idempotency_key?: string;
}

Deno.serve(async (req: Request) => {
  const cors = corsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(JSON.stringify({ error: 'Authentication required' }), {
      status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

    const userSupabase = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user }, error: authError } = await userSupabase.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ error: 'Invalid session' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Edge-level rate limit: 20 dispatches per user per minute
    const rateLimited = await checkRateLimit('send-external-notification', user.id, 20);
    if (!rateLimited.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded' }), {
        status: 429, headers: { ...cors, 'Content-Type': 'application/json', 'Retry-After': '60' },
      });
    }

    const body: DispatchPayload = await req.json();
    const {
      user_id,
      category,
      severity = 'P2_medium',
      channels = ['in_app'],
      template_key,
      context = {},
      idempotency_key,
    } = body;

    if (!user_id || !category || !Array.isArray(channels) || channels.length === 0) {
      return new Response(JSON.stringify({ error: 'Missing required fields' }), {
        status: 400, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // P2-SEC: Validate severity enum
    const ALLOWED_SEVERITIES = ['P0_critical', 'P1_high', 'P2_medium', 'P3_low', 'P4_bulk'];
    if (severity && !ALLOWED_SEVERITIES.includes(severity)) {
      return new Response(JSON.stringify({ error: `Invalid severity. Allowed: ${ALLOWED_SEVERITIES.join(', ')}` }), {
        status: 400, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey, { db: { schema: 'public' } });

    // Canonical authorization: self-dispatch is always allowed; cross-user dispatch
    // requires the tenant.messaging.send permission.
    const ctx = await getAppContext(userSupabase);
    if (user.id !== user_id && !hasPermission(ctx, PERMISSIONS.tenant.messaging)) {
      return new Response(JSON.stringify({ error: 'Forbidden: cannot send notifications to other users' }), {
        status: 403, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Fetch recipient profile (includes tenant context for RLS-safe inserts)
    const { data: profile } = await supabase
      .from('profiles')
      .select('email, whatsapp_phone, tenant_id')
      .eq('id', user_id)
      .maybeSingle();

    const results: any[] = [];

    // 1. In-app is always source of truth
    if (channels.includes('in_app')) {
      const { error: notifError } = await supabase.from('notifications').insert({
        recipient_id: user_id,
        tenant_id: profile?.tenant_id || context?.tenant_id,
        type: context?.notification_type || category,
        title: context?.title || 'New notification',
        message: context?.message || 'You have a new notification.',
        link: context?.link || '/dashboard',
        metadata: context,
        created_at: new Date().toISOString(),
      });
      results.push({ channel: 'in_app', status: notifError ? 'failed' : 'sent', error: notifError?.message });
    }

    // Fetch provider configs once
    const { data: providerConfigs } = await supabase
      .from('notification_provider_configs')
      .select('key, enabled, is_mock');
    const configMap = new Map(providerConfigs?.map(c => [c.key, c]) || []);

    // 2. Process each external channel
    for (const channel of channels) {
      if (channel === 'in_app') continue;

      // Config key lookup: try exact match first, then channel prefix match
      // (e.g., 'push' matches 'push_fcm' in provider_configs)
      let config = configMap.get(channel);
      if (!config) {
        // Try channel_key variant (push → push_fcm, sms → sms_twilio, etc.)
        for (const [cfgKey, cfgVal] of configMap.entries()) {
          if (cfgKey.startsWith(channel + '_') || cfgKey === channel) {
            config = cfgVal;
            break;
          }
        }
      }
      if (!config || !config.enabled) {
        results.push({ channel, status: 'skipped_disabled' });
        continue;
      }

      // Check user preference via RPC
      const { data: shouldSend } = await supabase.rpc('should_send_via_channel_v2', {
        p_recipient_id: user_id,
        p_notification_type: context?.notification_type || category,
        p_channel: channel,
        p_severity: severity,
      });
      if (!shouldSend) {
        results.push({ channel, status: 'skipped_preference' });
        continue;
      }

      // Check rate limit
      const { data: rateOk } = await supabase.rpc('check_notification_rate_limit_v2', {
        p_recipient_id: user_id,
        p_notification_type: context?.notification_type || category,
        p_channel: channel,
        p_severity: severity,
      });
      if (!rateOk) {
        results.push({ channel, status: 'rate_limited' });
        continue;
      }

      // Dedupe
      if (idempotency_key) {
        const { data: dup } = await supabase
          .from('notification_delivery_log')
          .select('id')
          .eq('idempotency_key', idempotency_key)
          .eq('channel', channel)
          .maybeSingle();
        if (dup) {
          results.push({ channel, status: 'duplicate' });
          continue;
        }
      }

      // Mock path
      if (config.is_mock) {
        if (channel === 'whatsapp') {
          await supabase.from('whatsapp_mock_outbox').insert({
            user_id,
            phone: context?.phone,
            template_key,
            context,
            status: 'mock_sent',
          });
        } else if (channel === 'push') {
          const { data: tokens } = await supabase
            .from('push_tokens')
            .select('token')
            .eq('user_id', user_id)
            .eq('is_active', true)
            .limit(1);
          await supabase.from('push_mock_outbox').insert({
            user_id,
            token: tokens?.[0]?.token,
            title: context?.title,
            body: context?.message,
            status: 'mock_sent',
          });
        }
        results.push({ channel, status: 'mock_sent' });
        await logDelivery(supabase, user_id, category, channel, 'mock_sent', idempotency_key);
        continue;
      }

      // Real dispatch
      switch (channel) {
        case 'email': {
          if (!profile?.email) {
            results.push({ channel, status: 'failed_no_email' });
            break;
          }
          const { error: queueError } = await supabase.from('email_queue').insert({
            to_email: profile.email,
            template_key: template_key || 'generic_notification',
            template_data: context,
            category,
            status: 'pending',
            recipient_user_id: user_id,
          });
          results.push({ channel, status: queueError ? 'failed' : 'queued', error: queueError?.message });
          await logDelivery(supabase, user_id, category, 'email', queueError ? 'failed' : 'queued', idempotency_key, queueError?.message);
          break;
        }

        case 'whatsapp': {
          if (!profile?.whatsapp_phone) {
            results.push({ channel, status: 'failed_no_phone' });
            break;
          }
          // Delegate to the send-whatsapp-notification edge function
          // which handles preferences, frequency, rate limiting, and formatting
          const waEdgeUrl = `${supabaseUrl}/functions/v1/send-whatsapp-notification`;
          const waResponse = await fetch(waEdgeUrl, {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'Authorization': authHeader,
            },
            body: JSON.stringify({
              recipient_id: user_id,
              notification_type: context?.notification_type || category,
              category,
              title: context?.title || 'Notification',
              message: context?.message || '',
              link: context?.link,
              idempotency_key,
            }),
          });
          const waResult = await waResponse.json().catch(() => ({}));
          if (waResponse.ok && waResult?.success) {
            results.push({ channel, status: waResult?.status || 'sent' });
            await logDelivery(supabase, user_id, category, 'whatsapp', waResult?.status || 'sent', idempotency_key);
          } else {
            results.push({ channel, status: waResult?.reason || 'failed', error: waResult?.error });
            await logDelivery(supabase, user_id, category, 'whatsapp', waResult?.reason || 'failed', idempotency_key, waResult?.error);
          }
          break;
        }

        case 'push': {
          const { data: tokens } = await supabase
            .from('push_tokens')
            .select('token, platform')
            .eq('user_id', user_id)
            .eq('is_active', true);
          if (!tokens || tokens.length === 0) {
            results.push({ channel, status: 'failed_no_token' });
            break;
          }

          // FCM v1 HTTP API dispatch
          const fcmServiceAccount = Deno.env.get('FCM_SERVICE_ACCOUNT_JSON');
          const fcmProjectId = Deno.env.get('FCM_PROJECT_ID');

          if (!fcmServiceAccount || !fcmProjectId) {
            // No FCM credentials configured — fall back to mock logging
            for (const t of tokens) {
              await supabase.from('push_mock_outbox').insert({
                user_id,
                token: t.token,
                title: context?.title,
                body: context?.message,
                status: 'mock_sent',
              });
            }
            results.push({ channel, status: 'mock_sent', note: 'FCM credentials not configured' });
            await logDelivery(supabase, user_id, category, 'push', 'mock_sent', idempotency_key, 'FCM credentials not configured');
            break;
          }

          // Get OAuth2 access token from FCM service account
          let accessToken: string;
          try {
            accessToken = await getFcmAccessToken(fcmServiceAccount);
          } catch (fcmErr) {
            results.push({ channel, status: 'failed_auth', error: String(fcmErr) });
            await logDelivery(supabase, user_id, category, 'push', 'failed_auth', idempotency_key, String(fcmErr));
            break;
          }

          const fcmUrl = `https://fcm.googleapis.com/v1/projects/${fcmProjectId}/messages:send`;
          let pushSuccess = 0;
          let pushFail = 0;

          for (const t of tokens) {
            const message: any = {
              message: {
                token: t.token,
                notification: {
                  title: context?.title || 'New notification',
                  body: context?.message || '',
                },
                data: {
                  notification_type: context?.notification_type || category,
                  link: context?.link || '/dashboard',
                  category,
                  ...(context?.metadata || {}),
                },
              },
            };

            // Add platform-specific config
            if (t.platform === 'android') {
              message.message.android = {
                priority: severity?.startsWith('P0') || severity?.startsWith('P1') ? 'high' : 'normal',
                notification: { channel_id: severity || 'P2_medium' },
              };
            } else if (t.platform === 'ios') {
              message.message.apns = {
                payload: { aps: { badge: 1, sound: 'default' } },
              };
            }

            try {
              const fcmResp = await fetch(fcmUrl, {
                method: 'POST',
                headers: {
                  'Authorization': `Bearer ${accessToken}`,
                  'Content-Type': 'application/json',
                },
                body: JSON.stringify(message),
              });

              if (fcmResp.ok) {
                pushSuccess++;
                // Deactivate invalid tokens that FCM rejects
              } else {
                pushFail++;
                const fcmError = await fcmResp.text();
                // If token is invalid/unregistered, deactivate it
                if (fcmResp.status === 404 || fcmError.includes('UNREGISTERED') || fcmError.includes('invalid_registration')) {
                  await supabase
                    .from('push_tokens')
                    .update({ is_active: false, updated_at: new Date().toISOString() })
                    .eq('token', t.token);
                }
                console.error(`FCM error for token ${t.token?.substring(0, 10)}...:`, fcmError.substring(0, 200));
              }
            } catch (tokenErr) {
              pushFail++;
              console.error('FCM fetch error:', tokenErr);
            }
          }

          const pushStatus = pushSuccess > 0 ? 'sent' : 'failed';
          results.push({ channel, status: pushStatus, sent: pushSuccess, failed: pushFail });
          await logDelivery(supabase, user_id, category, 'push', pushStatus, idempotency_key,
            pushFail > 0 ? `${pushFail}/${tokens.length} tokens failed` : undefined);
          break;
        }

        case 'sms': {
          results.push({ channel, status: 'skipped', note: 'SMS not yet enabled' });
          await logDelivery(supabase, user_id, category, 'sms', 'skipped', idempotency_key, 'Not yet enabled');
          break;
        }

        default:
          results.push({ channel, status: 'unknown_channel' });
      }
    }

    return new Response(JSON.stringify({ success: true, results }), {
      status: 200, headers: { ...cors, 'Content-Type': 'application/json' },
    });

  } catch (err) {
    console.error('Dispatcher error:', err);
    return new Response(JSON.stringify({ error: 'Failed to send notification. Please try again later.' }), {
      status: 500, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});

async function logDelivery(
  supabase: any,
  recipientId: string,
  notificationType: string,
  channel: string,
  status: string,
  idempotencyKey?: string,
  errorMessage?: string
) {
  try {
    await supabase.from('notification_delivery_log').insert({
      recipient_id: recipientId,
      notification_type: notificationType,
      channel,
      status,
      idempotency_key: idempotencyKey || null,
      error_message: errorMessage || null,
      created_at: new Date().toISOString(),
    });
  } catch (e) {
    console.error('Failed to log delivery:', e);
  }
}

/**
 * Get OAuth2 access token from FCM service account JSON.
 * Uses JWT assertion to Google OAuth2 token endpoint.
 */
async function getFcmAccessToken(serviceAccountJson: string): Promise<string> {
  const sa = JSON.parse(serviceAccountJson);
  const now = Math.floor(Date.now() / 1000);
  const expiry = now + 3600; // 1 hour

  // Build JWT header and payload
  const header = { alg: 'RS256', typ: 'JWT' };
  const payload = {
    iss: sa.client_email,
    scope: 'https://www.googleapis.com/auth/firebase.messaging',
    aud: 'https://oauth2.googleapis.com/token',
    exp: expiry,
    iat: now,
  };

  // Encode JWT
  const encoder = new TextEncoder();
  const headerB64 = btoa(String.fromCharCode(...encoder.encode(JSON.stringify(header))))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const payloadB64 = btoa(String.fromCharCode(...encoder.encode(JSON.stringify(payload))))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');
  const signInput = `${headerB64}.${payloadB64}`;

  // Sign with RSA private key
  const keyData = pemToDer(sa.private_key);
  const key = await crypto.subtle.importKey(
    'pkcs8',
    keyData,
    { name: 'RSASSA-PKCS1-v1_5', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const signature = await crypto.subtle.sign('RSASSA-PKCS1-v1_5', key, encoder.encode(signInput));
  const signatureB64 = btoa(String.fromCharCode(...new Uint8Array(signature)))
    .replace(/\+/g, '-').replace(/\//g, '_').replace(/=+$/, '');

  const jwt = `${signInput}.${signatureB64}`;

  // Exchange JWT for access token
  const tokenResp = await fetch('https://oauth2.googleapis.com/token', {
    method: 'POST',
    headers: { 'Content-Type': 'application/x-www-form-urlencoded' },
    body: `grant_type=urn:ietf:params:oauth:grant-type:jwt-bearer&assertion=${jwt}`,
  });

  if (!tokenResp.ok) {
    const errText = await tokenResp.text();
    throw new Error(`FCM OAuth2 token exchange failed: ${errText}`);
  }

  const tokenData = await tokenResp.json();
  return tokenData.access_token;
}

/** Convert PEM private key to DER bytes for WebCrypto */
function pemToDer(pem: string): ArrayBuffer {
  const pemContents = pem
    .replace(/-----BEGIN PRIVATE KEY-----/, '')
    .replace(/-----END PRIVATE KEY-----/, '')
    .replace(/\s/g, '');
  const binaryStr = atob(pemContents);
  const bytes = new Uint8Array(binaryStr.length);
  for (let i = 0; i < binaryStr.length; i++) {
    bytes[i] = binaryStr.charCodeAt(i);
  }
  return bytes.buffer;
}
