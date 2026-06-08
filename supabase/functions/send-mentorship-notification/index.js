import "jsr:@supabase/functions-js/edge-runtime.d.ts";

const corsHeaders = {
  'Access-Control-Allow-Origin': '*',
  'Access-Control-Allow-Headers': 'authorization, x-client-info, apikey, content-type',
  'Access-Control-Allow-Methods': 'POST, OPTIONS'
};

export default async function handler(req) {
  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: corsHeaders });
  }

  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405, headers: corsHeaders });
  }

  try {
    const body = await req.json();
    const { type, mentorId, menteeId, requestId, status, message, ...data } = body;

    if (!type) {
      return new Response(
        JSON.stringify({ error: 'Missing required field: type' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const resendApiKey = Deno.env.get('RESEND_API_KEY');
    if (!resendApiKey) {
      return new Response(
        JSON.stringify({ error: 'RESEND_API_KEY not configured' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    let templateKey;
    let to;
    let variables = {};

    switch (type) {
      case 'request':
        templateKey = 'mentorship_request';
        to = data.mentorEmail;
        variables = {
          mentor_name: data.mentorName,
          mentee_name: data.menteeName,
          mentee_bio: data.menteeBio || 'No bio provided',
          mentee_goals: data.menteeGoals || 'Not specified',
          request_message: data.requestMessage || 'No message provided'
        };
        break;
      case 'accepted':
      case 'rejected':
        templateKey = 'mentorship_response';
        to = data.menteeEmail;
        variables = {
          mentee_name: data.menteeName,
          mentor_name: data.mentorName,
          response_status: type === 'accepted' ? 'Accepted' : 'Declined',
          is_accepted: type === 'accepted',
          response_message: message || ''
        };
        break;
      default:
        return new Response(
          JSON.stringify({ error: 'Invalid notification type' }),
          { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
        );
    }

    if (!to) {
      return new Response(
        JSON.stringify({ error: 'Recipient email not found' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const resendResponse = await fetch('https://api.resend.com/emails', {
      method: 'POST',
      headers: {
        'Authorization': `Bearer ${resendApiKey}`,
        'Content-Type': 'application/json',
      },
      body: JSON.stringify({
        from: 'Forgecircle <noreply@circle.forgeash.in>',
        to: [to],
        subject: getSubject(templateKey, variables),
        html: generateHtml(templateKey, variables),
      }),
    });

    if (!resendResponse.ok) {
      const error = await resendResponse.text();
      throw new Error(`Resend API error: ${error}`);
    }

    const result = await resendResponse.json();

    return new Response(
      JSON.stringify({ success: true, id: result.id, templateKey, type }),
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  } catch (err) {
    console.error('Function error:', err);
    return new Response(
      JSON.stringify({ error: err.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
}

function getSubject(templateKey, vars) {
  const subjects = {
    'mentorship_request': `New Mentorship Request from ${vars.mentee_name}`,
    'mentorship_response': `Mentorship Request ${vars.response_status} - ${vars.mentor_name}`
  };
  return subjects[templateKey] || 'Mentorship Notification';
}

function generateHtml(templateKey, vars) {
  if (templateKey === 'mentorship_request') {
    return `<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px;">
  <h2>New Mentorship Request</h2>
  <p>Hi ${vars.mentor_name},</p>
  <p><strong>${vars.mentee_name}</strong> has requested mentorship from you.</p>
  <div style="background: #f3f4f6; padding: 20px; border-radius: 6px; margin: 20px 0;">
    <p><strong>About:</strong> ${vars.mentee_bio}</p>
    <p><strong>Goals:</strong> ${vars.mentee_goals}</p>
    <p><strong>Message:</strong> ${vars.request_message}</p>
  </div>
  <a href="https://circle.forgeash.in/mentorship" style="display: inline-block; padding: 12px 24px; background: #2563eb; color: white; text-decoration: none; border-radius: 6px;">View Request</a>
  <p style="font-size: 12px; color: #666; margin-top: 30px;">This is an automated notification. Please do not reply to this email unless instructed.</p>
</body>
</html>`;
  }
  
  return `<!DOCTYPE html>
<html>
<body style="font-family: Arial, sans-serif; line-height: 1.6; color: #333; max-width: 600px; margin: 0 auto; padding: 20px;">
  <h2>Mentorship Request Update</h2>
  <p>Hi ${vars.mentee_name},</p>
  <p><strong>${vars.mentor_name}</strong> has ${vars.response_status.toLowerCase()} your mentorship request.</p>
  ${vars.response_message ? `<p><strong>Message:</strong> ${vars.response_message}</p>` : ''}
  <a href="https://circle.forgeash.in/mentorship" style="display: inline-block; padding: 12px 24px; background: #2563eb; color: white; text-decoration: none; border-radius: 6px;">View Details</a>
  <p style="font-size: 12px; color: #666; margin-top: 30px;">This is an automated notification. Please do not reply to this email unless instructed.</p>
</body>
</html>`;
}
