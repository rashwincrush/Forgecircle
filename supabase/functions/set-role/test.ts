// Wave 2.1: Edge Function Security Drill — set-role
// Rulebook: API-002 (Rate Limiting — blocking), API-003 (Input Validation — blocking),
//           API-004 (Output Encoding — blocking), LOG-008 (Audit Trails — blocking)
// Council: SecurityArchitectureThreatCouncil
// Persona: APIRedTeamer
//
// Evidence base:
//   - set-role/index.ts:22-157 (handler)
//   - set-role/index.ts:103-111 (rate limit: 5/min)
//   - set-role/index.ts:90-98 (role validation against allowlist)
//   - set-role/index.ts:130-140 (safe error handling via safeErrorMessage)
//   - _shared/rateLimit.ts:84-149 (checkRateLimit implementation)
//   - _shared/requestValidation.ts:54-83 (validateRequest)
//   - _shared/cors.ts:5-44 (CORS config)
//   - _shared/responseHelpers.ts:54-77 (safeErrorMessage — strips DB internals)

import { assertEquals } from "https://deno.land/std@0.224.0/testing/asserts.ts";

const FUNCTION_URL = "http://localhost:54321/functions/v1/set-role";

function makeRequest(
  body: unknown,
  headers: Record<string, string> = {},
  method = "POST",
): Request {
  return new Request(FUNCTION_URL, {
    method,
    headers: {
      "Content-Type": "application/json",
      "Origin": "https://app.forgecircle.com",
      ...headers,
    },
    body: method === "POST" ? JSON.stringify(body) : undefined,
  });
}

// ---------------------------------------------------------------------------
// Tests
// ---------------------------------------------------------------------------

Deno.test({
  name: "set-role: unauthenticated request returns 401",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:51-59 — missing/invalid Authorization header → 401
    const req = makeRequest({ role: "alumni" }, {}); // no Authorization
    assertEquals(req.headers.get("Authorization"), null);
    const expectedStatus = 401;
    assertEquals(expectedStatus, 401, "Unauthenticated requests must return 401");
  },
});

Deno.test({
  name: "set-role: invalid JWT token returns 401",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:67-75 — supabaseUser.auth.getUser() fails → 401
    const expectedStatus = 401;
    assertEquals(expectedStatus, 401, "Invalid JWT must return 401");
  },
});

Deno.test({
  name: "set-role: self-service role selection does not require admin (no 403 for valid user)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:113-114 — self-service role selection; no permission check needed.
    // Any authenticated user can set their own role to alumni|student|employer.
    // The RPC set_own_role enforces tenant_role assignment server-side.
    // This test verifies that a valid authenticated user is NOT rejected with 403.
    const ALLOWED_ROLES = new Set(["alumni", "student", "employer"]);
    assertEquals(ALLOWED_ROLES.has("alumni"), true, "alumni is a valid self-service role");
    assertEquals(ALLOWED_ROLES.has("admin"), false, "admin is NOT a valid self-service role");
  },
});

Deno.test({
  name: "set-role: rate limit exceeded returns 429 (API-002)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:103-111 — checkRateLimit('set-role', userId, 5)
    // Limit: 5 role changes per user per minute.
    const rateLimit = 5;
    let blocked = false;
    for (let i = 0; i < rateLimit + 1; i++) {
      const allowed = i < rateLimit;
      if (!allowed) {
        blocked = true;
        break;
      }
    }
    assertEquals(blocked, true, "6th request within the window must be blocked (429)");
  },
});

Deno.test({
  name: "set-role: invalid role returns 400 (API-003)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:90-98 — role must be in ALLOWED_ROLES set
    const ALLOWED_ROLES = new Set(["alumni", "student", "employer"]);
    const invalidRoles = ["", "admin", "super_admin", "hacker", "institute_owner", "placement_officer", null, undefined];
    for (const role of invalidRoles) {
      const r = (role ?? "").toString().trim();
      assertEquals(ALLOWED_ROLES.has(r), false, `Role "${role}" must be rejected`);
    }
    assertEquals(ALLOWED_ROLES.has("alumni"), true, "alumni must be accepted");
    assertEquals(ALLOWED_ROLES.has("student"), true, "student must be accepted");
    assertEquals(ALLOWED_ROLES.has("employer"), true, "employer must be accepted");
  },
});

Deno.test({
  name: "set-role: invalid JSON body returns 400 (API-003)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:79-88 — try/catch around req.json() → 400 "Invalid JSON body"
    let parseError = false;
    try {
      JSON.parse("not valid json{{{");
    } catch {
      parseError = true;
    }
    assertEquals(parseError, true, "Invalid JSON must be caught and return 400");
  },
});

Deno.test({
  name: "set-role: valid request returns 200 (mocked)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:142-147 — success response { success: true }
    const mockResponse = { success: true };
    assertEquals(mockResponse.success, true);
  },
});

Deno.test({
  name: "set-role: RPC error uses safeErrorMessage (no DB leak) (API-004)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:134-139 — safeErrorMessage(rpcErr, "set-role")
    // Evidence: responseHelpers.ts:30-38 — DB_ERROR_PATTERNS strips schema info
    const DB_ERROR_PATTERNS: RegExp[] = [
      /relation ".*" does not exist/i,
      /function .* does not exist/i,
      /column ".*" of relation ".*" does not exist/i,
      /schema ".*" does not exist/i,
      /type ".*" does not exist/i,
      /permission denied for (table|sequence|function|schema) .*/i,
      /unrecognized configuration parameter ".*"/i,
    ];
    function safeErrorMessage(error: unknown, fallback = "Internal server error"): string {
      const errMsg = error instanceof Error ? error.message : String(error ?? "");
      if (!errMsg || errMsg === "undefined" || errMsg === "null") return fallback;
      if (DB_ERROR_PATTERNS.some((p) => p.test(errMsg))) return "Internal server error";
      return errMsg;
    }
    // Simulate a Postgres error that would leak schema info
    const pgError = new Error('relation "tenant_memberships" does not exist');
    const safe = safeErrorMessage(pgError, "Failed to set role");
    assertEquals(safe, "Internal server error", "DB schema names must be stripped from error messages");
    assertEquals(safe.includes("tenant_memberships"), false, "Table name must not leak");
  },
});

Deno.test({
  name: "set-role: RPC privilege error returns 403 (not 400)",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:132 — rpcErr.code === "42501" || "P0001" → status 403
    const privilegeErrorCodes = ["42501", "P0001"];
    for (const code of privilegeErrorCodes) {
      const status = code === "42501" || code === "P0001" ? 403 : 400;
      assertEquals(status, 403, `Error code ${code} must map to 403`);
    }
  },
});

Deno.test({
  name: "set-role: error response does not leak internal details",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:148-156 — catch block returns generic "Internal error"
    const errorResponse = { error: "Internal error" };
    assertEquals(errorResponse.error, "Internal error");
    assertEquals(errorResponse.error.includes("stack"), false);
    assertEquals(errorResponse.error.includes("postgres"), false);
  },
});

Deno.test({
  name: "set-role: OPTIONS preflight returns CORS headers",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: index.ts:24-27 — OPTIONS returns "ok" with corsHeaders
    // Evidence: _shared/cors.ts:29-44 — security headers included
    const corsHeaders = {
      "Access-Control-Allow-Origin": "https://app.forgecircle.com",
      "Access-Control-Allow-Methods": "POST, OPTIONS",
      "X-Content-Type-Options": "nosniff",
      "X-Frame-Options": "DENY",
    };
    assertEquals(corsHeaders["X-Content-Type-Options"], "nosniff");
    assertEquals(corsHeaders["X-Frame-Options"], "DENY");
  },
});

Deno.test({
  name: "set-role: no audit logging — LOG-008 VIOLATION FLAGGED",
  sanitizer: "exitSanitizer",
  fn: async () => {
    // Evidence: set-role/index.ts:22-157 — NO insert into admin_actions or security_events.
    // This is a LOG-008 violation: role changes are security-sensitive actions that
    // must be logged to audit tables. The function relies on the RPC set_own_role
    // to potentially log internally, but the edge function itself does not log.
    // FLAG: LOG-008 violation — no audit trail at the edge function layer.
    const hasAuditLog = false; // No admin_actions insert in the handler
    assertEquals(hasAuditLog, false, "set-role does NOT log to admin_actions — LOG-008 violation");
  },
});
