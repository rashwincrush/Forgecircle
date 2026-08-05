import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { isFeatureFlagEnabled } from '../_shared/featureFlags.ts';

Deno.serve(async (req: Request) => {
  // Only allow POST requests
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  // AUTHORIZATION: Only callable by Supabase cron or with CRON_SECRET
  // P0-SEC fix (2026-08-02): Fail closed when CRON_SECRET is not set.
  // Previously, if CRON_SECRET was unset, any caller could bypass by setting
  // x-supabase-cron: 1 header. Now requires CRON_SECRET to be configured.
  const cronSecret = Deno.env.get('CRON_SECRET');
  if (!cronSecret) {
    console.error('CRON_SECRET not configured — send-event-reminders is unprotected');
    return new Response(JSON.stringify({ error: 'Server misconfigured' }), {
      status: 503,
      headers: { 'Content-Type': 'application/json' }
    });
  }
  const reqSecret = req.headers.get('x-cron-secret') || '';
  const isSupabaseCron = req.headers.get('x-supabase-cron') === '1';

  if (!isSupabaseCron && reqSecret !== cronSecret) {
    return new Response(JSON.stringify({ error: 'Forbidden: cron-only endpoint' }), {
      status: 403,
      headers: { 'Content-Type': 'application/json' }
    });
  }

  try {
    // Initialize Supabase client with service role key
    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const supabaseServiceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const supabase = createClient(supabaseUrl, supabaseServiceKey, { db: { schema: 'public' } });

    // Feature flag guard: reminders require events and notifications to be enabled
    const eventsEnabled = await isFeatureFlagEnabled(supabase, 'events_enabled');
    const eventRsvpsEnabled = await isFeatureFlagEnabled(supabase, 'event_rsvps_enabled');
    const notificationsEnabled = await isFeatureFlagEnabled(supabase, 'notifications_enabled');
    if (!eventsEnabled || !eventRsvpsEnabled || !notificationsEnabled) {
      console.log('Event reminders skipped: feature flags disabled', { eventsEnabled, eventRsvpsEnabled, notificationsEnabled });
      return new Response(JSON.stringify({
        success: false,
        message: 'Event reminders disabled by feature flags',
        skipped: true
      }), {
        status: 200,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    console.log('Starting event reminders processing...');

    // Call the SQL function that handles event reminders
    const { data, error } = await supabase.rpc('send_event_reminders');

    if (error) {
      console.error('Error calling send_event_reminders function:', error);
      return new Response(JSON.stringify({ error: 'Failed to process event reminders' }), {
        status: 500,
        headers: { 'Content-Type': 'application/json' }
      });
    }

    console.log('Event reminders processed successfully');

    return new Response(JSON.stringify({
      success: true,
      message: 'Event reminders processed successfully'
    }), {
      status: 200,
      headers: { 'Content-Type': 'application/json' }
    });

  } catch (error) {
    console.error('Error in send-event-reminders:', error);
    return new Response(JSON.stringify({ error: 'Internal error' }), {
      status: 500,
      headers: { 'Content-Type': 'application/json' }
    });
  }
});
