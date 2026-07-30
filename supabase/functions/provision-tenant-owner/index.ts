// Deno Edge Function: provision-tenant-owner
// Sends an invitation email to a newly-provisioned tenant's owner via
// Supabase Auth's inviteUserByEmail(). The triggers ensure_profile_for_new_user
// and handle_new_user_tenant_membership will create the profile and
// tenant_memberships rows with the correct tenant_id and tenant_role.
//
// Called by TenantSetupWizard.jsx AFTER provision_tenant_with_package RPC
// returns the tenant_id.
//
// Set env: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, SUPABASE_ANON_KEY, PUBLIC_ORIGIN
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { corsHeaders } from "../_shared/cors.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
import {
  getAppContext,
  hasPermission,
  PERMISSIONS,
} from "../_shared/canonicalAuth.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY");
const PUBLIC_ORIGIN = Deno.env.get("PUBLIC_ORIGIN");

if (!PUBLIC_ORIGIN) {
  console.error("[provision-tenant-owner] PUBLIC_ORIGIN environment variable is required");
}

if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !SUPABASE_ANON_KEY) {
  console.error("Missing SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, or SUPABASE_ANON_KEY env for provision-tenant-owner function");
}

const supabaseAdmin = createClient(
  SUPABASE_URL || "",
  SERVICE_ROLE_KEY || "",
  { db: { schema: 'public' }, auth: { persistSession: false } }
);

function sanitizeString(val: unknown, maxLen: number = 200): string {
  if (typeof val !== "string") return "";
  return val.replace(/<[^>]*>/g, "").trim().slice(0, maxLen);
}

function validateEmail(email: string): boolean {
  if (!email || email.length > 320) return false;
  return /^[^\s@]+@[^\s@]+\.[^\s@]+$/.test(email);
}

function validateUUID(id: string): boolean {
  return /^[0-9a-f]{8}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{4}-[0-9a-f]{12}$/i.test(id);
}

serve(async (req) => {
  try {
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders(req) });
    }

    const validationError = validateRequest(req);
    if (validationError) return validationError;

    if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !SUPABASE_ANON_KEY) {
      return new Response(JSON.stringify({ error: "Server misconfigured" }), {
        status: 500,
        headers: { ...corsHeaders(req), "Content-Type": "application/json" },
      });
    }

    if (req.method !== "POST") {
      return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const auth = req.headers.get("Authorization") || req.headers.get("authorization");
    if (!auth || !auth.toLowerCase().startsWith("bearer ")) {
      return new Response(JSON.stringify({ error: "Unauthorized: missing bearer token" }), { status: 401, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Verify the calling user
    const supabaseUser = createClient(
      SUPABASE_URL,
      SUPABASE_ANON_KEY,
      { db: { schema: 'public' }, auth: { persistSession: false }, global: { headers: { Authorization: auth } } }
    );
    const { data: { user }, error: authError } = await supabaseUser.auth.getUser();
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized: invalid token" }), { status: 401, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Authorization: must have platform.tenants.manage permission
    const ctx = await getAppContext(supabaseUser);
    if (!ctx?.authenticated) {
      return new Response(JSON.stringify({ error: "Forbidden: no active context" }), { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }
    if (!hasPermission(ctx, PERMISSIONS.platform.tenants)) {
      return new Response(JSON.stringify({ error: "Forbidden: platform.tenants.manage permission required" }), { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Rate limit: 5 owner invitations per admin per minute
    const limit = await checkRateLimit('provision-tenant-owner', user.id, 5);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }), {
        status: 429,
        headers: { ...corsHeaders(req), "Content-Type": "application/json" }
      });
    }

    // Parse and validate request body
    const body = await req.json();
    const { tenant_id, owner_email, owner_first_name, owner_last_name } = body;

    if (!tenant_id || !validateUUID(tenant_id)) {
      return new Response(JSON.stringify({ error: "Valid tenant_id is required" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const email = typeof owner_email === "string" ? owner_email.trim().toLowerCase() : "";
    if (!validateEmail(email)) {
      return new Response(JSON.stringify({ error: "Valid owner_email is required" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const firstName = sanitizeString(owner_first_name);
    const lastName = sanitizeString(owner_last_name);

    // Verify the tenant exists
    const { data: tenant, error: tenantErr } = await supabaseAdmin
      .from('tenants')
      .select('id, name, slug')
      .eq('id', tenant_id)
      .single();

    if (tenantErr || !tenant) {
      return new Response(JSON.stringify({ error: "Tenant not found" }), { status: 404, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Send the invitation via Supabase Auth
    // The metadata flows through to the triggers:
    //   - ensure_profile_for_new_user: reads tenant_id, role, first_name, last_name
    //   - handle_new_user_tenant_membership: reads tenant_role, creates membership
    const { data, error } = await supabaseAdmin.auth.admin.inviteUserByEmail(email, {
      redirectTo: `${PUBLIC_ORIGIN}/auth/callback`,
      data: {
        tenant_id: tenant_id,
        tenant_role: 'institute_owner',
        role: 'admin', // profiles.role uses app_role_enum — 'admin' is valid
        first_name: firstName || null,
        last_name: lastName || null,
      },
    });

    if (error) {
      console.error("[provision-tenant-owner] inviteUserByEmail error:", error);
      return new Response(JSON.stringify({ error: "Failed to send owner invitation email. Please check the email address and try again." }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Update the tenant_invitations row status to 'sent'
    await supabaseAdmin
      .from('tenant_invitations')
      .update({ status: 'sent', updated_at: new Date().toISOString() })
      .eq('tenant_id', tenant_id)
      .eq('email', email)
      .eq('status', 'pending');

    // Log to admin_actions
    await supabaseAdmin.from('admin_actions').insert({
      admin_id: user.id,
      action_type: 'tenant_owner_invitation',
      target_type: 'tenant',
      target_id: tenant_id,
      description: `Invited ${email} as institute_owner for tenant ${tenant.slug}`,
      metadata: { email, tenant_id, tenant_slug: tenant.slug, role: 'institute_owner' },
      user_agent: req.headers.get('user-agent') || null,
    });

    // Log to security_events
    await supabaseAdmin.from('security_events').insert({
      event_type: 'tenant_owner_invitation',
      severity: 'medium',
      user_id: user.id,
      details: { action: 'provision_tenant_owner', target_email: email, tenant_id, tenant_slug: tenant.slug },
      user_agent: req.headers.get('user-agent') || null,
    });

    return new Response(JSON.stringify({
      ok: true,
      tenant_id,
      owner_email: email,
      invitation_sent: true,
    }), { status: 200, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });

  } catch (e) {
    console.error("[provision-tenant-owner] error:", e);
    return new Response(JSON.stringify({ error: "Internal error" }), { status: 500, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
  }
});
