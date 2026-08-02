// Deno Edge Function: set-role
// Securely set the authenticated user's role to alumni|student|employer
// Requires env: SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY
// Exposed at: /functions/v1/set-role

import { serve } from "https://deno.land/std@0.224.0/http/server.ts";
import { createClient } from "https://esm.sh/@supabase/supabase-js@2.110.1";
import { corsHeaders, addCorsHeaders } from "../_shared/cors.ts";
import { checkRateLimit } from "../_shared/rateLimit.ts";
import { validateRequest } from "../_shared/requestValidation.ts";
import { safeErrorMessage } from "../_shared/responseHelpers.ts";
const SUPABASE_URL = Deno.env.get("SUPABASE_URL");
const SERVICE_ROLE_KEY = Deno.env.get("SUPABASE_SERVICE_ROLE_KEY");
const SUPABASE_ANON_KEY = Deno.env.get("SUPABASE_ANON_KEY");

if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !SUPABASE_ANON_KEY) {
  console.error("set-role: Missing SUPABASE_URL, SUPABASE_SERVICE_ROLE_KEY, or SUPABASE_ANON_KEY env vars");
}

const ALLOWED_ROLES = new Set(["alumni", "student", "employer"]);

serve(async (req) => {
  try {
    // CORS preflight: respond 200 OK with CORS headers
    if (req.method === "OPTIONS") {
      return new Response("ok", { headers: corsHeaders(req) });
    }

    // P1-SEC: Validate Content-Type and body size
    const validationError = validateRequest(req);
    if (validationError) return validationError;

    // Fail fast if env vars are missing
    if (!SUPABASE_URL || !SERVICE_ROLE_KEY || !SUPABASE_ANON_KEY) {
      return new Response(JSON.stringify({ error: "Server misconfigured" }), {
        status: 500,
        headers: { ...corsHeaders(req), "Content-Type": "application/json" },
      });
    }

    if (req.method !== "POST") {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: "Method not allowed" }), {
          status: 405,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    // Validate Authorization header (user JWT)
    const authHeader = req.headers.get("Authorization") || req.headers.get("authorization");
    if (!authHeader || !authHeader.toLowerCase().startsWith("bearer ")) {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: "Missing or invalid Authorization header" }), {
          status: 401,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    // Verify the calling user via a JWT-carrying user-scoped client.
    const supabaseUser = createClient(
      SUPABASE_URL,
      SUPABASE_ANON_KEY,
      { db: { schema: 'public' }, auth: { persistSession: false }, global: { headers: { Authorization: authHeader } } }
    );
    const { data: userData, error: userErr } = await supabaseUser.auth.getUser();
    if (userErr || !userData?.user?.id) {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: "Unauthorized" }), {
          status: 401,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    // Validate body
    let body: any = null;
    try {
      body = await req.json();
    } catch (_) {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: "Invalid JSON body" }), {
          status: 400,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    const role = (body?.role || "").toString().trim();
    if (!ALLOWED_ROLES.has(role)) {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: "Invalid role" }), {
          status: 400,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    const userId = userData.user.id;

    // Rate limit: 5 role changes per user per minute
    const limit = await checkRateLimit('set-role', userId, 5);
    if (!limit.allowed) {
      return addCorsHeaders(
        new Response(JSON.stringify({ error: 'Rate limit exceeded. Please try again in a moment.' }), {
          status: 429,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    // Self-service role selection: the allowed role set is restricted above and
    // the canonical set_own_role RPC in the forge schema enforces tenant_role assignment.
    // Call secure RPC using a service-role client that forwards the user's JWT so
    // that auth.uid() is populated inside the SECURITY DEFINER function.
    const supabaseRpc = createClient(
      SUPABASE_URL!,
      SERVICE_ROLE_KEY!,
      {
        db: { schema: 'public' },
        auth: { persistSession: false },
        global: { headers: { Authorization: authHeader } },
      },
    );
    const { error: rpcErr } = await supabaseRpc.rpc("set_own_role", {
      p_new_role: role,
    });

    if (rpcErr) {
      console.error("set-role rpc error:", rpcErr);
      const status = rpcErr?.code === "42501" || rpcErr?.code === "P0001" ? 403 : 400;
      // P1-SEC: Use safe error message to avoid leaking internal Postgres details
      return addCorsHeaders(
        new Response(JSON.stringify({ error: safeErrorMessage(rpcErr, "set-role") || "Failed to set role" }), {
          status,
          headers: { "Content-Type": "application/json" },
        }),
      );
    }

    // P1-SEC (VULN-011): Audit log the successful role change using the service_role client.
    // Errors are logged but do NOT block the operation — the role change already succeeded.
    const supabaseAudit = createClient(
      SUPABASE_URL!,
      SERVICE_ROLE_KEY!,
      { db: { schema: 'public' }, auth: { persistSession: false } },
    );
    const auditMetadata = {
      user_id: userId,
      previous_role: null, // previous role not available in this context
      new_role: role,
      timestamp: new Date().toISOString(),
    };
    const { error: adminActionErr } = await supabaseAudit.from('admin_actions').insert({
      admin_id: userId,
      action_type: 'role_change',
      target_type: 'user_role',
      target_id: userId,
      description: `User self-selected role: ${role}`,
      metadata: auditMetadata,
    });
    if (adminActionErr) {
      console.error("set-role: Failed to insert admin_actions audit log:", adminActionErr);
    }

    const { error: securityEventErr } = await supabaseAudit.from('security_events').insert({
      event_type: 'role_change',
      user_id: userId,
      severity: 'info',
      description: `User self-selected role: ${role}`,
      metadata: auditMetadata,
    });
    if (securityEventErr) {
      console.error("set-role: Failed to insert security_events audit log:", securityEventErr);
    }

    return addCorsHeaders(
      new Response(JSON.stringify({ success: true }), {
        status: 200,
        headers: { "Content-Type": "application/json" },
      }),
    );
  } catch (e) {
    console.error("set-role unexpected error:", e);
    return addCorsHeaders(
      new Response(JSON.stringify({ error: "Internal error" }), {
        status: 500,
        headers: { "Content-Type": "application/json" },
      }),
    );
  }
});
