import { serve } from 'https://deno.land/std@0.168.0/http/server.ts';
import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const supabase = createClient(
  Deno.env.get('SUPABASE_URL')!,
  Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!
);

serve(async (req) => {
  const url = new URL(req.url);
  const queueId = url.searchParams.get('qid');
  
  if (!queueId) {
    return new Response(
      renderUnsubscribePage('Missing queue ID', false),
      { status: 400, headers: { 'Content-Type': 'text/html' } }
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
      { status: 404, headers: { 'Content-Type': 'text/html' } }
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
    { headers: { 'Content-Type': 'text/html' } }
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
