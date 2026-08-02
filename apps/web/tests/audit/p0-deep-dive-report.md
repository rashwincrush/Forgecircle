# P0 Vulnerability Deep Dive Report — Wave 6.2

**Audit Date:** 2026-08-02  
**Wave:** 6.2 — Parallel Audit Sweep (Deep Dive)  
**Council:** SecurityRegulatoryAdversarialCouncil  
**Persona:** ReverseEngineeringOS (reverse engineering existing systems)  
**Method:** Live database queries (MCP `execute_sql`) + source code grep + migration file analysis  

---

## Executive Summary

All 4 P0 vulnerabilities were confirmed against the **live Supabase database** (not just migration files). The root cause for all 4 is the same: **critical migrations from the `20260730_41*` series were never applied to the live database**. The security analysis in Wave 5.x was performed against migration SQL files, not the live DB state, creating a false sense of security for `change_tenant_package` (which was analyzed as if it existed, but doesn't).

### Evidence Summary

| VULN | Live DB Status | Migration File Status | Root Cause |
|------|---------------|---------------------|------------|
| VULN-001 | `change_tenant_package` MISSING from all schemas | Defined in `20260730_408000` + `20260730_410000` | Migration never applied |
| VULN-002 | `set_own_role` exists ONLY in `public_legacy` | Defined for `public` in `20260730_411000` + `20260730_411100` | Migration never applied; schema cutover orphaned it |
| VULN-003 | `assign_tenant_package` EXISTS, NO authz | Defined in `20260730_410000` | Authz check never added to function body |
| VULN-004 | Compound of VULN-001 + VULN-003 | N/A | No secure alternative exists in live DB |

---

## VULN-001: change_tenant_package RPC Missing

### Root Cause

**The migration that creates `change_tenant_package` was never applied to the live database.**

Two migration files define this function with proper authorization:
1. `supabase/migrations/20260730_408000_v1_change_tenant_package.sql` (lines 10-91) — original definition
2. `supabase/migrations/20260730_410000_v1_canonical_packages.sql` (lines 265-384) — recreated definition

Both define the function with:
- `auth.uid()` NULL check (line 28 of `408000`)
- Permission gate: `is_super_admin() OR has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR has_tenant_permission(p_tenant_id, 'tenant.settings.manage')` (lines 32-34)
- No-downgrade guard with `p_force` override (lines 69-74)
- Delegates to `assign_tenant_package` for actual entitlement changes (line 83)

**Live DB verification (MCP `execute_sql`):**
```sql
SELECT n.nspname, p.proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid WHERE p.proname = 'change_tenant_package';
-- Result: [] (EMPTY — function does not exist in ANY schema)
```

**Additional finding — `update_tenant` is also affected:**
The migration `20260730_408000` also rewrites `update_tenant` to call `change_tenant_package` when `p_plan` changes (line 118). Since the migration was never applied, the **live `update_tenant` function** directly updates `tenants.plan` without managing `tenant_entitlements`:

```sql
-- Live update_tenant (from MCP execute_sql):
UPDATE tenants SET
  plan = COALESCE(p_plan, plan),
  ...
WHERE id = p_tenant_id;
-- NOTE: No call to change_tenant_package, no entitlement management
```

The live `update_tenant` has authz (`has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage') OR is_super_admin()`) but only updates the `plan` column on the `tenants` table — it does NOT create or modify `tenant_entitlements` records. This means changing a plan via `update_tenant` updates the tenant record but leaves the actual entitlement records stale.

**Frontend evidence:**
- `grep` for `change_tenant_package` in `apps/web/src/` → **No matches found**
- The frontend does NOT call `change_tenant_package` directly
- The frontend calls `assign_tenant_entitlement` (in `supabase.js:309`) which HAS `require_super_admin()` authz

### Blast Radius

- **Attack vector:** Not directly exploitable (function doesn't exist), but creates the precondition for VULN-004 by eliminating the secure alternative
- **Preconditions:** N/A — the function simply doesn't exist
- **Impact:** No secure RPC exists for changing tenant packages. Forces reliance on the unguarded `assign_tenant_package`. Blocks the package change UI feature. The `update_tenant` function partially works (updates `tenants.plan`) but doesn't manage entitlements, creating data inconsistency.
- **Blast radius:** All tenants (3 tenants, 4 active entitlements in live DB). Any admin attempting to change a tenant's package has no secure path.
- **Detectability:** Would be detected by `test_rpc_behavior.sql` (26/28 RPCs). Would NOT be detected in production logs since the function is never called (it doesn't exist).
- **Reversibility:** N/A — creating the function is additive, no damage to reverse.

---

## VULN-002: set_own_role RPC Missing from public Schema

### Root Cause

**The `set_own_role` function exists ONLY in the `public_legacy` schema, not in the `public` schema.** The edge function calls it via `db: { schema: 'public' }`, so it will fail with PGRST202.

**Live DB verification (MCP `execute_sql`):**
```sql
SELECT n.nspname, p.proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid WHERE p.proname = 'set_own_role';
-- Result: [{"nspname":"public_legacy","proname":"set_own_role"}]
-- ONLY in public_legacy, NOT in public
```

The schema cutover (documented in AGENTS.md, 2026-07-27 → 2026-07-28) renamed `forge` → `public` and `public` → `public_legacy`. The `set_own_role` function was left behind in `public_legacy` and never migrated to the new `public` schema.

**Migration files that SHOULD have created it in `public`:**
1. `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql` (line 5126) — `CREATE FUNCTION public.set_own_role`
2. `supabase/migrations/20260730_411000_v1_eliminate_deprecated_tenant_roles.sql` (line 108) — `CREATE OR REPLACE FUNCTION public.set_own_role`
3. `supabase/migrations/20260730_411100_v1_canonical_tenant_role_enum.sql` (line 139) — `CREATE OR REPLACE FUNCTION public.set_own_role`

None of these migrations were applied to the live database.

**The `public_legacy.set_own_role` function definition (from MCP `execute_sql`):**
```sql
CREATE OR REPLACE FUNCTION public_legacy.set_own_role(p_new_role text)
RETURNS void LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE v_user_id uuid; v_current_role text; v_onboarding_completed timestamptz;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  -- Only allow role changes during onboarding
  SELECT p.role::text, p.onboarding_completed_at INTO v_current_role, v_onboarding_completed
  FROM public.profiles p WHERE p.id = v_user_id;
  IF v_onboarding_completed IS NOT NULL THEN
    RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.';
  END IF;
  -- Validate role allowlist
  IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN
    RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.';
  END IF;
  UPDATE public.profiles SET role = p_new_role, updated_at = now() WHERE id = v_user_id;
END;
$function$;
```

This function has proper authz: `auth.uid()` check, onboarding-only restriction, role allowlist. But it's in the wrong schema.

**Grants on `public_legacy.set_own_role` (from MCP `execute_sql`):**
```
grantee: service_role, privilege_type: EXECUTE
grantee: postgres, privilege_type: EXECUTE
```
Only `service_role` and `postgres` have EXECUTE — NOT `authenticated` or `anon`. Even if the edge function could find it, regular users couldn't call it through PostgREST. But the edge function uses a service-role client, so grants aren't the issue — the schema mismatch is.

**Edge function call site (`supabase/functions/set-role/index.ts:117-128`):**
```typescript
const supabaseRpc = createClient(
  SUPABASE_URL!, SERVICE_ROLE_KEY!,
  { db: { schema: 'public' }, ... },  // ← looks in 'public' schema
);
const { error: rpcErr } = await supabaseRpc.rpc("set_own_role", {
  p_new_role: role,
});
```

The client specifies `schema: 'public'` but the function is in `public_legacy`. PostgREST resolves functions based on the schema in the client config. Result: **PGRST202 "Could not find the function in the schema cache"**.

**Frontend call chain:**
- `OnboardingWizard.jsx:159-161` → calls `setOnboardingRole(data.selectedRole)` 
- This invokes the `set-role` edge function at `/functions/v1/set-role`
- The edge function calls `set_own_role` RPC → PGRST202 error
- The onboarding wizard catches the error and continues (line 165-167: "Don't block onboarding — continue with the existing DB role")
- **Impact:** Users cannot change their role during onboarding. The role they signed up with is the role they keep.

**Additional finding — `profiles` table still has legacy columns:**
```sql
SELECT column_name, data_type FROM information_schema.columns 
WHERE table_schema = 'public' AND table_name = 'profiles' 
AND column_name IN ('role', 'is_admin', 'onboarding_completed_at');
-- Result: is_admin (boolean), onboarding_completed_at (timestamptz), role (text)
```
The `profiles` table still has `is_admin` (boolean) — this violates the `legacy_profile_authz_columns` health check (expected: 0). The `public_legacy.set_own_role` function references `public.profiles.role` which still exists, so the function body would work if it were in the right schema.

### Blast Radius

- **Attack vector:** Not directly exploitable as a security vulnerability — this is a broken contract that causes a runtime error. However, the broken role-setting path may force users into incorrect roles, which could grant or deny incorrect permissions.
- **Preconditions:** User must be in onboarding and attempt to select a different role than their initial assignment.
- **Impact:** Role self-service is completely broken. Users cannot change their role during onboarding. The error is silently swallowed by the frontend (OnboardingWizard.jsx:165-167), so users may not realize their role wasn't changed. This could lead to users having incorrect roles (e.g., an employer stuck as a student), which affects their access to features and tenant permissions.
- **Blast radius:** All new users going through onboarding who attempt to change their role. Potentially all future users if not fixed.
- **Detectability:** The edge function logs the error to console (`console.error("set-role rpc error:", rpcErr)` at line 131). The frontend logs a warning (`logger.warn('Role update during onboarding step 1 failed:', err)` at line 165). But the user experience silently continues. Would show in edge function logs if checked.
- **Reversibility:** Fully reversible — creating the function in `public` schema is additive. Existing roles are not corrupted (they just can't be changed via this path).

---

## VULN-003: assign_tenant_package No Authz

### Root Cause

**The `assign_tenant_package` function is a SECURITY DEFINER function with NO authorization check — no `auth.uid()` check, no `has_platform_permission_for_user` check, no `is_super_admin()` check.** Any authenticated user can call it to assign any package to any tenant.

**Live DB verification (MCP `execute_sql`):**
```sql
SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid 
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package';
-- Result: Function exists, SECURITY DEFINER, NO authz check in body
```

**Full function signature:**
```sql
CREATE OR REPLACE FUNCTION public.assign_tenant_package(
  p_tenant_id uuid,           -- ANY tenant UUID (no ownership check)
  p_package_key text DEFAULT 'alumni_connect',  -- ANY package key
  p_addon_keys text[] DEFAULT '{}',
  p_billing_cycle text DEFAULT 'monthly',
  p_configured_by uuid DEFAULT NULL  -- defaults to NULL — no audit trail
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER SET search_path TO 'public', 'pg_temp'
```

**What the function does (no authz anywhere):**
1. Validates `p_billing_cycle` is 'monthly' or 'annual' (line 181-183)
2. Validates `p_package_key` exists in `packages` table (lines 190-195)
3. **UPDATE** `tenant_entitlements` — cancels all existing base entitlements for the target tenant (lines 198-204)
4. **INSERT** into `tenant_entitlements` — creates new base entitlement (lines 206-216)
5. For `complete_campus` package, auto-includes all default addons (lines 186-194)
6. **INSERT** into `tenant_entitlements` for each addon (lines 228-263)
7. Calls `refresh_tenant_seat_pool(p_tenant_id)` — updates `tenant_seat_pools` table

**Tables written to:**
- `public.tenant_entitlements` (UPDATE + INSERT) — bypasses RLS (SECURITY DEFINER)
- `public.tenant_seat_pools` (via `refresh_tenant_seat_pool`) — bypasses RLS (SECURITY DEFINER)

**Grants (MCP `execute_sql` on `information_schema.routine_privileges`):**
```
grantee: anon          → EXECUTE
grantee: authenticated → EXECUTE
grantee: service_role  → EXECUTE
grantee: postgres      → EXECUTE
```

**RLS on `tenant_entitlements` is BYPASSED:**
The function is SECURITY DEFINER, meaning it runs with the privileges of the function owner (postgres), not the caller. RLS policies on `tenant_entitlements` (which include `has_platform_permission('platform.entitlements.manage')` checks) are completely bypassed. The RLS policies exist but provide NO defense against this function.

**No audit logging:**
The function does NOT insert into `audit_events`, `admin_actions`, `role_assignment_log`, or any audit table. The `p_configured_by` parameter defaults to NULL, so even the `configured_by` column in `tenant_entitlements` will be NULL if the attacker doesn't set it — leaving no trace of who made the change.

**Contrast with `assign_tenant_entitlement` (the SECURE alternative):**
```sql
CREATE OR REPLACE FUNCTION public.assign_tenant_entitlement(...)
-- Has: PERFORM require_super_admin(); at the top
-- Has: auth.uid() used for configured_by field
-- Frontend calls THIS function (supabase.js:309)
```

The frontend uses the secure path (`assign_tenant_entitlement`), but the insecure path (`assign_tenant_package`) is still exposed and callable via PostgREST by any authenticated user.

**Frontend evidence:**
- `grep` for `assign_tenant_package` in `apps/web/src/` → **No matches found**
- The frontend does NOT call `assign_tenant_package` — it calls `assign_tenant_entitlement` instead
- But the RPC is still callable via PostgREST REST API: `POST /rest/v1/rpc/assign_tenant_package`

### Blast Radius

- **Attack vector:** Any authenticated user calls `POST /rest/v1/rpc/assign_tenant_package` with `{"p_tenant_id": "<any-tenant-uuid>", "p_package_key": "complete_campus"}`. The function executes as SECURITY DEFINER (postgres), bypassing all RLS. The target tenant is immediately upgraded to the requested package with all addons.
- **Preconditions:** Attacker must be authenticated (have a valid JWT). No platform-level or tenant-level permission is required. Any role (student, alumni, employer, even a newly registered user) can exploit this.
- **Impact:** Complete bypass of the billing/entitlement system. An attacker can:
  - Upgrade ANY tenant to the highest tier (`complete_campus`) with all addons
  - Set billing cycle to 'annual' (extending the entitlement for a year)
  - Cancel any tenant's existing entitlements (the UPDATE at lines 198-204 sets `status = 'cancelled'` on all active base entitlements)
  - Affect seat pool calculations (via `refresh_tenant_seat_pool`)
  - Leave NO audit trail (`p_configured_by` defaults to NULL, no audit table inserts)
- **Blast radius:** ALL tenants (3 tenants, 4 active entitlements in live DB). Any authenticated user can modify any tenant's package. In production with N tenants, blast radius = N tenants × all their users.
- **Detectability:** VERY LOW. No audit logging in the function. No `audit_events` insert. No `admin_actions` insert. `configured_by` defaults to NULL. The only trace would be in the `tenant_entitlements` table itself (new rows with `source = 'package_assignment'` and `configured_by = NULL`). PostgREST access logs would show the RPC call but may not be monitored.
- **Reversibility:** PARTIALLY reversible. The previous entitlements are cancelled (not deleted), so they can be reactivated. But the new unauthorized entitlements would need to be manually identified and cancelled. Seat pool changes would need to be recalculated. In a production system with billing integration, financial records may need correction.

---

## VULN-004: Compound Privilege Escalation

### Root Cause

**The sole package mutation path in the live database is unguarded.** This is a compound of VULN-001 (no secure alternative) + VULN-003 (no authz on existing function).

**Live DB state of all package-mutation paths:**

| Function | Exists in `public`? | Has Authz? | Manages Entitlements? | Callable by authenticated? |
|----------|---------------------|-----------|----------------------|---------------------------|
| `assign_tenant_package` | YES | **NO** | YES (full: base + addons + seat pool) | **YES** |
| `assign_tenant_entitlement` | YES | YES (`require_super_admin()`) | YES (single entitlement) | YES (but authz blocks) |
| `change_tenant_package` | **NO** | N/A | N/A | N/A |
| `update_tenant` | YES | YES (`has_platform_permission` + `is_super_admin`) | **NO** (only updates `tenants.plan` column) | YES (but authz blocks) |

**The attack surface is worse than either gap alone:**
1. `change_tenant_package` doesn't exist (VULN-001) — the intended secure RPC was never created
2. `assign_tenant_package` has no authz (VULN-003) — the only full-featured package mutation RPC is unguarded
3. `assign_tenant_entitlement` exists and is secure, but it only creates individual entitlements — it doesn't cancel existing ones or manage addons or seat pools
4. `update_tenant` has authz but only updates the `tenants.plan` column — it doesn't manage `tenant_entitlements` at all

**The compound effect:** An attacker doesn't need to find an alternative — `assign_tenant_package` IS the only path that fully manages package changes (cancel old + create new + addons + seat pool). And it's completely unguarded.

**The taint-paths analysis false sense of security:**
The Wave 5.x taint-paths analysis (`taint-paths.md:157-176`) analyzed `change_tenant_package` as if it existed in the live database, noting it has proper authz (`auth.uid()` check, `is_super_admin() OR has_platform_permission_for_user` gate). But the function was analyzed from the **migration file** (`20260730_410000_v1_canonical_packages.sql:266-384`), not the live database. The security analysis assumed the function exists and is secure, when in reality it doesn't exist at all.

### Blast Radius

- **Attack vector:** Same as VULN-003 — any authenticated user calls `assign_tenant_package` via PostgREST. No secure alternative exists to route traffic through instead.
- **Preconditions:** Authentication only. No special role or permission required.
- **Impact:** Complete billing/entitlement bypass with no secure alternative available. The system has no way to enforce that only authorized users can change packages — the only full-featured function for this purpose is unguarded.
- **Blast radius:** ALL tenants and ALL users. Every authenticated user is a potential attacker. Every tenant's package can be modified.
- **Detectability:** VERY LOW (same as VULN-003 — no audit logging). The compound nature makes it harder to detect because there's no "expected" secure path to compare against — monitoring can't flag "unauthorized package change" when there's no authorized path to compare to.
- **Reversibility:** PARTIALLY reversible (same as VULN-003). The compound nature makes reversal harder because there's no secure function to "fix" the changes — you'd need to create `change_tenant_package` first, then use it to reverse the unauthorized changes.

---

## Exploit Scenarios

### Scenario 1: Tenant Package Escalation (VULN-003 + VULN-004)

**Preconditions:** Attacker has any authenticated account (student, alumni, employer — any role).

**Steps:**
1. Attacker registers an account and authenticates (gets a valid JWT)
2. Attacker discovers any tenant's UUID (visible in URLs, API responses, or by calling `get_tenants_list` if accessible)
3. Attacker calls `POST /rest/v1/rpc/assign_tenant_package` with:
   ```json
   {
     "p_tenant_id": "<target-tenant-uuid>",
     "p_package_key": "complete_campus",
     "p_billing_cycle": "annual"
   }
   ```
4. The function executes as SECURITY DEFINER (postgres), bypassing all RLS
5. All existing base entitlements for the target tenant are cancelled
6. New `complete_campus` entitlement is created with annual billing (expires in 1 year)
7. All default addons are automatically included
8. `refresh_tenant_seat_pool` updates the seat pool to the new package's limits
9. No audit trail is left (`configured_by` = NULL, no audit table inserts)

**Result:** The target tenant is upgraded to the highest tier with all features, bypassing billing. The attacker leaves no trace.

### Scenario 2: Tenant Entitlement Destruction (VULN-003)

**Preconditions:** Attacker has any authenticated account.

**Steps:**
1. Attacker authenticates
2. Attacker calls `POST /rest/v1/rpc/assign_tenant_package` with:
   ```json
   {
     "p_tenant_id": "<target-tenant-uuid>",
     "p_package_key": "alumni_connect",
     "p_billing_cycle": "monthly"
   }
   ```
3. The function cancels ALL existing active base entitlements for the target tenant (lines 198-204: `SET status = 'cancelled', is_active = false`)
4. A new `alumni_connect` (lowest tier) entitlement is created
5. The tenant is downgraded from their paid package to the free tier

**Result:** A malicious user can downgrade any tenant's package, destroying their paid entitlements. This is a denial-of-service attack on the billing system.

### Scenario 3: Onboarding Role Lock-In (VULN-002)

**Preconditions:** New user going through onboarding who wants to select a different role.

**Steps:**
1. User registers as "student" (default role)
2. User enters onboarding wizard
3. User selects "employer" as their role (step 1)
4. `OnboardingWizard.jsx:161` calls `setOnboardingRole("employer")`
5. This invokes the `set-role` edge function
6. Edge function calls `supabaseRpc.rpc("set_own_role", { p_new_role: "employer" })` with `schema: 'public'`
7. PostgREST returns PGRST202 — function not found in `public` schema
8. Edge function returns error to frontend
9. `OnboardingWizard.jsx:165` catches the error and logs a warning
10. Onboarding continues with the original "student" role

**Result:** User is locked into their initial role. An employer who signed up as a student remains a student, affecting their access to employer features and tenant permissions.

### Scenario 4: Silent Plan Update Without Entitlement Sync (VULN-001 side effect)

**Preconditions:** Platform admin attempts to change a tenant's plan.

**Steps:**
1. Admin calls `update_tenant` with `p_plan = "complete_campus"`
2. The live `update_tenant` function has authz (passes the check)
3. It updates `tenants.plan = 'complete_campus'` directly
4. But it does NOT call `change_tenant_package` (the migration was never applied)
5. No `tenant_entitlements` records are created or modified
6. The tenant's `plan` column says "complete_campus" but their actual entitlements remain unchanged

**Result:** Data inconsistency between `tenants.plan` and `tenant_entitlements`. The UI may show the new plan, but feature access is still governed by the old entitlements. This is a silent data corruption issue.

---

## Remediation Priority

### 1. Fix VULN-003 FIRST (blocks the active attack vector) — Effort: S (4 hours)

**Why first:** This is the only actively exploitable vulnerability. VULN-001, VULN-002, and VULN-004 are either missing functions (not exploitable) or compound dependencies. VULN-003 is the direct attack vector — any authenticated user can exploit it RIGHT NOW.

**Action:** Add authorization check to `assign_tenant_package`:
```sql
CREATE OR REPLACE FUNCTION public.assign_tenant_package(...)
-- Add at the top of the function body:
IF auth.uid() IS NULL THEN
  RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
END IF;
IF NOT (public.is_super_admin() OR public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')) THEN
  RAISE EXCEPTION 'Permission denied: only platform admins can assign packages' USING ERRCODE = '42501';
END IF;
-- Also add audit logging:
INSERT INTO public.audit_events (event_type, actor_uid, target_tenant_id, details)
VALUES ('package_assigned', auth.uid(), p_tenant_id, jsonb_build_object('package_key', p_package_key, 'billing_cycle', p_billing_cycle));
```

**Verify:** `test_privilege_escalation.sql`, `test_business_logic_abuse.sql`, `db_health_check.sql`

### 2. Fix VULN-001 SECOND (provides secure alternative) — Effort: M (12 hours)

**Why second:** Once the attack vector is blocked, create the secure RPC that the system was designed to have. This also fixes the `update_tenant` → `change_tenant_package` wiring.

**Action:** Apply the migration from `20260730_408000_v1_change_tenant_package.sql` (or create a new migration) to:
1. Create `change_tenant_package` with authz, validation, no-downgrade guard, and audit logging
2. Re-wire `update_tenant` to call `change_tenant_package` when `p_plan` changes
3. Add audit logging (INSERT into `audit_events` and `admin_actions`)

**Verify:** `test_rpc_behavior.sql` (28/28 RPCs), `04-package-change.spec.ts`, `db_health_check.sql`

### 3. Fix VULN-002 THIRD (restores edge function) — Effort: M (12 hours)

**Why third:** This is a broken contract (not a direct security exploit), but it affects all new users going through onboarding. Fix after the security-critical items.

**Action:** Apply the migration from `20260730_411100_v1_canonical_tenant_role_enum.sql` (or create a new migration) to:
1. Create `set_own_role(p_new_role text)` in `public` schema with authz, onboarding-only check, role allowlist, self-escalation prevention, and audit logging
2. Grant EXECUTE to `authenticated` and `service_role` (and `anon` for PostgREST schema cache)
3. Update the `set-role` edge function if needed (it already uses `schema: 'public'`)

**Verify:** `test_rpc_behavior.sql` (28/28 RPCs), `set-role/index.ts`, `set-role/test.ts`, `db_health_check.sql`

### 4. VULN-004 AUTO-RESOLVES when VULN-001 + VULN-003 are fixed

**Why last:** VULN-004 is a compound of VULN-001 + VULN-003. Once both are fixed:
- `assign_tenant_package` has authz (VULN-003 fixed) — the attack vector is closed
- `change_tenant_package` exists with authz (VULN-001 fixed) — the secure alternative is available
- The frontend should be routed through `change_tenant_package` for all package changes
- `assign_tenant_package` should be restricted to initial provisioning only

**Additional action:** Deprecate direct `assign_tenant_package` calls from the frontend (none exist currently, but prevent future use). Route all package changes through `change_tenant_package`.

**Verify:** `test_privilege_escalation.sql` (compound escalation tests), full E2E suite

---

## Evidence Index

| Finding | Evidence Source | Method |
|---------|----------------|--------|
| `assign_tenant_package` exists, no authz | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| `assign_tenant_package` grants: anon+authenticated+service_role+postgres | MCP `execute_sql`: `information_schema.routine_privileges` | Live DB query |
| `change_tenant_package` missing from all schemas | MCP `execute_sql`: `pg_proc` JOIN `pg_namespace` | Live DB query |
| `change_tenant_package` defined in migration files | `supabase/migrations/20260730_408000_v1_change_tenant_package.sql:10-91` | File read |
| `change_tenant_package` defined in canonical migration | `supabase/migrations/20260730_410000_v1_canonical_packages.sql:265-384` | Grep |
| `set_own_role` exists only in `public_legacy` | MCP `execute_sql`: `pg_proc` JOIN `pg_namespace` | Live DB query |
| `set_own_role` migration files for `public` schema | `supabase/migrations/20260730_411100_v1_canonical_tenant_role_enum.sql:139`, `20260730_411000:108`, `20260728000000:5126` | Grep |
| `set_own_role` grants: service_role+postgres only | MCP `execute_sql`: `information_schema.routine_privileges` | Live DB query |
| Edge function calls `set_own_role` with `schema: 'public'` | `supabase/functions/set-role/index.ts:121,126` | File read |
| Onboarding wizard calls `setOnboardingRole` | `apps/web/src/components/Onboarding/OnboardingWizard.jsx:159-167` | File read |
| `assign_tenant_entitlement` has `require_super_admin()` | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| Frontend calls `assign_tenant_entitlement` (not `assign_tenant_package`) | `apps/web/src/utils/supabase.js:309` | Grep |
| Frontend does NOT call `assign_tenant_package` | `grep assign_tenant_package apps/web/src/` → No matches | Grep |
| Frontend does NOT call `change_tenant_package` | `grep change_tenant_package apps/web/src/` → No matches | Grep |
| Live `update_tenant` does NOT call `change_tenant_package` | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| `has_platform_permission_for_user` exists and works | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| `require_super_admin` exists and works | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| `is_super_admin` exists (2 overloads) | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |
| RLS on `tenant_entitlements` bypassed by SD functions | MCP `execute_sql`: `pg_policies` | Live DB query |
| `profiles` table still has `role`, `is_admin`, `onboarding_completed_at` | MCP `execute_sql`: `information_schema.columns` | Live DB query |
| 3 tenants, 4 active entitlements in live DB | MCP `execute_sql`: `SELECT count(*)` | Live DB query |
| Taint-paths analysis done against migration file, not live DB | `apps/web/tests/audit/taint-paths.md:157-159` | File read |
| `refresh_tenant_seat_pool` writes to `tenant_seat_pools` | MCP `execute_sql`: `pg_get_functiondef` | Live DB query |

---

## Methodology Notes

1. **All function existence checks were performed against the LIVE database** via MCP `execute_sql`, not against migration files. This is critical because the Wave 5.x taint-paths analysis was performed against migration SQL files, creating a false sense of security for `change_tenant_package` (analyzed as if it existed with proper authz, but actually missing from the live DB).

2. **The `pg_proc.oid` ambiguity** in the first query was resolved by qualifying as `p.oid` — the `pg_namespace` join introduces an `oid` column on both tables.

3. **`information_schema.role_table_grants`** does not track function grants. The correct view is `information_schema.routine_privileges`. The initial query against `role_table_grants` returned empty results, which could have been misinterpreted as "no grants exist" — a false negative.

4. **The schema cutover** (forge→public, public→public_legacy, documented in AGENTS.md 2026-07-27→28) is the root cause of VULN-002. Functions that were in the `forge` schema and should have been migrated to the new `public` schema were left behind in `public_legacy`.

5. **The `20260730_41*` migration series** (410000, 411000, 411100, etc.) appears to have been written but never applied to the live database. This is the root cause of both VULN-001 and VULN-002. The migration files exist in `supabase/migrations/` but the functions they define don't exist in the live `public` schema.
