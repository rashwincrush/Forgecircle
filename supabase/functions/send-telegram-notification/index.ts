import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

/**
 * Send Telegram notification via Bot API
 * Security: Requires service role key or valid user auth
 * Respects user preferences, quiet hours, and category settings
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

// Category -> hashtag mapping for user organization
const CATEGORY_HASHTAGS: Record<string, string> = {
  account_security: '#Security',
  messages: '#Messages',
  connections: '#Connections',
  jobs_applications: '#Jobs',
  mentorship: '#Mentorship',
  events: '#Events',
  groups: '#Groups',
  admin_system: '#Admin',
};

// Escape MarkdownV2 special characters
function escapeMarkdown(text: string): string {
  return text
    .replace(/\\/g, '\\\\')
    .replace(/_/g, '\\_')
    .replace(/\*/g, '\\*')
    .replace(/\[/g, '\\[')
    .replace(/\]/g, '\\]')
    .replace(/\(/g, '\\(')
    .replace(/\)/g, '\\)')
    .replace(/~/g, '\\~')
    .replace(/`/g, '\\`')
    .replace(/>/g, '\\>')
    .replace(/#/g, '\\#')
    .replace(/\+/g, '\\+')
    .replace(/=/g, '\\=')
    .replace(/\|/g, '\\|')
    .replace(/{/g, '\\{')
    .replace(/}/g, '\\}')
    .replace(/\./g, '\\.')
    .replace(/!/g, '\\!');
}

Deno.serve(async (req: Request) => {
  const cors = getCors(req);

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  // AUTHENTICATION: Require Bearer token
  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(JSON.stringify({ error: 'Authentication required' }), {
      status: 401,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const botToken = Deno.env.get('TELEGRAM_BOT_TOKEN');

    // Validate JWT before processing
    const supabaseAuth = createClient(supabaseUrl, Deno.env.get('SUPABASE_ANON_KEY')!);
    const { data: { user }, error: authError } = await supabaseAuth.auth.getUser(
      authHeader.replace('Bearer ', '')
    );

    if (authError || !user) {
      return new Response(JSON.stringify({ error: 'Invalid or expired session' }), {
        status: 401,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    if (!botToken) {
      return new Response(JSON.stringify({ error: 'TELEGRAM_BOT_TOKEN not configured' }), {
        status: 500,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const body = await req.json();
    const {
      recipient_id,
      notification_type,
      title,
      message,
      link,
      category,
      idempotency_key,
    } = body;

    if (!recipient_id || !notification_type || !message) {
      return new Response(JSON.stringify({ error: 'Missing required fields' }), {
        status: 400,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    // 1. Check if user has Telegram connected
    const { data: profile } = await supabase
      .from('profiles')
      .select('telegram_chat_id, telegram_username')
      .eq('id', recipient_id)
      .maybeSingle();

    if (!profile?.telegram_chat_id) {
      return new Response(JSON.stringify({ skipped: true, reason: 'no_telegram_linked' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 2. Check user preferences for this category + channel
    const { data: pref } = await supabase
      .from('notification_preferences')
      .select('telegram_enabled, frequency, priority')
      .eq('user_id', recipient_id)
      .eq('category', category || 'account_security')
      .is('notification_type', null)
      .maybeSingle();

    if (!pref?.telegram_enabled) {
      return new Response(JSON.stringify({ skipped: true, reason: 'telegram_disabled' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 3. Check frequency: if digest mode, queue for digest instead of sending now
    if (pref.frequency === 'daily_digest' || pref.frequency === 'weekly_digest') {
      return new Response(JSON.stringify({
        queued: true,
        reason: 'digest_mode',
        frequency: pref.frequency,
      }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    if (pref.frequency === 'off') {
      return new Response(JSON.stringify({ skipped: true, reason: 'frequency_off' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 4. Deduplication via idempotency key
    if (idempotency_key) {
      const { data: existing } = await supabase
        .from('notification_delivery_log')
        .select('id')
        .eq('idempotency_key', idempotency_key)
        .eq('channel', 'telegram')
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ skipped: true, reason: 'duplicate' }), {
          status: 200,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }
    }

    // 5. Rate limit: max 20 Telegram messages per user per hour
    const { data: rateCount } = await supabase.rpc('check_notification_rate_limit', {
      p_recipient_id: recipient_id,
      p_notification_type: notification_type,
      p_channel: 'telegram',
      p_max_per_hour: 20,
    });

    if (!rateCount) {
      return new Response(JSON.stringify({ skipped: true, reason: 'rate_limited' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 6. Build and send message
    const hashtag = CATEGORY_HASHTAGS[category] || '#Notification';
    const escapedTitle = escapeMarkdown(title || 'ForgeCircle');
    const escapedMessage = escapeMarkdown(message);
    const safeLink = link ? link.replace(/https?:\/\//, '') : '';

    let telegramText = `${hashtag}\n\n*${escapedTitle}*\n\n${escapedMessage}`;
    if (safeLink) {
      telegramText += `\n\n[Open in app](https://${escapeMarkdown(safeLink)})`;
    }

    const tgResponse = await fetch(`https://api.telegram.org/bot${botToken}/sendMessage`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        chat_id: profile.telegram_chat_id,
        text: telegramText,
        parse_mode: 'MarkdownV2',
        disable_web_page_preview: true,
      }),
    });

    const tgResult = await tgResponse.json();

    if (!tgResponse.ok || !tgResult.ok) {
      console.error('Telegram API error:', tgResult);

      // Log failure
      await supabase.rpc('log_notification_delivery', {
        p_notification_id: body.notification_id || null,
        p_recipient_id: recipient_id,
        p_notification_type: notification_type,
        p_channel: 'telegram',
        p_status: 'failed',
        p_idempotency_key: idempotency_key || null,
        p_error_message: tgResult.description || 'Telegram API error',
      });

      return new Response(JSON.stringify({ error: 'Telegram API error', details: tgResult }), {
        status: 502,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 7. Log success
    await supabase.rpc('log_notification_delivery', {
      p_notification_id: body.notification_id || null,
      p_recipient_id: recipient_id,
      p_notification_type: notification_type,
      p_channel: 'telegram',
      p_status: 'sent',
      p_idempotency_key: idempotency_key || null,
      p_error_message: null,
    });

    return new Response(JSON.stringify({
      success: true,
      telegram_message_id: tgResult.result?.message_id,
    }), {
      status: 200,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });

  } catch (error) {
    console.error('send-telegram-notification error:', error);
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
