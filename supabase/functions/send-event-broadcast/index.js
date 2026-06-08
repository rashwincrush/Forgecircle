import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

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
    const { event_id, test_mode = false } = body;

    if (!event_id) {
      return new Response(
        JSON.stringify({ error: 'Missing event_id' }),
        { status: 400, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const supabaseUrl = Deno.env.get('PROJECT_URL') || Deno.env.get('SUPABASE_URL');
    const supabaseKey = Deno.env.get('SERVICE_ROLE_KEY') || Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
    const resendApiKey = Deno.env.get('RESEND_API_KEY');

    if (!supabaseUrl || !supabaseKey) {
      return new Response(
        JSON.stringify({ error: 'Supabase credentials not configured' }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const supabase = createClient(supabaseUrl, supabaseKey);

    // Get event details
    const { data: event, error: eventError } = await supabase
      .from('events')
      .select('*')
      .eq('id', event_id)
      .single();

    if (eventError || !event) {
      return new Response(
        JSON.stringify({ error: 'Event not found', details: eventError }),
        { status: 404, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    // Get all users (or just first 5 in test mode)
    let query = supabase
      .from('profiles')
      .select('id, email, full_name')
      .not('email', 'is', null);

    if (test_mode) {
      query = query.limit(5);
    }

    const { data: users, error: usersError } = await query;

    if (usersError) {
      return new Response(
        JSON.stringify({ error: 'Failed to fetch users', details: usersError }),
        { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
      );
    }

    const recipients = [];

    for (const user of users || []) {
      if (!user.email) continue;

      const variables = {
        recipient_name: user.full_name || 'Alumni',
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
          to: user.email,
          variables
        })
      });

      recipients.push({
        user_id: user.id,
        email: user.email,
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
      { status: 200, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );

  } catch (error) {
    console.error('Event broadcast error:', error);
    return new Response(
      JSON.stringify({ error: error.message }),
      { status: 500, headers: { ...corsHeaders, 'Content-Type': 'application/json' } }
    );
  }
}
