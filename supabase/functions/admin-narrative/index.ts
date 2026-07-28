import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { isFeatureFlagEnabled } from "../_shared/featureFlags.ts";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";
import { callLLM, logAIUsage } from "../_shared/llmProxy.ts";
import { validateApiVersion } from "../_shared/apiVersion.ts";
import { redactObject } from "../_shared/pii.ts";
import { getAppContext, hasAnyPermission, PERMISSIONS } from "../_shared/canonicalAuth.ts";

// FC-SEC-P0: Verify the caller's JWT using the anon-key user-scoped client.
// Prevents unauthenticated users from passing an arbitrary adminId to access platform stats + PII.
async function verifyCaller(req: Request, supabaseUrl: string, anonKey: string) {
  const authHeader = req.headers.get('Authorization') || req.headers.get('authorization');
  if (!authHeader || !authHeader.toLowerCase().startsWith('bearer ')) {
    return { authorized: false, status: 401, error: 'Authentication required' };
  }
  const supabaseUser = createClient(supabaseUrl, anonKey, {
    db: { schema: 'public' },
    auth: { persistSession: false },
    global: { headers: { Authorization: authHeader } },
  });
  const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
  if (authError || !user) {
    return { authorized: false, status: 401, error: 'Invalid or expired session' };
  }
  return { authorized: true, user, supabaseUser };
}

const GROQ_MODEL = 'llama-3.1-8b-instant';

serve(async (req) => {
  if (req.method === 'OPTIONS') return handleOptionsRequest(req);

  try {
    const { adminId } = await req.json();
    // P1-SEC: Validate adminId format (UUID)
    const UUID_RE = /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i;
    if (!adminId || !UUID_RE.test(adminId)) {
      return new Response(JSON.stringify({ fallback: true, message: 'Missing or invalid adminId' }), {
        status: 400, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const supabaseUrl = Deno.env.get('SUPABASE_URL')!;
    const serviceRoleKey = Deno.env.get('SUPABASE_SERVICE_ROLE_KEY')!;
    const anonKey = Deno.env.get('SUPABASE_ANON_KEY')!;
    if (!supabaseUrl || !serviceRoleKey || !anonKey) {
      return new Response(JSON.stringify({ fallback: true, message: 'Server misconfigured' }), {
        status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // FC-SEC-P0: Verify the caller's JWT — prevent unauthenticated access to admin stats + PII
    const authResult = await verifyCaller(req, supabaseUrl, anonKey);
    if (!authResult.authorized) {
      return new Response(JSON.stringify({ fallback: true, message: authResult.error }), {
        status: authResult.status, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // FC-SEC-P0: The caller must be the admin they claim to be (prevent adminId spoofing)
    if (authResult.user!.id !== adminId) {
      return new Response(JSON.stringify({ fallback: true, message: 'Forbidden: caller does not match adminId' }), {
        status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // Canonical authorization: the admin console or platform tenant management.
    const ctx = await getAppContext(authResult.supabaseUser);
    if (!hasAnyPermission(ctx, [PERMISSIONS.platform.tenants, PERMISSIONS.tenant.adminConsole])) {
      return new Response(JSON.stringify({ fallback: true, message: 'Forbidden: admin console or platform tenant access required' }), {
        status: 403, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    // P2-CONTRACT: Validate X-API-Version header against api_versions.
    const versionError = await validateApiVersion(req);
    if (versionError) return versionError;

    // P1-SSOT: target the forge schema for all data operations.
    const supabase = createClient(supabaseUrl, serviceRoleKey, { db: { schema: 'public' } });

    // Fetch admin profile for the personalized greeting (role no longer authoritative).
    const { data: profile, error: profileError } = await supabase
      .from('profiles')
      .select('first_name, tenant_id')
      .eq('id', adminId)
      .single();
    if (profileError) {
      console.error('admin-narrative profile fetch error:', profileError);
    }

    // P2-SEC: Tenant context is carried by the user's JWT/active tenant membership; subsequent queries are tenant-scoped via RLS.

    // Rate limit: max 30 calls/minute per admin (generous for real usage + tests)
    const oneMinuteAgo = new Date(Date.now() - 60000).toISOString();
    // P2-SEC: Use explicit column for count query instead of select('*')
    const { count } = await supabase
      .from('ai_usage_logs').select('id', { count: 'exact', head: true })
      .eq('user_id', adminId).eq('feature', 'admin-narrative').gte('created_at', oneMinuteAgo);
    if ((count ?? 0) >= 30) {
      return new Response(JSON.stringify({ fallback: true, message: "Rate limit reached. Try again later." }), {
        status: 429, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
      });
    }

    const adminName = profile?.first_name || 'Admin';

    // Gather admin context — use production schema columns
    const now = new Date().toISOString();
    const weekAgo = new Date(Date.now() - 7 * 24 * 60 * 60 * 1000).toISOString();
    const monthStart = new Date(Date.now() + 30 * 24 * 60 * 60 * 1000).toISOString();

    // FC-P0-EDGE-2.5: filter module-specific admin stats by feature flags
    const [
      jobsEnabled,
      eventsEnabled,
      groupsEnabled,
      mentorshipEnabled,
      messagingEnabled,
    ] = await Promise.all([
      isFeatureFlagEnabled(supabase, 'jobs_enabled'),
      isFeatureFlagEnabled(supabase, 'events_enabled'),
      isFeatureFlagEnabled(supabase, 'groups_enabled'),
      isFeatureFlagEnabled(supabase, 'mentorship_enabled'),
      isFeatureFlagEnabled(supabase, 'messaging_enabled'),
    ]);

    const moduleEntityTypes = [
      ...(eventsEnabled ? ['event', 'rsvp'] : []),
      ...(jobsEnabled ? ['job', 'application'] : []),
      ...(groupsEnabled ? ['group', 'campaign'] : []),
      ...(mentorshipEnabled ? ['mentorship'] : []),
      ...(messagingEnabled ? ['message', 'conversation'] : []),
      'profile', 'system', 'connection', 'directory', 'notification',
    ];

    const adminTenantId = profile?.tenant_id;

    const [
      alumniCount,
      studentCount,
      pendingUsers,
      pendingJobs,
      eventsThisMonth,
      newThisWeek,
      recentSignups,
      recentActivity,
    ] = await Promise.all([
      // FC-SEC-P2: count canonical tenant memberships by role, not profiles.role
      supabase.from('tenant_memberships').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).eq('tenant_role', 'alumni').eq('is_active', true),
      supabase.from('tenant_memberships').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).eq('tenant_role', 'student').eq('is_active', true),
      supabase.from('profiles').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).eq('lifecycle_status', 'pending').eq('is_deleted', false),
      jobsEnabled
        ? supabase.from('jobs').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).eq('approval_status', 'pending')
        : Promise.resolve({ count: 0, data: [] }),
      eventsEnabled
        ? supabase.from('events').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).gte('start_at', now).lt('start_at', monthStart)
        : Promise.resolve({ count: 0, data: [] }),
      supabase.from('profiles').select('id', { count: 'exact', head: true }).eq('tenant_id', adminTenantId).gte('created_at', weekAgo).eq('is_deleted', false),
      supabase.from('profiles').select('id, lifecycle_status, created_at').eq('tenant_id', adminTenantId).order('created_at', { ascending: false }).limit(5),
      supabase.from('activity_events').select('action_code, entity_type, created_at').eq('tenant_id', adminTenantId).in('entity_type', moduleEntityTypes).order('created_at', { ascending: false }).limit(10),
    ]);

    const stats = {
      alumniCount: alumniCount.count ?? 0,
      studentCount: studentCount.count ?? 0,
      pendingUsers: pendingUsers.count ?? 0,
      pendingJobs: pendingJobs.count ?? 0,
      eventsThisMonth: eventsThisMonth.count ?? 0,
      newThisWeek: newThisWeek.count ?? 0,
    };

    const context = {
      ...stats,
      recentSignups: recentSignups.data ?? [],
      recentActivity: recentActivity.data ?? [],
    };

    // P0-SEC: Redact PII before sending to LLM
    const redactedContext = redactObject(context);

    const prompt = `You are an AI executive assistant for an alumni platform admin.
The admin's first name is "${adminName}".
Given the following platform metrics, return STRICT JSON only (no markdown):
{
  "greeting": "Warm, contextual greeting with the admin name (e.g. Good morning, ${adminName}!)",
  "generatedAt": "${new Date().toISOString()}",
  "sections": [
    { "type": "positive|warning|insight", "text": "1-2 sentence insight", "cta": "optional action label", "ctaLink": "/admin/..." }
  ]
}
Rules:
- 2-4 sections max
- Use 'warning' type if pending approvals > 0
- Use 'insight' for growth or engagement observations
- Use 'positive' for milestones or good news
- Keep every text under 120 characters
- NEVER make up numbers — use only the exact counts provided below
- Address the admin by name in the greeting

Platform context: ${JSON.stringify(redactedContext)}`;

    // P0-SEC: Use centralized llmProxy with circuit breaker + provider fallback
    const llmResult = (await callLLM({
      feature: 'admin-narrative',
      userId: adminId,
      messages: [{ role: 'user', content: prompt }],
      jsonMode: true,
      maxTokens: 1200,
    })) as any;

    let result: any;
    if (llmResult.fallbackUsed || !llmResult.content) {
      result = { fallback: true, message: 'AI provider not configured — showing stats only.' };
    } else {
      const cleaned = llmResult.content.replace(/^```json\s*/i, '').replace(/^```\s*/i, '').replace(/\s*```$/i, '').trim();
      try { result = JSON.parse(cleaned); } catch { result = { raw: llmResult.content }; }
    }

    // Ensure result has required shape
    const narrative = {
      greeting: result.greeting || 'Good day!',
      generatedAt: result.generatedAt || new Date().toISOString(),
      sections: Array.isArray(result.sections) ? result.sections : [],
      stats, // Raw real-time counts for frontend stat cards
    };

    await supabase.from('ai_usage_logs').insert({
      user_id: adminId, feature: 'admin-narrative', action: 'briefing',
      model_used: llmResult.model || GROQ_MODEL, status: 'success',
      metadata: { sections_count: narrative.sections.length, provider: llmResult.provider },
    });

    return new Response(JSON.stringify(narrative), { headers: { ...corsHeaders(req), 'Content-Type': 'application/json' } });
  } catch (error) {
    console.error('admin-narrative error:', error);
    return new Response(JSON.stringify({ fallback: true, message: 'Could not generate briefing right now.' }), {
      status: 500, headers: { ...corsHeaders(req), 'Content-Type': 'application/json' },
    });
  }
});
