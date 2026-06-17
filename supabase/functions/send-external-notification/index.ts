import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

/**
 * Generic External Notification Dispatcher
 * Routes to: email (Resend), telegram, push (FCM), whatsapp, sms
 * Respects feature flags, user preferences, rate limits, dedupe keys
 * Mock mode for dev/test: logs to outbox tables instead of sending
 */

const ALLOWED_ORIGINS = [
  'https://circle.forgeash.in',
  'https://app.forgecircle.com',
  'http://localhost:3000',
  'http://localhost:5173',
];

function getCors(req: Request) {
  const origin = req.headers.get('origin') || '';
  return {
    'Access-Control-Allow-Origin': ALLOWED_ORIGINS.includes(origin) ? origin : ALLOWED_ORIGINS[0],
    'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
    'Access-Control-Allow-Methods': 'POST, OPTIONS',
  };
}

interface DispatchPayload {
  user_id: string;
  category: string;
  severity?: 'P0_critical' | 'P1_high' | 'P2_medium' | 'P3_low' | 'P4_bulk';
  channels: ('email' | 'telegram' | 'push' | 'whatsapp' | 'sms' | 'in_app')[];
  template_key?: string;
  context?: Record<string, any>;
  idempotency_key?: string;
}

Deno.serve(async (req: Request) => {
  const cors = getCors(req);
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

    const supabaseAuth = createClient(supabaseUrl, supabaseAnonKey);
    const { data: { user }, error: authError } = await supabaseAuth.auth.getUser(
      authHeader.replace('Bearer ', '')
    );
    if (authError || !user) {
      return new Response(JSON.stringify({ error: 'Invalid session' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const body: DispatchPayload = await req.json();

    // Security: verify caller role from DB (not JWT metadata) before allowing cross-user dispatch
    const supabaseAdmin = createClient(supabaseUrl, supabaseServiceKey);
    const { data: callerProfile } = await supabaseAdmin
      .from('profiles')
      .select('role')
      .eq('id', user.id)
      .maybeSingle();

    const callerRole = callerProfile?.role || '';
    const isAdmin = callerRole === 'admin' || callerRole === 'super_admin';

    if (user.id !== user_id && !isAdmin) {
      return new Response(JSON.stringify({ error: 'Forbidden: cannot send notifications to other users' }), {
        status: 403, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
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

    const supabase = createClient(supabaseUrl, supabaseServiceKey);
    const results: any[] = [];

    // 1. In-app is always source of truth
    if (channels.includes('in_app')) {
      const { error: notifError } = await supabase.from('notifications').insert({
        recipient_id: user_id,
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

    // Fetch user profile
    const { data: profile } = await supabase
      .from('profiles')
      .select('email, telegram_chat_id, role')
      .eq('id', user_id)
      .maybeSingle();

    // 2. Process each external channel
    for (const channel of channels) {
      if (channel === 'in_app') continue;

      const config = configMap.get(channel);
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

        case 'telegram': {
          if (!profile?.telegram_chat_id) {
            results.push({ channel, status: 'failed_no_chat_id' });
            break;
          }
          // Delegate to the existing send-telegram-notification edge function
          // which handles preferences, frequency, rate limiting, and formatting
          const tgEdgeUrl = `${supabaseUrl}/functions/v1/send-telegram-notification`;
          const tgResponse = await fetch(tgEdgeUrl, {
            method: 'POST',
            headers: {
              'Content-Type': 'application/json',
              'Authorization': authHeader,
            },
            body: JSON.stringify({
              user_id,
              category,
              title: context?.title || 'Notification',
              message: context?.message || '',
              idempotency_key,
            }),
          });
          const tgResult = await tgResponse.json().catch(() => ({}));
          if (tgResponse.ok && tgResult?.success) {
            results.push({ channel, status: 'sent' });
            await logDelivery(supabase, user_id, category, 'telegram', 'sent', idempotency_key);
          } else {
            results.push({ channel, status: tgResult?.status || 'failed', error: tgResult?.error });
            await logDelivery(supabase, user_id, category, 'telegram', tgResult?.status || 'failed', idempotency_key, tgResult?.error);
          }
          break;
        }

        case 'push': {
          const { data: tokens } = await supabase
            .from('push_tokens')
            .select('token')
            .eq('user_id', user_id)
            .eq('is_active', true);
          if (!tokens || tokens.length === 0) {
            results.push({ channel, status: 'failed_no_token' });
            break;
          }
          // FCM dispatch would go here; for now queue in delivery log
          results.push({ channel, status: 'pending', note: 'FCM dispatch not yet implemented' });
          await logDelivery(supabase, user_id, category, 'push', 'pending', idempotency_key, 'FCM not yet implemented');
          break;
        }

        case 'whatsapp': {
          results.push({ channel, status: 'skipped', note: 'WhatsApp not yet enabled' });
          await logDelivery(supabase, user_id, category, 'whatsapp', 'skipped', idempotency_key, 'Not yet enabled');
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
    return new Response(JSON.stringify({ error: err.message }), {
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
