import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';

/**
 * Send WhatsApp Business API Notification (STUB)
 *
 * Sends a WhatsApp message to a user via Meta's WhatsApp Business API.
 * Respects user preferences, quiet hours, rate limits, and deduplication.
 *
 * STUB MODE: Logs all send attempts to `whatsapp_mock_outbox` table.
 * Does not call Meta API yet — just simulates success/failure.
 *
 * Required env vars (when going live):
 *   - WHATSAPP_PHONE_NUMBER_ID  — Meta Phone Number ID
 *   - WHATSAPP_ACCESS_TOKEN     — Meta System User access token
 *   - WHATSAPP_BUSINESS_ID      — Meta Business Account ID
 *   - SUPABASE_URL
 *   - SUPABASE_SERVICE_ROLE_KEY
 *   - SUPABASE_ANON_KEY
 *
 * When ready to go live:
 *   1. Set the WHATSAPP_* env vars as edge function secrets
 *   2. Replace the STUB SEND section below with a real fetch() to:
 *      POST https://graph.facebook.com/v21.0/{phone_number_id}/messages
 *   3. Register message templates in Meta Business Manager
 *   4. Set is_mock = false in notification_provider_configs for 'whatsapp'
 */

// Category → template name mapping (register these in Meta Business Manager)
const CATEGORY_TEMPLATES: Record<string, string> = {
  account_security: 'security_alert',
  messages: 'new_message',
  connections: 'new_connection',
  jobs_applications: 'job_update',
  mentorship: 'mentorship_update',
  events: 'event_reminder',
  groups: 'group_notification',
  admin_system: 'admin_notice',
};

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

    // Validate JWT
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

    const supabase = createClient(supabaseUrl, supabaseServiceKey);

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

    // ── CIRCLE-288: Sender/recipient relationship validation ────────────────
    // Valid relationships:
    //   1. Self (sender === recipient)
    //   2. Admin / super_admin messaging any user in their tenant
    //   3. Placement officer messaging students in their tenant
    //   4. Mentor messaging their active mentee
    //   5. Employer messaging accepted applicants (offered/hired) for their jobs
    //   6. Fallback: accepted connection (existing behavior)
    const { data: senderProfile } = await supabase
      .from('profiles')
      .select('role, tenant_id')
      .eq('id', user.id)
      .single();

    const senderRole = senderProfile?.role;
    const senderTenantId = senderProfile?.tenant_id;

    if (user.id !== recipient_id) {
      // Fetch recipient profile for role + tenant comparison
      const { data: recipientProfile } = await supabase
        .from('profiles')
        .select('role, tenant_id')
        .eq('id', recipient_id)
        .maybeSingle();

      const recipientRole = recipientProfile?.role;
      const recipientTenantId = recipientProfile?.tenant_id;

      let authorized = false;

      // 1. Admin / super_admin: can message any user in their tenant
      if (
        !authorized &&
        ['admin', 'super_admin'].includes(senderRole) &&
        senderTenantId === recipientTenantId
      ) {
        authorized = true;
      }

      // 2. Placement officer: can message students in their tenant
      if (
        !authorized &&
        senderRole === 'placement_officer' &&
        recipientRole === 'student' &&
        senderTenantId === recipientTenantId
      ) {
        authorized = true;
      }

      // 3. Mentor: can message their active mentee
      if (!authorized) {
        const { data: mentorship } = await supabase
          .from('mentorship_relationships')
          .select('id')
          .eq('mentor_id', user.id)
          .eq('mentee_id', recipient_id)
          .eq('status', 'active')
          .maybeSingle();
        if (mentorship) authorized = true;
      }

      // 4. Employer: can message accepted applicants (offered/hired) for jobs they posted
      if (!authorized && senderRole === 'employer') {
        const { data: acceptedApps } = await supabase
          .from('job_applications')
          .select('job_id')
          .eq('applicant_id', recipient_id)
          .in('status', ['offered', 'hired']);

        if (acceptedApps && acceptedApps.length > 0) {
          const jobIds = acceptedApps.map((a: { job_id: string | null }) => a.job_id).filter(Boolean);
          if (jobIds.length > 0) {
            const { data: ownedJob } = await supabase
              .from('jobs')
              .select('id')
              .in('id', jobIds)
              .or(`posted_by.eq.${user.id},user_id.eq.${user.id},created_by.eq.${user.id}`)
              .maybeSingle();
            if (ownedJob) authorized = true;
          }
        }
      }

      // 5. Fallback: accepted connection (preserves existing behavior)
      if (!authorized) {
        const { data: conn } = await supabase
          .from('connections')
          .select('id')
          .or(
            `and(requester_id.eq.${user.id},recipient_id.eq.${recipient_id}),and(requester_id.eq.${recipient_id},recipient_id.eq.${user.id})`
          )
          .eq('status', 'accepted')
          .maybeSingle();
        if (conn) authorized = true;
      }

      if (!authorized) {
        return new Response(
          JSON.stringify({ error: 'Forbidden: no valid sender/recipient relationship' }),
          {
            status: 403,
            headers: { ...cors, 'Content-Type': 'application/json' },
          }
        );
      }
    }

    // 1. Check if user has WhatsApp phone number connected
    const { data: profile } = await supabase
      .from('profiles')
      .select('whatsapp_phone, whatsapp_connected_at')
      .eq('id', recipient_id)
      .maybeSingle();

    if (!profile?.whatsapp_phone) {
      return new Response(JSON.stringify({ skipped: true, reason: 'no_whatsapp_linked' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 2. Check user preferences for this category + channel
    const { data: pref } = await supabase
      .from('notification_preferences')
      .select('whatsapp_enabled, frequency, priority')
      .eq('user_id', recipient_id)
      .eq('category', category || 'account_security')
      .is('notification_type', null)
      .maybeSingle();

    if (!pref?.whatsapp_enabled) {
      return new Response(JSON.stringify({ skipped: true, reason: 'whatsapp_disabled' }), {
        status: 200,
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 3. Check frequency: if digest mode, queue for digest instead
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
        .eq('channel', 'whatsapp')
        .maybeSingle();

      if (existing) {
        return new Response(JSON.stringify({ skipped: true, reason: 'duplicate' }), {
          status: 200,
          headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }
    }

    // ── CIRCLE-289: Rate limiting and abuse controls ────────────────────────
    // Layer 1: Fast in-memory burst protection via shared rate limiter (per-instance).
    // Limits to 10 sends per user per minute to prevent rapid-fire abuse.
    const burstLimit = await checkRateLimit('whatsapp-notification', user.id, 10);
    if (!burstLimit.allowed) {
      return new Response(
        JSON.stringify({
          error: 'Too Many Requests',
          reason: 'rate_limited_burst',
          retry_after: Math.ceil((burstLimit.resetAt - Date.now()) / 1000),
        }),
        {
          status: 429,
          headers: {
            ...cors,
            'Content-Type': 'application/json',
            'Retry-After': String(Math.ceil((burstLimit.resetAt - Date.now()) / 1000)),
          },
        }
      );
    }

    // Layer 2: DB-backed per-hour rate limit (survives across instances/restarts).
    // Limits to 10 WhatsApp messages per user per hour.
    const { data: rateCount } = await supabase.rpc('check_notification_rate_limit', {
      p_recipient_id: recipient_id,
      p_notification_type: notification_type,
      p_channel: 'whatsapp',
      p_max_per_hour: 10,
    });

    if (!rateCount) {
      return new Response(
        JSON.stringify({
          error: 'Too Many Requests',
          reason: 'rate_limited_hourly',
          retry_after: 3600,
        }),
        {
          status: 429,
          headers: {
            ...cors,
            'Content-Type': 'application/json',
            'Retry-After': '3600',
          },
        }
      );
    }

    // ── STUB SEND ───────────────────────────────────────────────────────────
    // When going live, replace this block with a real API call:
    //
    //   const phoneNumberId = Deno.env.get('WHATSAPP_PHONE_NUMBER_ID')!;
    //   const accessToken = Deno.env.get('WHATSAPP_ACCESS_TOKEN')!;
    //   const templateName = CATEGORY_TEMPLATES[category] || 'generic_notification';
    //
    //   const waResponse = await fetch(
    //     `https://graph.facebook.com/v21.0/${phoneNumberId}/messages`,
    //     {
    //       method: 'POST',
    //       headers: {
    //         'Authorization': `Bearer ${accessToken}`,
    //         'Content-Type': 'application/json',
    //       },
    //       body: JSON.stringify({
    //         messaging_product: 'whatsapp',
    //         to: profile.whatsapp_phone,
    //         type: 'template',
    //         template: {
    //           name: templateName,
    //           language: { code: 'en' },
    //           components: [{
    //             type: 'body',
    //             parameters: [
    //               { type: 'text', text: title || 'ForgeCircle' },
    //               { type: 'text', text: message },
    //             ],
    //           }],
    //         },
    //       }),
    //     }
    //   );
    //   const waResult = await waResponse.json();
    //
    // For now, just log to mock outbox:

    const templateName = CATEGORY_TEMPLATES[category] || 'generic_notification';

    try {
      await supabase.from('whatsapp_mock_outbox').insert({
        user_id: recipient_id,
        phone: profile.whatsapp_phone,
        template_key: templateName,
        context: { title, message, link, category },
        status: 'mock_sent',
      });
    } catch (e) {
      console.log('whatsapp_mock_outbox table not available, skipping insert');
    }

    // Log successful delivery
    await supabase.rpc('log_notification_delivery', {
      p_notification_id: body.notification_id || null,
      p_recipient_id: recipient_id,
      p_notification_type: notification_type,
      p_channel: 'whatsapp',
      p_status: 'mock_sent',
      p_idempotency_key: idempotency_key || null,
      p_error_message: null,
    });

    return new Response(JSON.stringify({
      success: true,
      status: 'mock_sent',
      channel: 'whatsapp',
      template: templateName,
      recipient: profile.whatsapp_phone,
    }), {
      status: 200,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });

  } catch (err) {
    console.error('WhatsApp notification error:', err);
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500,
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
