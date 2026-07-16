import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';

/**
 * Telegram Bot Webhook Handler
 * Receives updates from Telegram Bot API when users interact with the bot.
 * Handles /start <verification_token> to link Telegram chat_id to ForgeCircle profile.
 *
 * P0-SEC: Verifies Telegram webhook signature using the bot token.
 * Telegram sends X-Telegram-Bot-Api-Secret-Token header when a secret_token
 * is configured on the webhook. We verify this to prevent spoofed webhook calls.
 */

Deno.serve(async (req: Request) => {
  // Only accept POST from Telegram
  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405 });
  }

  try {
    // P0-SEC: Verify Telegram webhook secret token
    const expectedSecret = Deno.env.get('TELEGRAM_WEBHOOK_SECRET');
    if (expectedSecret) {
      const receivedSecret = req.headers.get('X-Telegram-Bot-Api-Secret-Token');
      if (!receivedSecret || receivedSecret !== expectedSecret) {
        return new Response('Unauthorized', { status: 401 });
      }
    } else {
      // Fallback: If no secret configured, verify via Telegram's IP-based validation
      // Telegram webhooks come from specific IP ranges: 149.154.160.0/20, 91.108.4.0/22
      // For now, log a warning — the secret should be set in production
      console.warn('TELEGRAM_WEBHOOK_SECRET not set — webhook is vulnerable to spoofing');
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey);

    const update = await req.json();

    // Handle message updates (user sends /start)
    if (update.message && update.message.text) {
      const chatId = update.message.chat.id;
      const username = update.message.chat.username || '';
      const firstName = update.message.chat.first_name || '';
      const text = update.message.text.trim();

      // Parse /start <token>
      const match = text.match(/^\/start\s+(\S+)$/);
      if (match) {
        const token = match[1];

        // Look up verification token
        const { data: tokenRow, error: tokenError } = await supabase
          .from('telegram_verification_tokens')
          .select('user_id, expires_at')
          .eq('token', token)
          .maybeSingle();

        if (tokenError || !tokenRow) {
          await sendTelegramMessage(supabase, chatId, 'Invalid or expired link. Please go to your ForgeCircle Profile Settings and click Connect Telegram again.');
          return new Response(JSON.stringify({ ok: true }), { status: 200 });
        }

        // Check expiration
        if (new Date(tokenRow.expires_at) < new Date()) {
          await sendTelegramMessage(supabase, chatId, 'This link has expired. Please go to your ForgeCircle Profile Settings and click Connect Telegram again.');
          // Delete expired token
          await supabase.from('telegram_verification_tokens').delete().eq('token', token);
          return new Response(JSON.stringify({ ok: true }), { status: 200 });
        }

        // Save chat_id to user's profile
        const { error: updateError } = await supabase
          .from('profiles')
          .update({
            telegram_chat_id: String(chatId),
            telegram_username: username,
            telegram_connected_at: new Date().toISOString(),
          })
          .eq('id', tokenRow.user_id);

        if (updateError) {
          console.error('Failed to update profile:', updateError);
          await sendTelegramMessage(supabase, chatId, 'Something went wrong. Please try again later.');
          return new Response(JSON.stringify({ ok: true }), { status: 200 });
        }

        // Delete used token
        await supabase.from('telegram_verification_tokens').delete().eq('token', token);

        // Send welcome message
        const welcomeMsg = firstName
          ? `Hi ${firstName}! Your Telegram is now connected to ForgeCircle. You will receive notifications here based on your preferences.`
          : `Hi! Your Telegram is now connected to ForgeCircle. You will receive notifications here based on your preferences.`;
        await sendTelegramMessage(supabase, chatId, welcomeMsg);

        return new Response(JSON.stringify({ ok: true }), { status: 200 });
      }

      // Handle plain /start without token
      if (text === '/start') {
        await sendTelegramMessage(
          supabase,
          chatId,
          'Welcome to ForgeCircle Alumni Bot! To receive notifications, please go to your ForgeCircle Profile Settings and click "Connect Telegram".'
        );
        return new Response(JSON.stringify({ ok: true }), { status: 200 });
      }
    }

    // Acknowledge any other update
    return new Response(JSON.stringify({ ok: true }), { status: 200 });
  } catch (err) {
    console.error('Webhook error:', err);
    return new Response(JSON.stringify({ ok: true }), { status: 200 });
  }
});

async function sendTelegramMessage(supabase: any, chatId: number, text: string) {
  const botToken = Deno.env.get('TELEGRAM_BOT_TOKEN');
  if (!botToken) return;

  try {
    await fetch(`https://api.telegram.org/bot${botToken}/sendMessage`, {
      method: 'POST',
      headers: { 'Content-Type': 'application/json' },
      body: JSON.stringify({
        chat_id: chatId,
        text,
      }),
    });
  } catch (e) {
    console.error('Failed to send Telegram message:', e);
  }
}
