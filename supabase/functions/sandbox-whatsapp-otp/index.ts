import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';

/**
 * Sandbox WhatsApp OTP Edge Function
 *
 * Sends a 6-digit OTP code to a phone number via WhatsApp Business API.
 * Stores the code in sandbox_otp_codes table for verification.
 *
 * Two modes:
 * 1. LIVE mode — sends via Meta WhatsApp Business Cloud API
 *    (requires WHATSAPP_PHONE_NUMBER_ID + WHATSAPP_ACCESS_TOKEN env vars)
 * 2. STUB mode — logs the code and returns success (for dev/testing)
 *
 * Endpoints:
 *   POST /sandbox-whatsapp-otp  — send OTP code
 *     Body: { p_lead_id: uuid, p_phone_normalized: text }
 *     Returns: { sent: boolean, stub: boolean }
 *
 *   POST /sandbox-whatsapp-otp?action=verify  — verify OTP code
 *     Body: { p_lead_id: uuid, p_code: text }
 *     Returns: { verified: boolean }
 */

const OTP_EXPIRY_MINUTES = 10;
const OTP_LENGTH = 6;

function generateOtpCode(): string {
  // Cryptographically random 6-digit code
  const arr = new Uint8Array(OTP_LENGTH);
  crypto.getRandomValues(arr);
  return Array.from(arr, (b) => (b % 10).toString()).join('');
}

async function sendViaWhatsApp(phone: string, code: string): Promise<{ sent: boolean; error?: string }> {
  const phoneNumberId = Deno.env.get('WHATSAPP_PHONE_NUMBER_ID');
  const accessToken = Deno.env.get('WHATSAPP_ACCESS_TOKEN');

  if (!phoneNumberId || !accessToken) {
    // STUB mode — no credentials set
    console.log(`[STUB] WhatsApp OTP for ${phone}: ${code}`);
    return { sent: true };
  }

  // LIVE mode — call Meta WhatsApp Business Cloud API
  try {
    const url = `https://graph.facebook.com/v21.0/${phoneNumberId}/messages`;
    const res = await fetch(url, {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${accessToken}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        messaging_product: 'whatsapp',
        to: phone,
        type: 'template',
        template: {
          name: 'sandbox_otp',
          language: { code: 'en' },
          components: [
            {
              type: 'body',
              parameters: [
                { type: 'text', text: code },
              ],
            },
          ],
        },
      }),
    });

    if (!res.ok) {
      const err = await res.text();
      console.error('WhatsApp API error:', err);
      return { sent: false, error: err };
    }

    return { sent: true };
  } catch (err) {
    console.error('WhatsApp send failed:', err);
    return { sent: false, error: String(err) };
  }
}

Deno.serve(async (req: Request) => {
  const cors = corsHeaders(req);

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

    const supabase = createClient(supabaseUrl, supabaseServiceKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
    });

    const body = await req.json();
    const action = new URL(req.url).searchParams.get('action');

    // ── VERIFY endpoint ──
    if (action === 'verify') {
      const { p_lead_id, p_code } = body;

      if (!p_lead_id || !p_code) {
        return new Response(JSON.stringify({ error: 'Missing lead_id or code' }), {
          status: 400,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }

      const { data, error } = await supabase.rpc('verify_sandbox_whatsapp_otp', {
        p_lead_id,
        p_code,
      });

      if (error) {
        return new Response(JSON.stringify({ verified: false, error: error.message }), {
          status: 400,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }

      return new Response(JSON.stringify(data), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // ── SEND endpoint (default) ──
    const { p_lead_id, p_phone_normalized } = body;

    if (!p_lead_id || !p_phone_normalized) {
      return new Response(JSON.stringify({ error: 'Missing lead_id or phone_normalized' }), {
        status: 400,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Rate limit: max 3 OTPs per lead per 10 minutes
    const { data: recentOtps } = await supabase
      .from('sandbox_otp_codes')
      .select('id, created_at')
      .eq('lead_id', p_lead_id)
      .gte('created_at', new Date(Date.now() - 10 * 60 * 1000).toISOString())
      .order('created_at', { ascending: false });

    if (recentOtps && recentOtps.length >= 3) {
      return new Response(JSON.stringify({
        error: 'Too many OTP requests. Please wait 10 minutes before trying again.',
      }), {
        status: 429,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Generate OTP code
    const code = generateOtpCode();
    const expiresAt = new Date(Date.now() + OTP_EXPIRY_MINUTES * 60 * 1000).toISOString();

    // Store in DB
    const { error: insertError } = await supabase
      .from('sandbox_otp_codes')
      .insert({
        lead_id: p_lead_id,
        phone_normalized: p_phone_normalized,
        code,
        channel: 'whatsapp',
        expires_at: expiresAt,
      });

    if (insertError) {
      console.error('Failed to store OTP:', insertError);
      return new Response(JSON.stringify({ error: 'Failed to generate OTP' }), {
        status: 500,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // Send via WhatsApp
    const result = await sendViaWhatsApp(p_phone_normalized, code);

    if (!result.sent) {
      return new Response(JSON.stringify({
        sent: false,
        error: result.error || 'Failed to send WhatsApp message',
      }), {
        status: 500,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    const isStub = !Deno.env.get('WHATSAPP_PHONE_NUMBER_ID');

    return new Response(JSON.stringify({
      sent: true,
      stub: isStub,
      expires_in: OTP_EXPIRY_MINUTES * 60,
    }), {
      status: 200,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (err) {
    console.error('Edge function error:', err);
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
