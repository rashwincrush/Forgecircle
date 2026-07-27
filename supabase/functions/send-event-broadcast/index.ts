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

  // AUTHENTICATION: Require Bearer token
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
    const supabase = createClient(supabaseUrl, supabaseKey, { db: { schema: 'public' } });
    const supabaseUser = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } }
    });

    // Feature flag guard: event broadcasting requires the events module to be enabled
    const eventsEnabled = await isFeatureFlagEnabled(supabase, 'events_enabled');
    if (!eventsEnabled) {
      console.log('Event broadcast skipped: events_enabled is false');
      return new Response(
        JSON.stringify({ error: 'Event broadcasting is currently disabled' }),
        { status: 403, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    // Verify the user's session
    const { data: { user }, error: authError } = await supabaseUser.auth.getUser(
      authHeader.replace('Bearer ', '')
    );

    if (authError || !user) {
      return new Response(
        JSON.stringify({ error: 'Invalid or expired session' }),
        { status: 401, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    // Rate limit: 1 broadcast per admin per minute
    const limit = await checkRateLimit('send-event-broadcast', user.id, 1);
    if (!limit.allowed) {
      return new Response(
        JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }),
        { status: 429, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    // AUTHORIZATION: Must have tenant.events.manage or tenant.messaging.send permission, or be event organizer
    const ctx = await getAppContext(supabaseUser);

    const body = await req.json();
    const { event_id, test_mode = false } = body;

    if (!event_id) {
      return new Response(
        JSON.stringify({ error: 'Missing event_id' }),
        { status: 400, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    // Get event details
    const { data: event, error: eventError } = await supabase
      .from('events')
      .select('*, created_by')
      .eq('id', event_id)
      .single();

    if (eventError || !event) {
      return new Response(
        JSON.stringify({ error: 'Event not found' }),
        { status: 404, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const hasEventPermission = hasAnyPermission(ctx, [PERMISSIONS.tenant.eventsCreate, PERMISSIONS.tenant.messaging]);
    const isOrganizer = event.created_by === user.id;
    const sameTenant =
      ctx?.active_tenant_id === event.tenant_id ||
      ctx?.tenant_roles?.some((m) => m.is_active && m.tenant_id === event.tenant_id);

    if (!hasEventPermission && (!isOrganizer || !sameTenant)) {
      return new Response(
        JSON.stringify({ error: 'Forbidden: only admins or event organizers in the same tenant can broadcast' }),
        { status: 403, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const resendApiKey = Deno.env.get('RESEND_API_KEY');

    // Get all users in the same tenant (or just first 5 in test mode)
    // P0-SEC: Filter by tenant_id to prevent cross-tenant email enumeration
    let query = supabase
      .from('profiles')
      .select('id, email, full_name')
      .eq('tenant_id', event.tenant_id)
      .not('email', 'is', null);

    if (test_mode) {
      query = query.limit(5);
    }

    const { data: users, error: usersError } = await query;

    if (usersError) {
      return new Response(
        JSON.stringify({ error: 'Failed to fetch users' }),
        { status: 500, headers: { ...cors, 'Content-Type': 'application/json' } }
      );
    }

    const recipients = [];

    for (const recipient of users || []) {
      if (!recipient.email) continue;

      const variables = {
        recipient_name: recipient.full_name || 'Alumni',
        event_title: event.title,
        event_date: new Date(event.start_date).toLocaleDateString(),
        event_location: event.venue || 'Online',
        event_type: event.event_type,
        event_description: event.description || '',
        event_url: `${supabaseUrl.replace('.supabase.co', '')}/events/${event_id}`
      };

      // Call the templated email function
      const emailResult = await fetch(`${supabaseUrl}/functions/v1/send-templated-email`, {
        method: 'POST',
        headers: {
          'Authorization': `Bearer ${supabaseKey}`,
          'Content-Type': 'application/json',
        },
        body: JSON.stringify({
          template_key: 'event_broadcast',
          to: recipient.email,
          variables
        })
      });

      recipients.push({
        user_id: recipient.id,
        email: recipient.email,
        sent: emailResult.ok
      });
    }

    return new Response(
      JSON.stringify({
        success: true,
        event_id,
        recipients_count: recipients.length,
        test_mode,
        recipients: test_mode ? recipients : undefined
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
