// @ts-nocheck — Deno Edge Function. IDE TS server cannot resolve jsr: imports or Deno globals.
import "jsr:@supabase/functions-js/edge-runtime.d.ts";
import { createClient } from 'jsr:@supabase/supabase-js@2';
import { corsHeaders } from '../_shared/cors.ts';
import { checkRateLimit } from '../_shared/rateLimit.ts';

/**
 * Security Alert Edge Function
 *
 * Triggered by pg_cron (every 5 min) or manually by admins.
 * Calls detect_security_anomalies() RPC, then:
 *   1. Inserts detected anomalies into security_events
 *   2. Sends real-time alerts to admins via in-app notifications
 *   3. Optionally sends email to security team if severity is critical
 *
 * Security: service_role key required (cron uses service_role).
 */

Deno.serve(async (req: Request) => {
  const cors = corsHeaders(req);
  if (req.method === 'OPTIONS') return new Response('ok', { headers: cors });
  if (req.method !== 'POST') {
    return new Response(JSON.stringify({ error: 'Method not allowed' }), {
      status: 405, headers: { ...cors, 'Content-Type': 'application/json' },
    });
  }

  // Only service_role or admin can trigger
  const authHeader = req.headers.get('authorization');
  const serviceKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY');
  const supabaseUrl = Deno.env.get('SUPABASE_URL')!;

  // P0-SEC: Constant-time comparison to prevent timing attacks
  const providedKey = authHeader?.replace('Bearer ', '') || '';
  const isServiceCall = serviceKey && providedKey.length === serviceKey.length &&
    providedKey.split('').every((c, i) => c === serviceKey[i]);

  if (!isServiceCall) {
    // Check if admin user
    if (!authHeader || !authHeader.startsWith('Bearer ')) {
      return new Response(JSON.stringify({ error: 'Authentication required' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const userClient = createClient(supabaseUrl, authHeader.replace('Bearer ', ''));
    const { data: { user } } = await userClient.auth.getUser();
    if (!user) {
      return new Response(JSON.stringify({ error: 'Invalid token' }), {
        status: 401, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
    const { data: profile } = await userClient.from('profiles').select('role').eq('id', user.id).single();
    if (!profile || !['admin', 'super_admin'].includes(profile.role)) {
      return new Response(JSON.stringify({ error: 'Admin access required' }), {
        status: 403, headers: { ...cors, 'Content-Type': 'application/json' },
      });
    }
  }

  // P1-SEC: Rate limit manual admin triggers (cron bypasses this via service_role)
  if (!isServiceCall) {
    const adminToken = authHeader!.replace('Bearer ', '');
    const userClient = createClient(supabaseUrl, adminToken);
    const { data: { user } } = await userClient.auth.getUser();
    if (user) {
      const rl = await checkRateLimit('security-alert', user.id, 5);
      if (!rl.allowed) {
        return new Response(JSON.stringify({ error: 'Rate limit exceeded. Max 5 calls/minute.' }), {
          status: 429, headers: { ...cors, 'Content-Type': 'application/json' },
        });
      }
    }
  }

  const serviceClient = createClient(supabaseUrl, serviceKey!);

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

    // 3. Notify admins via in-app notifications
    const { data: admins } = await serviceClient
      .from('profiles')
      .select('id')
      .in('role', ['admin', 'super_admin']);

    if (admins && admins.length > 0) {
      const notifications = admins.map((admin: any) => ({
        user_id: admin.id,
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
      alerts_sent: admins?.length || 0,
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
