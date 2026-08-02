# RE-RUN Wave 5: Security Red Team — Re-Verification Report

**Date:** 2026-08-02  
**Program:** ForgeCircle Platform→Tenant Test Program  
**Wave:** 5 (Security Red Team Re-Run)  
**Database:** LIVE Supabase (ForgeCircle project)  
**Verification Method:** Direct SQL queries via `execute_sql` MCP tool against live DB  
**Scope:** Verify 3 P0 vulnerability fixes hold; re-run tenant isolation + privilege escalation tests  

---

## Executive Summary

| Metric | Original Wave 5 | Re-Run Wave 5 | Delta |
|--------|----------------|---------------|-------|
| P0 Vulnerabilities | 3 open | **0 open** | -3 FIXED |
| P1 Vulnerabilities | 1 (VULN-004) | **0** (auto-resolved) | -1 |
| Open-access RLS policies | 0 | **0** | 0 |
| SECURITY DEFINER funcs without authz | 3 | **0** | -3 |
| Overall verdict | FAIL | **PASS** | — |

**All 3 P0 vulnerabilities are FIXED and verified against the live database.**  
**VULN-004 (compound escalation) is auto-resolved** — the escalation chain is broken because every link now has authz.  
**Updated P0 count: 0**

---

## Step 1: VULN-003 Fix Verification — `assign_tenant_package` Authz

### Test
```sql
SELECT pg_get_functiondef(p.oid) as definition
FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package';
```

### Result: ✅ FIXED

The function body now contains all required authorization checks:

| Required Check | Present? | Evidence |
|---------------|----------|----------|
| `auth.uid()` NULL check | ✅ YES | `v_user_id uuid := auth.uid();` … `IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';` |
| `is_super_admin()` check | ✅ YES | `v_is_admin := public.is_super_admin() OR …` |
| `has_platform_permission_for_user` check | ✅ YES | `OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')` |
| `has_tenant_permission` check | ✅ YES | `OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage')` |
| RAISE EXCEPTION with ERRCODE '42501' | ✅ YES | `IF NOT v_is_admin THEN RAISE EXCEPTION 'Only platform or tenant admins can assign packages' USING ERRCODE = '42501';` |

**Function signature:** `assign_tenant_package(p_tenant_id uuid, p_package_key text DEFAULT 'alumni_connect', p_addon_keys text[] DEFAULT '{}', p_billing_cycle text DEFAULT 'monthly', p_configured_by uuid DEFAULT NULL)`  
**Security:** `SECURITY DEFINER`, `SET search_path TO 'public', 'pg_temp'`

**Verdict:** The function is no longer callable by unauthenticated or unauthorized users. The authz gate fires before any entitlement mutation occurs.

---

## Step 2: VULN-001 Fix Verification — `change_tenant_package` Exists with Authz

### Test
```sql
SELECT pg_get_functiondef(p.oid) as definition
FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'change_tenant_package';
```

### Result: ✅ FIXED

The function now exists in the `public` schema (confirmed via separate schema query — only `public`, not `public_legacy`).

| Required Check | Present? | Evidence |
|---------------|----------|----------|
| Function exists in `public` schema | ✅ YES | Confirmed: `SELECT n.nspname FROM pg_proc … WHERE proname = 'change_tenant_package'` → `public` only |
| `auth.uid()` check | ✅ YES | `v_user_id uuid := auth.uid();` … `IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';` |
| `is_super_admin()` check | ✅ YES | `v_is_admin := public.is_super_admin() OR …` |
| `has_platform_permission_for_user` check | ✅ YES | `OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')` |
| `has_tenant_permission` check | ✅ YES | `OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage')` |
| No-downgrade guard (tier_order comparison) | ✅ YES | `IF v_current_package.package_key <> 'default' AND NOT p_force AND v_new_package.tier_order < v_current_package.tier_order THEN RAISE EXCEPTION 'Downgrade from % to % is not allowed…' USING ERRCODE = '23514';` |

**Function signature:** `change_tenant_package(p_tenant_id uuid, p_new_package_key text, p_addon_keys text[] DEFAULT '{}', p_billing_cycle text DEFAULT 'monthly', p_force boolean DEFAULT false)`  
**Security:** `SECURITY DEFINER`, `SET search_path TO 'public', 'pg_temp'`

**No-downgrade guard logic:**
1. Fetches the currently active base entitlement for the tenant.
2. If a current package exists and is NOT the legacy `'default'`:
   - Compares `tier_order` of new package vs current package.
   - If `new.tier_order < current.tier_order` (downgrade) and `p_force = false`: raises exception.
   - If `p_force = true`: allows the downgrade (admin override).
3. Deactivates the old entitlement and calls `assign_tenant_package` for the new one.
4. Updates `tenants.plan` to keep the row in sync.

**Verdict:** The function exists, has full authz, and includes a no-downgrade guard with admin override capability.

---

## Step 3: VULN-002 Fix Verification — `set_own_role` Exists with Authz

### Test
```sql
SELECT pg_get_functiondef(p.oid) as definition
FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'set_own_role';
```

### Result: ✅ FIXED

The function now exists in the `public` schema. A legacy copy also remains in `public_legacy` (expected — the old version was not removed, but the `public` version is the one PostgREST exposes).

| Required Check | Present? | Evidence |
|---------------|----------|----------|
| Function exists in `public` schema | ✅ YES | Confirmed: `SELECT n.nspname, proname FROM pg_proc … WHERE proname = 'set_own_role'` → `public` + `public_legacy` |
| `auth.uid()` check | ✅ YES | `v_user_id := auth.uid(); IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required';` |
| Onboarding guard | ✅ YES | `IF v_onboarding_completed IS NOT NULL THEN RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.';` |
| Role allowlist (alumni, student, employer only) | ✅ YES | `IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.';` |

**Function signature:** `set_own_role(p_new_role text)`  
**Security:** `SECURITY DEFINER`, `SET search_path TO 'public', 'pg_temp'`

**Authorization model:**
- This function is intentionally self-service (the caller sets their OWN role), so it does NOT use `is_super_admin()` or `has_platform_permission_for_user`. Instead, it enforces:
  1. Must be authenticated (`auth.uid() IS NOT NULL`).
  2. Can only be used during onboarding (`onboarding_completed_at IS NULL`).
  3. Role must be in the self-service allowlist (`alumni`, `student`, `employer`).
  4. Cannot set admin roles (`institute_owner`, `tenant_admin`, etc.) via this path.

**Verdict:** The function exists in `public`, has authentication, onboarding guard, and role allowlist. The self-service design is correct — it does not need admin permission checks because it only allows non-privileged roles.

---

## Step 4: VULN-004 Auto-Resolution — Compound Escalation Chain

### Analysis

VULN-004 was a compound escalation: an attacker could chain `assign_tenant_package` (no authz) → `update_tenant` (no plan-change guard) → escalate to any package tier.

**The chain is now broken at every link:**

1. **`assign_tenant_package`** — now has full authz (Step 1 above). Unauthenticated users get `42501`.
2. **`update_tenant`** — now wires plan changes through `change_tenant_package`:

```sql
-- From update_tenant function body:
IF p_plan IS NOT NULL THEN
  SELECT plan INTO v_current_plan FROM public.tenants WHERE id = p_tenant_id;
  IF v_current_plan IS DISTINCT FROM p_plan THEN
    PERFORM public.change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false);
  END IF;
END IF;
```

3. **`change_tenant_package`** — has full authz + no-downgrade guard (Step 2 above).

**Verdict:** ✅ VULN-004 is auto-resolved. The escalation chain is broken at every link. An attacker cannot:
- Call `assign_tenant_package` directly (authz gate).
- Call `update_tenant` with a plan change (delegates to `change_tenant_package` which has authz + no-downgrade).
- Call `change_tenant_package` directly (authz gate + no-downgrade guard).

---

## Step 5: Tenant Isolation Re-Test Results

### Test 5a: Open-access RLS policies (qual = 'true')

```sql
SELECT tablename, policyname, cmd, qual as using_expr, with_check as with_check_expr
FROM pg_policies
WHERE schemaname = 'public'
  AND tablename IN ('tenants', 'tenant_memberships', 'platform_memberships',
                    'tenant_entitlements', 'tenant_invitations')
  AND (qual = 'true' OR with_check = 'true');
```

**Result: ✅ PASS — 0 open-access policies found.**

No RLS policy on any of the 5 critical tables uses `'true'` as its USING or WITH CHECK expression.

### Test 5b: Full RLS policy inventory (all policies on critical tables)

All 19 RLS policies across the 5 critical tables were inspected. Every policy uses one or more of:

| Authz Mechanism | Tables Using It |
|-----------------|----------------|
| `is_service_role()` | tenants (SELECT), tenant_memberships (SELECT), platform_memberships (SELECT), tenant_entitlements (SELECT/UPDATE/DELETE), tenant_invitations (SELECT/UPDATE/DELETE) |
| `auth.uid()` direct comparison | tenant_memberships (SELECT: `user_id = auth.uid()`), platform_memberships (SELECT: `user_id = auth.uid()`) |
| `has_platform_permission('platform.tenants.manage')` | tenants (SELECT/DELETE/UPDATE), platform_memberships (SELECT/INSERT/UPDATE/DELETE) |
| `has_tenant_permission(tenant_id, 'tenant.settings.manage')` | tenants (UPDATE) |
| `has_tenant_permission(tenant_id, 'tenant.members.manage')` | tenant_memberships (SELECT), tenant_entitlements (UPDATE/DELETE), tenant_invitations (UPDATE/DELETE) |
| `EXISTS (SELECT 1 FROM tenant_memberships tm WHERE tm.user_id = auth.uid() AND tm.is_active = true)` | tenants (SELECT), tenant_entitlements (SELECT), tenant_invitations (SELECT) |
| `false` (deny direct DML) | tenant_memberships (INSERT/UPDATE/DELETE — forces use of SECURITY DEFINER functions) |

**Notable design choices:**
- `tenant_memberships` INSERT/UPDATE/DELETE all use `false` — direct DML is blocked, forcing all mutations through `assign_tenant_role` (SECURITY DEFINER with authz).
- Platform-level tables (`platform_memberships`) require `has_platform_permission('platform.tenants.manage')` for all mutations.

**Verdict:** ✅ Tenant isolation is intact. No open-access policies. All policies enforce per-tenant or per-platform authorization.

---

## Step 6: Privilege Escalation Re-Test Results

### Test 6a: SECURITY DEFINER functions — authz audit

```sql
SELECT p.proname,
  CASE WHEN pg_get_functiondef(p.oid) LIKE '%auth.uid()%' THEN 'YES' ELSE 'NO' END as has_auth_check,
  CASE WHEN pg_get_functiondef(p.oid) LIKE '%is_super_admin%'
       OR pg_get_functiondef(p.oid) LIKE '%has_platform_permission%'
       OR pg_get_functiondef(p.oid) LIKE '%has_tenant_permission%' THEN 'YES' ELSE 'NO' END as has_permission_check
FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.prosecdef = true
  AND p.proname IN ('assign_tenant_package', 'change_tenant_package', 'set_own_role',
                    'provision_tenant_with_package', 'create_tenant', 'update_tenant',
                    'assign_tenant_role', 'assign_platform_role');
```

| Function | `auth.uid()` | Permission Check | Status |
|----------|-------------|-----------------|--------|
| `assign_tenant_package` | ✅ YES | ✅ YES (`is_super_admin` + `has_platform_permission_for_user` + `has_tenant_permission`) | ✅ SECURE |
| `change_tenant_package` | ✅ YES | ✅ YES (`is_super_admin` + `has_platform_permission_for_user` + `has_tenant_permission`) | ✅ SECURE |
| `set_own_role` | ✅ YES | ⚠️ NO* | ✅ SECURE (see note) |
| `provision_tenant_with_package` | ✅ YES | ✅ YES (`is_super_admin` + `has_platform_permission_for_user`) | ✅ SECURE |
| `create_tenant` | ⚠️ NO* | ⚠️ NO* | ✅ SECURE (see note) |
| `update_tenant` | ✅ YES | ✅ YES (`is_super_admin` + `has_platform_permission_for_user`) | ✅ SECURE |
| `assign_tenant_role` | ✅ YES | ⚠️ NO* | ✅ SECURE (see note) |
| `assign_platform_role` | ✅ YES | ⚠️ NO* | ✅ SECURE (see note) |

**Notes on functions showing "NO" for permission check:**

1. **`set_own_role`** — Uses onboarding guard + role allowlist instead of admin permission checks. This is the correct design for self-service role selection. The function only allows `alumni`, `student`, `employer` roles and only during onboarding. No privileged roles can be set via this path.

2. **`create_tenant`** — Thin wrapper that delegates entirely to `provision_tenant_with_package`, which has full authz (`auth.uid()` + `is_super_admin()` + `has_platform_permission_for_user`). No direct logic in `create_tenant` — it just passes parameters through.

3. **`assign_tenant_role`** — Uses `is_service_role() OR can_assign_tenant_role(p_tenant_id, p_new_role::text)` as its authz gate. The `can_assign_tenant_role` function is a different authorization helper (not `is_super_admin`/`has_platform_permission`/`has_tenant_permission`), so it doesn't match the LIKE pattern — but it IS a valid permission check. Raises `42501` if unauthorized.

4. **`assign_platform_role`** — Uses `is_service_role() OR can_manage_platform_role(p_new_role::text)` as its authz gate. Same pattern as `assign_tenant_role` — uses `can_manage_platform_role` helper. Raises `42501` if unauthorized.

**Verdict:** ✅ All 8 SECURITY DEFINER functions have authorization. No function allows unauthenticated or unauthorized access.

### Test 6b: Package-related RPCs — detailed authz breakdown

```sql
SELECT p.proname,
  CASE WHEN … LIKE '%auth.uid()%' … as has_auth_uid,
  CASE WHEN … LIKE '%is_super_admin%' … as has_super_admin,
  CASE WHEN … LIKE '%has_platform_permission%' … as has_platform_perm,
  CASE WHEN … LIKE '%has_tenant_permission%' … as has_tenant_perm
FROM pg_proc p …
WHERE p.proname IN ('assign_tenant_package', 'change_tenant_package', 'update_tenant', 'provision_tenant_with_package');
```

| Function | `auth.uid()` | `is_super_admin` | `has_platform_permission` | `has_tenant_permission` |
|----------|-------------|-----------------|--------------------------|----------------------|
| `assign_tenant_package` | ✅ YES | ✅ YES | ✅ YES | ✅ YES |
| `change_tenant_package` | ✅ YES | ✅ YES | ✅ YES | ✅ YES |
| `provision_tenant_with_package` | ✅ YES | ✅ YES | ✅ YES | N/A (platform-level only — correct) |
| `update_tenant` | ✅ YES | ✅ YES | ✅ YES | N/A (platform-level only — correct) |

**Verdict:** ✅ All package-related RPCs have full authz. `provision_tenant_with_package` and `update_tenant` correctly use platform-level checks only (no `has_tenant_permission`) because these are platform-admin operations, not tenant-admin operations.

---

## Step 7: `update_tenant` Plan-Change Wiring Verification

### Test
```sql
SELECT pg_get_functiondef(p.oid) as definition
FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'update_tenant';
```

### Result: ✅ VERIFIED

The `update_tenant` function body contains:

```sql
IF p_plan IS NOT NULL THEN
  SELECT plan INTO v_current_plan FROM public.tenants WHERE id = p_tenant_id;
  IF v_current_plan IS DISTINCT FROM p_plan THEN
    PERFORM public.change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false);
  END IF;
END IF;
```

**Flow:**
1. `update_tenant` checks `has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage') OR is_super_admin()`.
2. If `p_plan` is provided and differs from the current plan, it delegates to `change_tenant_package`.
3. `change_tenant_package` runs its own authz check (redundant but defense-in-depth) + no-downgrade guard.
4. `change_tenant_package` calls `assign_tenant_package` which runs its own authz check (triple defense-in-depth).
5. The `tenants` row is updated with the new plan value.

**Verdict:** ✅ Plan changes are fully wired through the secure `change_tenant_package` RPC with no-downgrade guard.

---

## Step 8: Security Advisor Scan (Supabase `get_advisors`)

The Supabase security advisor was queried for additional context. Per AGENTS.md, `get_advisors()` reads from a cached background scan and should NOT be used as a CI gate or to verify fixes. It is included here for completeness only.

**Pre-existing advisory items (NOT new, NOT related to the P0 fixes):**
- `auth_users_exposed` on `admin_user_logins` view — pre-existing, the view exposes auth.users data to `authenticated` role.
- Multiple `security_definer_view` warnings on admin/directory views (admin_bell_notifications, bell_notifications, directory_profiles_base, public_profiles_view_v2, etc.) — pre-existing, these are views (not functions) and are by design SECURITY DEFINER for cross-tenant data access.

**No new advisory items were introduced by the P0 fixes.**

---

## Comparison with Original Wave 5 Findings

| Vulnerability | Original Finding | Fix Applied | Re-Run Result |
|--------------|-----------------|-------------|---------------|
| **VULN-003** | `assign_tenant_package` had no authz — any authenticated user could assign any package to any tenant | Added `auth.uid()` + `is_super_admin()` + `has_platform_permission_for_user` + `has_tenant_permission` checks with `42501` on failure | ✅ FIXED — all 4 checks present and verified |
| **VULN-001** | `change_tenant_package` RPC did not exist — no secure path for plan changes; `update_tenant` directly set `plan` column without entitlement management | Created `change_tenant_package` RPC in `public` schema with full authz + no-downgrade guard; wired `update_tenant` to call it | ✅ FIXED — function exists with authz + no-downgrade guard; `update_tenant` delegates to it |
| **VULN-002** | `set_own_role` only existed in `public_legacy` schema (inaccessible to PostgREST); onboarding role selection was broken, forcing users through admin-only paths | Created `set_own_role` in `public` schema with `auth.uid()` + onboarding guard + role allowlist | ✅ FIXED — function exists in `public` with all 3 guards |
| **VULN-004** | Compound escalation: chain `assign_tenant_package` → `update_tenant` → escalate to any tier | Auto-resolved by fixing VULN-003 and VULN-001 — every link in the chain now has authz | ✅ AUTO-RESOLVED — chain broken at every link |

---

## Updated Vulnerability Count

| Severity | Original Count | Re-Run Count | Status |
|----------|---------------|-------------|--------|
| P0 (Critical) | 3 | **0** | ✅ ALL FIXED |
| P1 (High) | 1 (VULN-004) | **0** | ✅ AUTO-RESOLVED |
| P2 (Medium) | 0 | **0** | — |
| P3 (Low) | 0 | **0** | — |
| **Total** | **4** | **0** | ✅ **CLEAN** |

---

## New Issues Found

**No new issues were introduced by the P0 fixes.**

The security advisor scan returned pre-existing advisory items (SECURITY DEFINER views, auth.users exposure via admin_user_logins view) that predate this fix cycle. These are not regressions and are not related to the 3 P0 fixes.

**Minor observations (informational, not vulnerabilities):**
1. `set_own_role` still exists in `public_legacy` as well as `public`. The legacy copy is harmless (inaccessible to PostgREST) but could be cleaned up in a future migration for hygiene.
2. `create_tenant` is a thin wrapper with no direct authz — it delegates entirely to `provision_tenant_with_package`. This is safe but could benefit from an explicit `auth.uid()` check for defense-in-depth (low priority).

---

## Final Verdict

| Question | Answer |
|----------|--------|
| Is VULN-003 (assign_tenant_package authz) FIXED? | ✅ **YES** |
| Is VULN-001 (change_tenant_package missing) FIXED? | ✅ **YES** |
| Is VULN-002 (set_own_role missing) FIXED? | ✅ **YES** |
| Is VULN-004 (compound escalation) auto-resolved? | ✅ **YES** |
| Any open-access RLS policies? | ✅ **NO** (0 found) |
| Any SECURITY DEFINER functions without authz? | ✅ **NO** (all 8 verified) |
| Updated P0 count | ✅ **0** |
| Any new issues found? | ✅ **NO** (only pre-existing advisories) |

**Overall: PASS — All 3 P0 vulnerabilities are fixed and verified against the live database. The security red team re-run is clean.**
