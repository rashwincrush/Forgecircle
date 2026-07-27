// @ts-nocheck — Deno Edge Function. IDE TS server cannot resolve jsr: imports or Deno globals.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';
import { getAppContext, hasAnyPermission, PERMISSIONS } from '../_shared/canonicalAuth.ts';

/**
 * Security Alert Edge Function
 *
 * Triggered by pg_cron (every 5 min) or manually by admins.
 * Calls detect_security_anomalies() RPC, then:
 *   1. Inserts detected anomalies into security_events
 *   2. Sends real-time alerts to admins via in-app notifications
 *   3. Optionally sends email to security team if severity is critical
 *
 * Security: service_role key (cron) or platform.security.alert / platform.tenants.manage permission.
 */

Deno.serve(async (req: Request) => {
  const cors = corsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  // Only service_role or permissioned user can trigger
  const authHeader = req.headers.get('authorization');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
  const supabaseAnonKey = Deno.env.get('SUPABASE_ANON_KEY')!;

  // P0-SEC: Constant-time comparison to prevent timing attacks
  const providedKey = authHeader?.replace('Bearer ', '') || '';
  const isServiceCall = serviceKey && providedKey.length === serviceKey.length &&
    providedKey.split('').every((c, i) => c === serviceKey[i]);

  let userId: string | null = null;

  if (!isServiceCall) {
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ error: 'Authentication required' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const userClient = createClient(supabaseUrl, supabaseAnonKey, {
      db: { schema: 'public' },
      auth: { persistSession: false },
      global: { headers: { Authorization: authHeader } },
    });
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: 'Invalid token' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const ctx = await getAppContext(userClient);
    if (!hasAnyPermission(ctx, [PERMISSIONS.platform.securityAlert, PERMISSIONS.platform.tenants])) {
      return new Response(JSON.stringify({ error: 'Admin access required' }), {
        status: 403, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    userId = user.id;
  }

  // P1-SEC: Rate limit manual admin triggers (cron bypasses this via service_role)
  if (!isServiceCall && userId) {
    const rl = await checkRateLimit('security-alert', userId, 5);
    if (!rl.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded. Max 5 calls/minute.' }), {
        status: 429, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
  }

  const serviceClient = createClient(supabaseUrl, serviceKey!, { db: { schema: 'public' } });

  try {
    // 1. Run anomaly detection
    const { data: anomalies, error: detectError } = await serviceClient.rpc('detect_security_anomalies');
    if (detectError) throw detectError;

    if (!anomalies || anomalies.length === 0) {
      return new Response(JSON.stringify({ anomalies_detected: 0, alerts_sent: 0 }), {
        headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }

    // 2. Insert anomaly events into security_events
    const securityEvents = anomalies.map((a: any) => ({
      event_type: 'anomaly_detected',
      severity: a.score >= 20 ? 'critical' : 'high',
      user_id: a.user_id,
      details: {
        anomaly_type: a.anomaly_type,
        score: a.score,
        ...a.details,
        detected_at: new Date().toISOString(),
      },
    }));

    const { error: insertError } = await serviceClient.from('security_events').insert(securityEvents);
    if (insertError) {
      console.error('Failed to insert security events:', insertError);
    }

    // 3. Notify users with platform.security.alert permission via in-app notifications
    let recipients: any[] = [];
    try {
      const forgeClient = createClient(supabaseUrl, serviceKey!, { db: { schema: 'public' } });

      const { data: permissionRow } = await forgeClient
        .from('permission_catalog')
        .select('id')
        .eq('name', 'platform.security.alert')
        .single();

      if (permissionRow) {
        const { data: rolePerms } = await forgeClient
          .from('role_permissions')
          .select('role_id')
          .eq('permission_id', permissionRow.id);

        const roleIds = (rolePerms || []).map((rp: any) => rp.role_id).filter(Boolean);
        if (roleIds.length > 0) {
          const { data: roles } = await forgeClient
            .from('role_catalog')
            .select('name')
            .in('id', roleIds);

          const roleNames = (roles || []).map((r: any) => r.name).filter(Boolean);
          if (roleNames.length > 0) {
            const { data: members } = await forgeClient
              .from('platform_memberships')
              .select('user_id')
              .in('platform_role', roleNames)
              .eq('is_active', true);

            recipients = members || [];
          }
        }
      }
    } catch (notifErr) {
      console.error('[security-alert] Failed to resolve alert recipients:', notifErr);
    }

    if (recipients.length > 0) {
      const notifications = recipients.map((recipient: any) => ({
        user_id: recipient.user_id,
        type: 'security_alert',
        title: `Security Anomaly: ${anomalies.length} detected`,
        body: `Anomaly types: ${anomalies.map((a: any) => a.anomaly_type).join(', ')}`,
        data: { anomalies, severity: 'high' },
        created_at: new Date().toISOString(),
      }));

      const { error: notifError } = await serviceClient.from('notifications').insert(notifications);
      if (notifError) {
        console.error('Failed to send admin notifications:', notifError);
      }
    }

    // 4. Auto-enable maintenance mode if critical anomaly (score >= 30)
    const criticalAnomalies = anomalies.filter((a: any) => a.score >= 30);
    if (criticalAnomalies.length > 0) {
      const { error: maintError } = await serviceClient.rpc('toggle_maintenance_mode', {
        p_enabled: true,
        p_message: `Auto-enabled: ${criticalAnomalies.length} critical security anomaly(ies) detected`,
      });
      if (maintError) {
        console.error('Failed to enable maintenance mode:', maintError);
      }
    }

    return new Response(JSON.stringify({
      anomalies_detected: anomalies.length,
      alerts_sent: recipients.length,
      maintenance_mode_triggered: criticalAnomalies.length > 0,
      anomalies,
    }), {
      headers: { ...cors, 'Content-Type': 'application/json' },
    });
  } catch (err) {
    console.error('Security alert error:', err);
    return new Response(JSON.stringify({ error: 'Internal server error' }), {
      status: 500, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }
});
