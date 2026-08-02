/**
 * sandbox-cleanup — Supabase Edge Function
 *
 * Scheduled to run every 5 minutes via Supabase pg_cron or external scheduler.
 * Finds all expired sandbox sessions and:
 *   1. Deletes the sandbox tenant (cascade cleans up tenant data)
 *   2. Marks the session as 'expired'
 *
 * This ensures sandbox data is automatically cleaned up even if the user
 * closes their browser without clicking "End Session".
 *
 * Invocation:
 *   - Supabase pg_cron: SELECT cron.schedule('sandbox-cleanup', '*\/5 * * * *', ...
 *   - External scheduler: curl -X POST https://<project>.supabase.co/functions/v1/sandbox-cleanup \
 *       -H "Authorization: Bearer <service_role_key>"
 *
 * Security:
 *   - Only callable with service_role key (not anon or authenticated)
 *   - Verifies authorization header before executing
 */

import { createClient } from 'https://esm.sh/@supabase/supabase-js@2';

const SUPABASE_URL = Deno.env.get('SUPABASE_URL')!;
const SERVICE_ROLE_KEY = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;

const supabase = createClient(SUPABASE_URL, SERVICE_ROLE_KEY, {
  auth: {
    autoRefreshToken: false,
    persistSession: false,
  },
});

Deno.serve(async (req: Request) => {
  // Verify authorization — only service_role can call this
  const authHeader = req.headers.get('Authorization');
  if (!authHeader || !authHeader.startsWith('Bearer ')) {
    return new Response(JSON.stringify({ error: 'Unauthorized' }), {
      status: 401,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  const token = authHeader.replace('Bearer ', '');
  if (token !== SERVICE_ROLE_KEY) {
    return new Response(JSON.stringify({ error: 'Forbidden' }), {
      status: 403,
      headers: { 'Content-Type': 'application/json' },
    });
  }

  try {
    // Find all active sessions that have expired
    const { data: expiredSessions, error: findError } = await supabase
      .from('sandbox_sessions')
      .select('id, session_token, tenant_id, lead_id, expires_at')
      .eq('status', 'active')
      .lt('expires_at', new Date().toISOString());

    if (findError) {
      throw new Error(`Failed to find expired sessions: ${findError.message}`);
    }

    if (!expiredSessions || expiredSessions.length === 0) {
      return new Response(
        JSON.stringify({ message: 'No expired sessions to clean up', cleaned: 0 }),
        { status: 200, headers: { 'Content-Type': 'application/json' } }
      );
    }

    let cleaned = 0;
    let errors = 0;

    for (const session of expiredSessions) {
      try {
        // Delete the sandbox tenant (cascade will clean up tenant data)
        if (session.tenant_id) {
          const { error: deleteError } = await supabase
            .from('tenants')
            .delete()
            .eq('id', session.tenant_id);

          if (deleteError) {
            console.error(`Failed to delete tenant ${session.tenant_id}:`, deleteError.message);
          }
        }

        // Mark session as expired
        const { error: updateError } = await supabase
          .from('sandbox_sessions')
          .update({
            status: 'expired',
            ended_at: new Date().toISOString(),
          })
          .eq('id', session.id);

        if (updateError) {
          console.error(`Failed to mark session ${session.id} as expired:`, updateError.message);
          errors++;
        } else {
          cleaned++;
          console.log(`Cleaned up sandbox session: ${session.session_token}`);
        }
      } catch (sessionErr) {
        console.error(`Error cleaning session ${session.id}:`, sessionErr);
        errors++;
      }
    }

    return new Response(
      JSON.stringify({
        message: `Cleanup complete`,
        cleaned,
        errors,
        total_expired: expiredSessions.length,
      }),
      { status: 200, headers: { 'Content-Type': 'application/json' } }
    );
  } catch (err) {
    const message = err instanceof Error ? err.message : String(err);
    console.error('Sandbox cleanup failed:', message);
    return new Response(
      JSON.stringify({ error: 'Cleanup failed', details: message }),
      { status: 500, headers: { 'Content-Type': 'application/json' } }
    );
  }
});
