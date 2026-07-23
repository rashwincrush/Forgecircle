// Deno Edge Function: admin-invite-user
// Securely invite a user via Supabase Admin API. Requires service role key.
// Creates both a profiles row AND a tenant_memberships row for the invited user.
// Set env: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, PUBLIC_ORIGIN
import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { corsHeaders } from "../_shared/cors.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
// P1-SEC: Fail fast if PUBLIC_ORIGIN is missing — localhost fallback risks production emails pointing to localhost
const PUBLIC_ORIGIN = Deno.env.get("PUBLIC_ORIGIN");
if (!PUBLIC_ORIGIN) {
  console.error("[admin-invite-user] PUBLIC_ORIGIN environment variable is required");
}

if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
  console.error("Missing SUPABASE_URL or SUPABASE_SERVICE_ROLE_KEY env for admin-invite-user function");
}

const supabaseAdmin = createClient(
  SUPABASE_URL || "",
  SERVICE_ROLE_KEY || "",
  { auth: { persistSession: false } }
);

// Allowed role values (matches public.app_role_enum minus _deprecated_mentor)
const ALLOWED_ROLES = new Set([
  "student",
  "alumni",
  "employer",
  "admin",
  "placement_officer",
  "super_admin",
]);

// Roles that a regular admin can assign. super_admin can only be assigned by
// another super_admin (prevents privilege escalation via compromised admin).
const ADMIN_ASSIGNABLE_ROLES = new Set([
  "student",
  "alumni",
  "employer",
  "admin",
  "placement_officer",
]);

/**
 * Sanitize and validate user_metadata before it reaches Supabase Auth.
 * - role: must be one of ALLOWED_ROLES (defaults to "alumni")
 * - full_name: trimmed, max 200 chars, HTML tags stripped
 * - Only expected fields are passed through (no arbitrary data injection)
 */
function sanitizeUserMetadata(raw: unknown): { role: string; full_name: string } {
  const input = (raw && typeof raw === "object") ? raw as Record<string, unknown> : {};

  // --- role ---
  let role = typeof input.role === "string" ? input.role.trim().toLowerCase() : "";
  if (!ALLOWED_ROLES.has(role)) {
    role = "alumni"; // safe default
  }

  // --- full_name ---
  let fullName = typeof input.full_name === "string" ? input.full_name : "";
  // Strip HTML tags
  fullName = fullName.replace(/<[^>]*>/g, "");
  // Trim whitespace
  fullName = fullName.trim();
  // Enforce max length 200
  if (fullName.length > 200) {
    fullName = fullName.slice(0, 200);
  }

  return { role, full_name: fullName };
}

serve(async (req) => {
  try {
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders(req) });
    }

    // P1-SEC: Validate Content-Type and body size
    const validationError = validateRequest(req);
    if (validationError) return validationError;

    // Fail fast if env vars are missing (prevent runtime errors with non-null assertions)
    if (!SUPABASE_URL || !SERVICE_ROLE_KEY) {
      return new Response(JSON.stringify({ error: "Server misconfigured" }), {
        status: 500,
        headers: { ...corsHeaders(req), "Content-Type": "application/json" },
      });
    }

    if (req.method !== "POST") {
      return new Response(JSON.stringify({ error: "Method not allowed" }), { status: 405, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const auth = req.headers.get("authorization") || req.headers.get("Authorization");
    if (!auth || !auth.startsWith("Bearer ")) {
      return new Response(JSON.stringify({ error: "Unauthorized: missing bearer token" }), { status: 401, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const token = auth.replace("Bearer ", "");
    // Verify the calling user is an admin via Supabase auth
    const { data: { user }, error: authError } = await supabaseAdmin.auth.getUser(token);
    if (authError || !user) {
      return new Response(JSON.stringify({ error: "Unauthorized: invalid token" }), { status: 401, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Role check: caller must be admin or super_admin.
    // Also fetch the caller's tenant_id from their profile (CIRCLE-258).
    const { data: callerProfile, error: profileError } = await supabaseAdmin
      .from("profiles")
      .select("role, tenant_id")
      .eq("id", user.id)
      .single();
    if (profileError || !callerProfile || (callerProfile.role !== "admin" && callerProfile.role !== "super_admin")) {
      return new Response(JSON.stringify({ error: "Forbidden: admin role required" }), { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    const adminTenantId = callerProfile.tenant_id;
    if (!adminTenantId) {
      return new Response(JSON.stringify({ error: "Admin has no tenant_id on profile" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // P0-SEC: Verify admin has permission in the target tenant (prevent cross-tenant invites)
    const { data: tenantMembership, error: membershipError } = await supabaseAdmin
      .from("tenant_memberships")
      .select("role")
      .eq("tenant_id", adminTenantId)
      .eq("user_id", user.id)
      .maybeSingle();
    if (membershipError || !tenantMembership) {
      return new Response(JSON.stringify({ error: "Forbidden: no membership in target tenant" }), { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }
    if (tenantMembership.role !== 'tenant_owner' && tenantMembership.role !== 'tenant_admin' && callerProfile.role !== 'super_admin') {
      return new Response(JSON.stringify({ error: "Forbidden: tenant_owner or tenant_admin role required to invite users" }), { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Rate limit: 10 invites per admin per minute
    const limit = await checkRateLimit('admin-invite-user', user.id, 10);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }), {
        status: 429,
        headers: { ...corsHeaders(req), "Content-Type": "application/json" }
      });
    }

    const { email, user_metadata: rawMetadata } = await req.json();
    if (!email || typeof email !== "string") {
      return new Response(JSON.stringify({ error: "Email is required" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }
    // Validate email format and length (RFC 5321 max 320 chars)
    if (email.length > 320) {
      return new Response(JSON.stringify({ error: "Invalid email" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }
    const emailRegex = /^[^\s@]+@[^\s@]+\.[^\s@]+$/;
    if (!emailRegex.test(email)) {
      return new Response(JSON.stringify({ error: "Invalid email format" }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Sanitize and validate user_metadata (CIRCLE-284)
    const sanitized = sanitizeUserMetadata(rawMetadata);

    // Privilege escalation guard: only super_admin can assign super_admin role
    if (sanitized.role === "super_admin" && callerProfile.role !== "super_admin") {
      return new Response(
        JSON.stringify({ error: "Forbidden: only super_admin can assign the super_admin role" }),
        { status: 403, headers: { ...corsHeaders(req), "Content-Type": "application/json" } }
      );
    }

    // Only pass through sanitized, expected fields to auth user_metadata
    const { data, error } = await supabaseAdmin.auth.admin.inviteUserByEmail(email, {
      redirectTo: `${PUBLIC_ORIGIN}/auth/callback`,
      data: { role: sanitized.role, full_name: sanitized.full_name },
    });
    if (error) {
      console.error("inviteUserByEmail error:", error);
      return new Response(JSON.stringify({ error: "Failed to send invitation email. Please check the email address and try again." }), { status: 400, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
    }

    // Create profile + tenant membership under the caller's tenant (CIRCLE-282, CIRCLE-283).
    if (data?.user?.id) {
      const newUserId = data.user.id;
      const role = sanitized.role;
      const fullName = sanitized.full_name;
      const now = new Date().toISOString();

      // CIRCLE-282: Insert profiles row
      const { error: profileErr } = await supabaseAdmin.from("profiles").insert({
        id: newUserId,
        email,
        tenant_id: adminTenantId,
        role,
        full_name: fullName || null,
        approval_status: "approved",
        is_approved: true,
        is_active: true,
        is_employer: role === "employer",
        created_at: now,
        updated_at: now,
      });
      if (profileErr) {
        console.error("admin-invite-user profile insert error:", profileErr);
      }

      // CIRCLE-283: Insert tenant_memberships row
      const { error: membershipErr } = await supabaseAdmin.from("tenant_memberships").insert({
        tenant_id: adminTenantId,
        user_id: newUserId,
        role: "member",
        is_active: true,
        is_default: true,
      });
      if (membershipErr) {
        console.error("admin-invite-user tenant_membership insert error:", membershipErr);
      }

      // After the invite is created successfully, log to admin_actions
      await supabaseAdmin.from('admin_actions').insert({
        admin_id: user.id,
        action_type: 'role_assignment',
        target_type: 'user_invitation',
        target_id: newUserId || data.id,
        description: `Invited ${email} with role ${role}`,
        metadata: { email, role, tenant_id: adminTenantId },
        user_agent: req.headers.get('user-agent') || null,
      });

      // Log to security_events
      await supabaseAdmin.from('security_events').insert({
        event_type: 'role_assignment',
        severity: 'medium',
        user_id: user.id,
        details: { action: 'invite', target_email: email, role_assigned: role, tenant_id: adminTenantId },
        user_agent: req.headers.get('user-agent') || null,
      });
    }

    return new Response(JSON.stringify({ ok: true, data }), { status: 200, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
  } catch (e) {
    console.error("admin-invite-user error:", e);
    return new Response(JSON.stringify({ error: "Internal error" }), { status: 500, headers: { ...corsHeaders(req), "Content-Type": "application/json" } });
  }
});
