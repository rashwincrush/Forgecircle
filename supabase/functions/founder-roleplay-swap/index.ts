/**
 * founder-roleplay-swap/index.ts
 *
 * Secure server-side persona swap for the Founder QA Cockpit.
 *
 * SECURITY:
 * - Verifies the caller has the platform.roleplay.swap canonical permission server-side
 * - Uses the service-role key (never shipped to client) to mint a session
 *   for the target test persona via the Auth Admin API
 * - Returns only the resulting access_token + refresh_token to the caller
 * - No passwords are ever sent to the client
 *
 * This closes the P0 vulnerability where the test password was compiled
 * into the public JS bundle (REACT_APP_FOUNDER_TEST_PASSWORD fallback).
 *
 * ENDPOINTS:
 *   POST /founder-roleplay-swap
 *     body: { action: 'start', persona_email: string }
 *     → returns { access_token, refresh_token, user_id, role }
 *
 *   POST /founder-roleplay-swap
 *     body: { action: 'exit', original_access_token: string, original_refresh_token: string }
 *     → returns { access_token, refresh_token } (restored original session)
 */

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { corsHeaders, handleOptionsRequest } from "../_shared/cors.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { getAppContext, hasPermission, PERMISSIONS } from "../_shared/canonicalAuth.ts";

const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY");
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");

if (!SUPABASE_URL || !SUPABASE_ANON_KEY || !SERVICE_ROLE_KEY) {
  console.error("Missing SUPABASE_URL, SUPABASE_ANON_KEY or SUPABASE_SERVICE_ROLE_KEY for founder-roleplay-swap");
}

const supabaseAdmin = createClient(SUPABASE_URL!, SERVICE_ROLE_KEY!, {
  db: { schema: 'public' },
  auth: { persistSession: false, autoRefreshToken: false },
});

// Allowed test persona emails — must match personas.config.js
// NOTE: @forgecircle.dev test accounts were deleted on 2026-07-13.
// This allowlist is intentionally empty. Re-populate when test accounts
// are re-seeded and personas.config.js is updated.
const ALLOWED_PERSONA_EMAILS: string[] = [];

serve(async (req) => {
  // Handle CORS preflight
  if (req.method === "OPTIONS") {
    return handleOptionsRequest(req);
  }

  if (req.method !== "POST") {
    return new Response(JSON.stringify({ error: "Method not allowed" }), {
      status: 405,
      headers: { "Content-Type": "application/json", ...corsHeaders(req) },
    });
  }

  try {
    // ── 1. Verify caller has platform.roleplay.swap permission ─────────
    const authHeader = req.headers.get("authorization") || req.headers.get("Authorization");
    if (!authHeader || !authHeader.startsWith("Bearer ")) {
      return new Response(JSON.stringify({ error: "Unauthorized: missing bearer token" }), {
        status: 401,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });
    }

    const userClient = createClient(SUPABASE_URL!, SUPABASE_ANON_KEY!, {
      db: { schema: 'public' },
      auth: { persistSession: false, autoRefreshToken: false },
      global: { headers: { Authorization: authHeader } },
    });

    const { data: { user: callerUser }, error: authError } = await userClient.auth.getUser();
    if (authError || !callerUser) {
      return new Response(JSON.stringify({ error: "Unauthorized: invalid token" }), {
        status: 401,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });
    }

    const ctx = await getAppContext(userClient);
    if (!hasPermission(ctx, PERMISSIONS.platform.roleplaySwap)) {
      return new Response(JSON.stringify({ error: "Forbidden: platform.roleplay.swap permission required" }), {
        status: 403,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });
    }

    // Rate limit: 10 swaps per super_admin per minute
    const limit = await checkRateLimit('founder-roleplay-swap', callerUser.id, 10);
    if (!limit.allowed) {
      return new Response(JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }), {
        status: 429,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });
    }

    // ── 2. Parse request body ────────────────────────────────────────
    const body = await req.json();
    const { action } = body;

    if (action === "start") {
      // ── START ROLEPLAY: mint session for target persona ───────────
      const { persona_email } = body;

      if (!persona_email || typeof persona_email !== "string") {
        return new Response(JSON.stringify({ error: "persona_email is required" }), {
          status: 400,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Validate email is in the allow-list
      if (!ALLOWED_PERSONA_EMAILS.includes(persona_email)) {
        return new Response(JSON.stringify({ error: "Unknown persona email" }), {
          status: 400,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Find the target user by email
      const { data: listData, error: listError } = await supabaseAdmin.auth.admin.listUsers({
        page: 1,
        perPage: 1000,
      });

      if (listError) {
        return new Response(JSON.stringify({ error: "Failed to query users" }), {
          status: 500,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      const targetUser = (listData?.users || []).find((u) => u.email === persona_email);
      if (!targetUser) {
        return new Response(JSON.stringify({ error: "Persona account not found. Run the seeder script." }), {
          status: 404,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Get the target user's identity and canonical tenant role.
      const { data: targetProfile } = await supabaseAdmin
        .from("profiles")
        .select("full_name, lifecycle_status")
        .eq("id", targetUser.id)
        .single();
      const { data: targetMembership } = await supabaseAdmin
        .from("tenant_memberships")
        .select("tenant_role")
        .eq("user_id", targetUser.id)
        .eq("is_active", true)
        .order("is_default", { ascending: false })
        .limit(1)
        .maybeSingle();
      const targetRole = targetMembership?.tenant_role || "unknown";

      // Generate a new access token for the target user using Admin API
      // We use generateLink with 'magiclink' type to get a token URL, then extract the token
      // Actually, the cleanest approach: use admin.updateUserById to set a known password,
      // then signInWithPassword. But that's circular.
      //
      // Best approach: Use supabaseAdmin.auth.admin.generateLink() to create a one-time
      // magic link, then exchange the token for a session.
      const { data: linkData, error: linkError } = await supabaseAdmin.auth.admin.generateLink({
        type: "magiclink",
        email: persona_email,
      });

      if (linkError || !linkData) {
        console.error("generateLink error:", linkError);
        return new Response(JSON.stringify({ error: "Failed to generate session for persona" }), {
          status: 500,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Extract the hashed_token from the properties
      const hashedToken = linkData.properties?.hashed_token;
      if (!hashedToken) {
        return new Response(JSON.stringify({ error: "Failed to extract token from link" }), {
          status: 500,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Exchange the OTP token for a session
      const { data: verifyData, error: verifyError } = await supabaseAdmin.auth.verifyOtp({
        type: "magiclink",
        token_hash: hashedToken,
      });

      if (verifyError || !verifyData.session) {
        console.error("verifyOtp error:", verifyError);
        return new Response(JSON.stringify({ error: "Failed to create session for persona" }), {
          status: 500,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Log the roleplay action to admin_actions
      await supabaseAdmin.from("admin_actions").insert({
        admin_id: callerUser.id,
        action_type: "roleplay_start",
        target_type: "persona",
        target_id: targetUser.id,
        description: `Super admin started roleplay as ${persona_email} (${targetRole})`,
        metadata: {
          persona_email,
          persona_role: targetRole,
          persona_lifecycle_status: targetProfile?.lifecycle_status,
        },
      });

      return new Response(JSON.stringify({
        access_token: verifyData.session.access_token,
        refresh_token: verifyData.session.refresh_token,
        user_id: targetUser.id,
        role: targetRole || null,
        full_name: targetProfile?.full_name || null,
      }), {
        status: 200,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });

    } else if (action === "exit") {
      // ── EXIT ROLEPLAY: restore original session ───────────────────
      const { original_access_token, original_refresh_token } = body;

      if (!original_access_token || !original_refresh_token) {
        return new Response(JSON.stringify({ error: "original_access_token and original_refresh_token are required" }), {
          status: 400,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Verify the original tokens are valid and belong to a user with roleplay swap permission
      const originalUserClient = createClient(SUPABASE_URL!, SUPABASE_ANON_KEY!, {
        db: { schema: 'public' },
        auth: { persistSession: false, autoRefreshToken: false },
        global: { headers: { Authorization: `Bearer ${original_access_token}` } },
      });

      const { data: { user: originalUser }, error: restoreVerifyError } =
        await originalUserClient.auth.getUser();

      if (restoreVerifyError || !originalUser) {
        return new Response(JSON.stringify({ error: "Invalid original session tokens" }), {
          status: 401,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      const originalCtx = await getAppContext(originalUserClient);
      if (!hasPermission(originalCtx, PERMISSIONS.platform.roleplaySwap)) {
        return new Response(JSON.stringify({ error: "Original session lacks platform.roleplay.swap permission" }), {
          status: 403,
          headers: { "Content-Type": "application/json", ...corsHeaders(req) },
        });
      }

      // Log the exit
      await supabaseAdmin.from("admin_actions").insert({
        admin_id: originalUser.id,
        action_type: "roleplay_exit",
        target_type: "persona",
        target_id: null,
        description: "Super admin exited roleplay and restored original session",
        metadata: {},
      });

      return new Response(JSON.stringify({
        access_token: original_access_token,
        refresh_token: original_refresh_token,
      }), {
        status: 200,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });

    } else {
      return new Response(JSON.stringify({ error: "Invalid action. Use 'start' or 'exit'." }), {
        status: 400,
        headers: { "Content-Type": "application/json", ...corsHeaders(req) },
      });
    }

  } catch (err) {
    console.error("founder-roleplay-swap error:", err);
    return new Response(JSON.stringify({ error: "Internal server error" }), {
      status: 500,
      headers: { "Content-Type": "application/json", ...corsHeaders(req) },
    });
  }
});
