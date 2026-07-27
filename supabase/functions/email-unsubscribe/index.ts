import { serve } from 'https://deno.land/std@0.224.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!,
  { db: { schema: 'public' } }
);

/**
 * HMAC-SHA256 verification for unsubscribe tokens.
 * Unsubscribe links now carry a signed token (sig) that is HMAC-SHA256(queueId, UNSUBSCRIBE_HMAC_SECRET).
 * This prevents queueId enumeration attacks.
 */
async function verifyUnsubscribeSig(queueId: string, sig: string | null): Promise<boolean> {
  if (!sig) return false;
  const secret = Deno.env.get('UNSUBSCRIBE_HMAC_SECRET');
  if (!secret) {
    console.error('UNSUBSCRIBE_HMAC_SECRET not configured');
    return false;
  }
  const key = await crypto.subtle.importKey(
    'raw',
    new TextEncoder().encode(secret),
    { name: 'HMAC', hash: 'SHA-256' },
    false,
    ['sign']
  );
  const expected = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(queueId));
  const expectedHex = Array.from(new Uint8Array(expected))
    .map((b) => b.toString(16).padStart(2, '0'))
    .join('');
  return expectedHex === sig;
}

function constantTimeCompare(a: string, b: string): boolean {
  if (a.length !== b.length) return false;
  let diff = 0;
  for (let i = 0; i < a.length; i++) {
    diff |= a.charCodeAt(i) ^ b.charCodeAt(i);
  }
  return diff === 0;
}

serve(async (req) => {
  const url = new URL(req.url);
  const queueId = url.searchParams.get('qid');
  const sig = url.searchParams.get('sig');

  // P2-SEC: Rate limit unsubscribe endpoint to prevent enumeration
  const clientIp = req.headers.get('x-forwarded-for')?.split(',')[0] || 'unknown';
  const limit = await checkRateLimit('email-unsubscribe', clientIp, 10);
  if (!limit.allowed) {
    return new Response(
      renderUnsubscribePage('Too many requests. Please try again later.', false),
      { status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
    );
  }

  if (!queueId) {
    return new Response(
      renderUnsubscribePage('Missing queue ID', false),
      { status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
    );
  }

  // P0-SEC: Verify HMAC signature to prevent queueId enumeration
  const secret = Deno.env.get('UNSUBSCRIBE_HMAC_SECRET');
  if (secret) {
    const key = await crypto.subtle.importKey(
      'raw',
      new TextEncoder().encode(secret),
      { name: 'HMAC', hash: 'SHA-256' },
      false,
      ['sign']
    );
    const expected = await crypto.subtle.sign('HMAC', key, new TextEncoder().encode(queueId));
    const expectedHex = Array.from(new Uint8Array(expected))
      .map((b) => b.toString(16).padStart(2, '0'))
      .join('');
    if (!sig || !constantTimeCompare(expectedHex, sig)) {
      return new Response(
        renderUnsubscribePage('Invalid or expired unsubscribe link.', false),
        { status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
      );
    }
  } else {
    // Fallback: If HMAC secret not configured, require a valid JWT or signed token
    // This is a defense-in-depth measure — the HMAC secret should be set in production
    console.warn('UNSUBSCRIBE_HMAC_SECRET not set — unsubscribe links are vulnerable to enumeration');
    return new Response(
      renderUnsubscribePage('Unsubscribe service is not properly configured. Please contact support.', false),
      { status: 503, headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
    );
  }

  const { data: item } = await supabase
    .from('email_queue')
    .select('to_email, recipient_user_id')
    .eq('id', queueId)
    .maybeSingle();

  if (!item) {
    return new Response(
      renderUnsubscribePage('Not found', false),
      { status: 404, headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
    );
  }

  // Add to suppression (unsubscribe)
  await supabase.from('email_suppression').upsert({
    email: item.to_email,
    user_id: item.recipient_user_id,
    reason: 'unsubscribe',
    suppressed_by: 'user_request',
  }, { onConflict: 'email' });

  // Disable marketing in preferences
  if (item.recipient_user_id) {
    await supabase.from('email_preferences')
      .update({ 
        marketing_enabled: false, 
        newsletter_enabled: false,
        updated_at: new Date().toISOString()
      })
      .eq('user_id', item.recipient_user_id);
  }

  // Log consent change (GDPR)
  await supabase.from('email_consent_audit').insert({
    user_id: item.recipient_user_id,
    email: item.to_email,
    consent_type: 'marketing',
    old_value: true,
    new_value: false,
    source: 'unsubscribe_link',
  });

  return new Response(
    renderUnsubscribePage('You\'ve been unsubscribed from marketing emails.', true),
    { headers: { ...corsHeaders(req), 'Content-Type': 'text/html' } }
  );
});

function renderUnsubscribePage(message: string, success: boolean): string {
  return `<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>${success ? 'Unsubscribed' : 'Error'} - ForgeCircle</title>
  <style>
    * { box-sizing: border-box; margin: 0; padding: 0; }
    body {
      font-family: -apple-system, BlinkMacSystemFont, 'Segoe UI', Roboto, sans-serif;
      background: linear-gradient(135deg, #667eea 0%, #764ba2 100%);
      min-height: 100vh;
      display: flex;
      align-items: center;
      justify-content: center;
      padding: 20px;
    }
    .container {
      background: white;
      border-radius: 12px;
      box-shadow: 0 20px 60px rgba(0,0,0,0.3);
      padding: 40px;
      max-width: 480px;
      text-align: center;
    }
    .icon {
      font-size: 64px;
      margin-bottom: 20px;
    }
    h1 {
      font-size: 24px;
      color: #1a202c;
      margin-bottom: 16px;
    }
    p {
      color: #4a5568;
      line-height: 1.6;
      margin-bottom: 24px;
    }
    .btn {
      display: inline-block;
      background: #667eea;
      color: white;
      padding: 12px 24px;
      border-radius: 6px;
      text-decoration: none;
      font-weight: 500;
      transition: background 0.2s;
    }
    .btn:hover {
      background: #5568d3;
    }
    .footer {
      margin-top: 24px;
      padding-top: 24px;
      border-top: 1px solid #e2e8f0;
      font-size: 14px;
      color: #718096;
    }
  </style>
</head>
<body>
  <div class="container">
    <div class="icon">${success ? 'OK' : '!!'}</div>
    <h1>${success ? 'Unsubscribed' : 'Something went wrong'}</h1>
    <p>${message}</p>
    ${success ? "<p>You will continue to receive transactional emails (password resets, security alerts) but will no longer receive marketing emails.</p>" : ""}
    <a href="/settings/notifications" class="btn">Manage All Preferences</a>
    <div class="footer">
      <strong>ForgeCircle</strong> Alumni Network
    </div>
  </div>
</body>
</html>`
}
