import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';
import { isFeatureFlagEnabled } from '../_shared/featureFlags.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { corsHeaders } from '../_shared/cors.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

export default async function handler(req: Request) {
  const cors = corsHeaders(req);

  if (req.method === 'OPTIONS') {
    return new Response('ok', { headers: cors });
  }

  if (req.method !== 'POST') {
    return new Response('Method not allowed', { status: 405, headers: cors });
  }

  const authHeader = req.headers.get('authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(
      JSON.stringify({ error: 'Authentication required' }),
      { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } }
    );
  }

  try {
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    const supabaseKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const webAppUrl = Deno.env.get('WEB_APP_URL') || req.headers.get('origin');

    const supabase = createClient(supabaseUrl, supabaseKey, { db: { schema: 'public' } });
    const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } }
    });

    const eventsEnabled = await isFeatureFlagEnabled(supabase, 'events_enabled');
    if (!eventsEnabled) {
      console.log('Event broadcast skipped: events_enabled is false');
      return new Response(
        JSON.stringify({ error: 'Event broadcasting is currently disabled' }),
        { status: 403, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const { data: { user }, error: authError } = await supabaseUser.auth.getUser(
      authHeader.replace('Bearer ', '')
    );

    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid or expired session' }),
        { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const limit = await checkRateLimit('send-event-broadcast', user.id, 1);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const ctx = await getAppContext(supabaseUser);

    const body = await req.json();
    const { event_id, test_mode = false } = body;

    if (!event_id) {
      return new Response(
        JSON.stringify({ error: 'Missing event_id' }),
        { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const { data: event, error: eventError } = await supabase
      .from('events')
      .select('*, created_by, tenant_id, approval_status, is_published, is_deleted, allow_students')
      .eq('id', event_id)
      .eq('is_deleted', false)
      .single();

    if (eventError || !event) {
      return new Response(
        JSON.stringify({ error: 'Event not found' }),
        { status: 404, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    if (!event.is_published || event.approval_status !== 'approved') {
      return new Response(
        JSON.stringify({ error: 'Cannot broadcast an unpublished or unapproved event' }),
        { status: 403, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const hasEventPermission = hasAnyPermission(ctx, [PERMISSIONS.tenant.eventsCreate, PERMISSIONS.tenant.messaging]);
    const isOrganizer = event.created_by === user.id;
    const sameTenant =
      ctx?.active_tenant_id === event.tenant_id ||
      ctx?.tenant_roles?.some((m: any) => m.is_active && m.tenant_id === event.tenant_id);

    if (!hasEventPermission && (!isOrganizer || !sameTenant)) {
      return new Response(
        JSON.stringify({ error: 'Forbidden: only admins or event organizers in the same tenant can broadcast' }),
        { status: 403, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    if (!webAppUrl) {
      return new Response(
        JSON.stringify({ error: 'WEB_APP_URL is not configured and no origin header was provided' }),
        { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const eventUrl = `${webAppUrl.replace(/\/$/, '')}/events/${event_id}`;

    // Query active tenant members via tenant_memberships + profiles
    let query = supabase
      .from('tenant_memberships')
      .select('tenant_role, profiles!inner(id, email, full_name)')
      .eq('tenant_id', event.tenant_id)
      .eq('is_active', true)
      .not('profiles.email', 'is', null);

    if (test_mode) {
      query = query.limit(5);
    }

    const { data: members, error: membersError } = await query;

    if (membersError) {
      console.error('Failed to fetch tenant members:', membersError);
      return new Response(
        JSON.stringify({ error: 'Failed to fetch recipients' }),
        { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const queuePayloads = [];
    for (const m of members || []) {
      const profile = m.profiles as any;
      if (!profile?.email) continue;

      // Respect student audience restriction
      if (m.tenant_role === 'student' && !event.allow_students) continue;

      queuePayloads.push({
        template_key: 'event_broadcast',
        to_email: profile.email,
        recipient_user_id: profile.id,
        tenant_id: event.tenant_id,
        category: 'events',
        template_data: {
          recipient_name: profile.full_name || 'Alumni',
          event_title: event.title,
          event_date: new Date(event.start_date).toLocaleDateString(),
          event_location: event.venue || 'Online',
          event_type: event.event_type,
          event_description: event.description || '',
          event_url: eventUrl
        },
        idempotency_key: `event_broadcast_${event_id}_${profile.id}`
      });
    }

    if (queuePayloads.length > 0) {
      const { error: insertError } = await supabase.from('email_queue').insert(queuePayloads);
      if (insertError) {
        console.error('Failed to queue broadcast emails:', insertError);
        return new Response(
          JSON.stringify({ error: 'Failed to queue broadcast emails' }),
          { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
        );
      }
    }

    return new Response(
      JSON.stringify({
        success: true,
        event_id,
        recipients_count: queuePayloads.length,
        test_mode,
        recipients: test_mode ? queuePayloads.map((p) => ({ user_id: p.recipient_user_id, email: p.to_email })) : undefined
      }),
      { status: 200, headers: { ...cors, 'Content-Type': 'application/json' } }
    );

  } catch (error) {
    console.error('Event broadcast error:', error);
    return new Response(
      JSON.stringify({ error: 'Failed to broadcast event' }),
      { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
    );
  }
}
