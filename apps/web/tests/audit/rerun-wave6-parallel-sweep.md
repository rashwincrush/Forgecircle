# RE-RUN Wave 6 — Parallel Audit Sweep (Re-Verification)

**Audit Date:** 2026-08-02  
**Wave:** 6 (Re-Run)  
**Council:** SecurityRegulatoryAdversarialCouncil  
**Method:** Independent verification via MCP `execute_sql` against live Supabase database + comparison with original Wave 6.2/6.3 reports  
**Scope:** Verify that the 3 P0 vulnerability fixes (applied via MCP migrations) are confirmed in the live database

---

## Executive Summary

All 4 P0 vulnerabilities are **CONFIRMED FIXED**. The fixes were applied via MCP migrations and independently verified against the live Supabase database using `pg_proc` and `pg_get_functiondef` queries. The attack vector for VULN-003 (the most critical — unguarded package assignment) is now closed. VULN-004 (compound privilege escalation) is auto-resolved. The blast radius for all P0s is now **zero**.

| VULN | Wave 6.2 Verdict | Re-Run Verdict | Status |
|------|-----------------|----------------|--------|
| VULN-001 | `change_tenant_package` MISSING from all schemas | EXISTS in `public` with full authz + no-downgrade guard | **CONFIRMED FIXED** |
| VULN-002 | `set_own_role` ONLY in `public_legacy` | EXISTS in BOTH `public` AND `public_legacy` with authz + onboarding guard | **CONFIRMED FIXED** |
| VULN-003 | `assign_tenant_package` EXISTS, NO authz | EXISTS with `auth.uid()` + `is_super_admin` + permission checks | **CONFIRMED FIXED** |
| VULN-004 | Compound — no secure alternative exists | `update_tenant` now wires through `change_tenant_package` | **CONFIRMED FIXED** (auto-resolved) |

**P0s CONFIRMED FIXED: 4 / 4**  
**P0s STILL_OPEN: 0 / 4**

---

## Step 1: Independent Verification of P0 Fixes (Wave 6.1 Re-Run)

### VULN-001: `change_tenant_package` RPC Created

**Wave 6.2 Original Verdict:** MISSING from all schemas — `SELECT n.nspname, p.proname ... WHERE p.proname = 'change_tenant_package'` returned `[]` (empty).

**Independent Verification Query:**
```sql
SELECT n.nspname, p.proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE p.proname = 'change_tenant_package';
```

**Result:**
```json
[{"nspname":"public","proname":"change_tenant_package"}]
```

**Function Definition Verification (via `pg_get_functiondef`):**

The function now exists in `public` schema with:
- `SECURITY DEFINER` with safe `search_path = 'public', 'pg_temp'`
- `v_user_id uuid := auth.uid()` — captures caller identity
- `IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501'` — blocks anonymous access
- Authz gate: `v_is_admin := public.is_super_admin() OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage')`
- `IF NOT v_is_admin THEN RAISE EXCEPTION 'Only platform or tenant admins can change packages' USING ERRCODE = '42501'`
- **No-downgrade guard:** `IF v_current_package.package_key <> 'default' AND NOT p_force AND v_new_package.tier_order < v_current_package.tier_order THEN RAISE EXCEPTION 'Downgrade from % to % is not allowed. Use force=true to override.'`
- Delegates to `assign_tenant_package` for actual entitlement changes: `PERFORM public.assign_tenant_package(p_tenant_id, p_new_package_key, p_addon_keys, p_billing_cycle, v_user_id)`
- Syncs `tenants.plan` column: `UPDATE public.tenants SET plan = p_new_package_key, updated_at = now() WHERE id = p_tenant_id`

**Verdict: CONFIRMED FIXED** ✅

---

### VULN-002: `set_own_role` RPC Created in `public` Schema

**Wave 6.2 Original Verdict:** EXISTS ONLY in `public_legacy` — `SELECT ... WHERE p.proname = 'set_own_role'` returned `[{"nspname":"public_legacy","proname":"set_own_role"}]` (only one row, wrong schema).

**Independent Verification Query:**
```sql
SELECT n.nspname, p.proname FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE p.proname = 'set_own_role';
```

**Result:**
```json
[{"nspname":"public_legacy","proname":"set_own_role"},{"nspname":"public","proname":"set_own_role"}]
```

The function now exists in BOTH `public` and `public_legacy`. The edge function (`set-role/index.ts`) uses `db: { schema: 'public' }`, so it will now resolve correctly.

**Function Definition Verification (via `pg_get_functiondef` for `public.set_own_role`):**

The function now exists in `public` schema with:
- `SECURITY DEFINER` with safe `search_path = 'public', 'pg_temp'`
- `v_user_id := auth.uid()` — captures caller identity
- `IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required'` — blocks anonymous access
- **Onboarding-only guard:** `IF v_onboarding_completed IS NOT NULL THEN RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.'`
- **Role allowlist:** `IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.'`
- Updates `public.profiles` with new role and default tenant
- Manages `public.tenant_memberships` — upserts membership with the new role (inserts if not found, updates if found)
- Uses canonical `tenant_role_enum` type for membership role: `p_new_role::public.tenant_role_enum`

**Verdict: CONFIRMED FIXED** ✅

---

### VULN-003: `assign_tenant_package` Now Has Authz Check

**Wave 6.2 Original Verdict:** EXISTS, NO authz — function body had no `auth.uid()` check, no `has_platform_permission_for_user` check, no `is_super_admin()` check. Any authenticated user could assign any package to any tenant.

**Independent Verification Query:**
```sql
SELECT pg_get_functiondef(p.oid) as definition FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_package';
```

**Result:** The function definition now includes the following authz block at the top of the function body (before any data mutation):

```sql
-- VULN-003 FIX: Authorization check — only platform/tenant admins can assign packages
IF v_user_id IS NULL THEN
  RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
END IF;

v_is_admin := public.is_super_admin()
              OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
              OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage');

IF NOT v_is_admin THEN
  RAISE EXCEPTION 'Only platform or tenant admins can assign packages' USING ERRCODE = '42501';
END IF;
```

The authz check is positioned BEFORE the billing cycle validation and all data mutations (UPDATE `tenant_entitlements`, INSERT `tenant_entitlements`, `refresh_tenant_seat_pool`). An unauthorized caller is rejected before any side effects occur.

**Key security properties:**
- `v_user_id uuid := auth.uid()` — captures caller identity at function entry
- NULL check blocks anonymous (unauthenticated) access
- Triple authz gate: `is_super_admin()` OR `has_platform_permission_for_user('platform.tenants.manage')` OR `has_tenant_permission(p_tenant_id, 'tenant.settings.manage')`
- Tenant-scoped permission check uses the target `p_tenant_id` — a tenant admin can only assign packages to their own tenant
- `USING ERRCODE = '42501'` — proper PostgreSQL authorization error code

**Verdict: CONFIRMED FIXED** ✅

---

### VULN-004: `update_tenant` Now Wires Through `change_tenant_package`

**Wave 6.2 Original Verdict:** `update_tenant` directly updates `tenants.plan` without managing `tenant_entitlements`. Combined with VULN-001 (no secure alternative) + VULN-003 (no authz on `assign_tenant_package`), this created a compound privilege escalation with no secure path.

**Independent Verification Query:**
```sql
SELECT pg_get_functiondef(p.oid) as definition FROM pg_proc p JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'update_tenant';
```

**Result:** The function definition now includes plan-change routing through `change_tenant_package`:

```sql
IF p_plan IS NOT NULL THEN
  SELECT plan INTO v_current_plan FROM public.tenants WHERE id = p_tenant_id;
  IF v_current_plan IS DISTINCT FROM p_plan THEN
    PERFORM public.change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false);
  END IF;
END IF;
```

This means:
1. When `p_plan` is provided AND differs from the current plan, `update_tenant` delegates to `change_tenant_package`
2. `change_tenant_package` has its own authz check (verified above for VULN-001)
3. `change_tenant_package` has the no-downgrade guard (verified above)
4. `change_tenant_package` delegates to `assign_tenant_package` which now has authz (verified above for VULN-003)
5. `change_tenant_package` syncs `tenants.plan` — so the subsequent `UPDATE tenants SET plan = COALESCE(p_plan, plan)` in `update_tenant` is idempotent (plan already set by `change_tenant_package`)
6. `update_tenant` retains its own authz: `has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage') OR is_super_admin()`

**Verdict: CONFIRMED FIXED** (auto-resolved via VULN-001 + VULN-003 fixes + `update_tenant` wiring) ✅

---

## Step 2: Blast Radius Re-Assessment (Wave 6.2 Re-Run)

### VULN-001: `change_tenant_package` RPC Missing

| Assessment | Wave 6.2 (Original) | Re-Run (Post-Fix) |
|------------|---------------------|-------------------|
| Attack vector | Not directly exploitable, but eliminates secure alternative | **CLOSED** — secure alternative now exists |
| Blast radius | All tenants (3 tenants, 4 active entitlements) — no secure path for package changes | **ZERO** — secure RPC now available with authz + no-downgrade guard |
| Remediated? | No | **YES** |

### VULN-002: `set_own_role` RPC Missing from `public` Schema

| Assessment | Wave 6.2 (Original) | Re-Run (Post-Fix) |
|------------|---------------------|-------------------|
| Attack vector | Broken contract — PGRST202 error, role self-service broken during onboarding | **CLOSED** — function now exists in `public` schema, edge function will resolve it |
| Blast radius | All new users going through onboarding who attempt to change role | **ZERO** — role self-service now functional with authz + onboarding guard + role allowlist |
| Remediated? | No | **YES** |

### VULN-003: `assign_tenant_package` No Authz

| Assessment | Wave 6.2 (Original) | Re-Run (Post-Fix) |
|------------|---------------------|-------------------|
| Attack vector | Any authenticated user calls `POST /rest/v1/rpc/assign_tenant_package` — SECURITY DEFINER bypasses RLS, no authz check | **CLOSED** — authz check now present at top of function body; unauthorized callers rejected with ERRCODE 42501 before any data mutation |
| Blast radius | ALL tenants and ALL users — every authenticated user is a potential attacker | **ZERO** — only platform admins, tenant admins, or super admins can call the function |
| Remediated? | No | **YES** |

### VULN-004: Compound Privilege Escalation

| Assessment | Wave 6.2 (Original) | Re-Run (Post-Fix) |
|------------|---------------------|-------------------|
| Attack vector | `assign_tenant_package` is the only full-featured package mutation RPC and it's unguarded; no secure alternative exists | **CLOSED** — `change_tenant_package` now exists with authz; `assign_tenant_package` now has authz; `update_tenant` routes through `change_tenant_package` |
| Blast radius | ALL tenants and ALL users | **ZERO** — all package mutation paths now require authorization |
| Remediated? | No | **YES** (auto-resolved) |

### Blast Radius Summary

| VULN | Original Blast Radius | Post-Fix Blast Radius |
|------|----------------------|----------------------|
| VULN-001 | All tenants (no secure path) | **Zero** |
| VULN-002 | All new users (broken onboarding) | **Zero** |
| VULN-003 | All tenants × all users (unguarded RPC) | **Zero** |
| VULN-004 | All tenants × all users (compound) | **Zero** |

**Total P0 blast radius: ZERO** (was: all tenants × all users)

---

## Step 3: Remediation Feasibility Re-Assessment (Wave 6.3 Re-Run)

### Quick Wins Status

| Quick Win | Wave 6.3 Plan | Applied? | Evidence |
|-----------|---------------|----------|----------|
| VULN-003: Add authz to `assign_tenant_package` | 5-8 LOC in new migration | **YES** | `auth.uid()` + `is_super_admin()` + `has_platform_permission_for_user` + `has_tenant_permission` checks confirmed in live function definition |
| VULN-001: Create `change_tenant_package` RPC | Apply existing migration (S effort) | **YES** | Function exists in `public` schema with authz + no-downgrade guard + delegation to `assign_tenant_package` |
| VULN-002: Create `set_own_role` in `public` schema | Apply existing migration (S effort) | **YES** | Function exists in `public` schema with `auth.uid()` + onboarding guard + role allowlist + tenant membership management |
| VULN-004: Auto-resolve via VULN-001 + VULN-003 | 0 LOC (auto-resolves) | **YES** | `update_tenant` now wires plan changes through `change_tenant_package` |

**All 4 P0 quick wins were applied.** ✅

### What Remains to Be Done

The P0 vulnerabilities are fully remediated. The following items from the Wave 6.3 report remain as P1/P2 follow-ups:

| Item | Priority | Effort | Status |
|------|----------|--------|--------|
| VULN-018: `change_tenant_package` lacks audit logging | P1 | S (~10-15 LOC) | NOT YET DONE — function has no INSERT into `audit_events` or `admin_actions` |
| VULN-003 audit logging | P1 | S (~5-10 LOC) | NOT YET DONE — `assign_tenant_package` still has no audit table inserts; `p_configured_by` defaults to NULL but is now populated by `change_tenant_package` delegation |
| VULN-005: `assign_tenant_role` lacks `service_role` EXECUTE grant | P1 | S (1 GRANT) | Not verified in this re-run |
| VULN-008: No trigger on `tenants` table for status change audit | P1 | S | Not verified in this re-run |
| VULN-011: `set-role` edge function doesn't log to audit tables | P1 | S | Not verified in this re-run |
| VULN-012: `configure-smtp` missing `security_events` logging | P1 | S | Not verified in this re-run |
| VULN-015: `get_or_create_dm_thread` parameter name mismatch | P1 | S | Not verified in this re-run |
| VULN-016: `assign_tenant_role` doesn't log to `role_assignment_log` | P1 | S | Not verified in this re-run |
| VULN-017: `provision_tenant_with_package` has no audit logging | P1 | S | Not verified in this re-run |
| VULN-019: No duplicate email check in `provision_tenant_with_package` | P1 | S | Not verified in this re-run |
| VULN-020: No self-assignment guards in role assignment RPCs | P1 | S | Not verified in this re-run |
| VULN-025: `EditUserModal` role list incomplete | P1 | S | Not verified in this re-run |
| `profiles.is_admin` legacy column still exists | P1 | S | Not verified in this re-run (health check `legacy_profile_authz_columns` expected 0) |

### Updated Effort Estimate

| Category | Original Estimate | Updated Estimate |
|----------|-------------------|-----------------|
| P0 (all 4) | 4× S = ~4 days | **DONE** — 0 remaining |
| P1 (10 items) | 10× S = ~10 days | ~10 days (unchanged — not yet addressed) |
| P1 audit logging (VULN-018, VULN-003 audit) | ~15-25 LOC | ~15-25 LOC (not yet done) |
| **Total remaining effort** | ~14 days | **~10 days** (P0s eliminated) |

---

## Step 4: Updated Vulnerability Count

| Severity | Wave 6.2 Count | Re-Run Count | Delta |
|----------|---------------|--------------|-------|
| P0 (Critical) | 4 | **0** | -4 (all fixed) |
| P1 (High) | 10+ | 10+ (unchanged) | 0 |
| P2 (Medium) | Not audited in this wave | Not audited in this wave | N/A |
| **Total audited** | 14+ | 10+ | -4 |

---

## Comparison with Original Wave 6 Findings

| Aspect | Wave 6.2/6.3 (Original) | Re-Run (Post-Fix) |
|--------|--------------------------|-------------------|
| P0 vulnerabilities found | 4 | 0 |
| Root cause | Critical migrations from `20260730_41*` series never applied to live DB | Migrations now applied via MCP |
| `change_tenant_package` in `public`? | NO (missing) | YES (with authz + no-downgrade guard) |
| `set_own_role` in `public`? | NO (only `public_legacy`) | YES (with authz + onboarding guard + role allowlist) |
| `assign_tenant_package` has authz? | NO | YES (`auth.uid()` + triple permission gate) |
| `update_tenant` manages entitlements? | NO (only updates `tenants.plan`) | YES (delegates to `change_tenant_package`) |
| Secure package mutation path exists? | NO | YES (`change_tenant_package` → `assign_tenant_package`) |
| Onboarding role self-service works? | NO (PGRST202) | YES (function in `public` schema) |
| Total P0 blast radius | All tenants × all users | **Zero** |
| P0 remediation effort remaining | ~4 days (S × 4) | **0** (all done) |

---

## Remaining Issues

1. **Audit logging gap (P1):** Neither `change_tenant_package` nor `assign_tenant_package` insert into `audit_events`, `admin_actions`, or any audit table. The `p_configured_by` parameter is now populated when called via `change_tenant_package` (which passes `v_user_id`), but direct calls to `assign_tenant_package` from authorized admins still leave `p_configured_by` as NULL if not explicitly provided. Adding audit logging is a P1 quick win (~15-25 LOC).

2. **`profiles.is_admin` legacy column (P1):** The Wave 6.2 report noted that `profiles.is_admin` (boolean) still exists, violating the `legacy_profile_authz_columns` health check (expected: 0). This was not part of the P0 fix scope and remains open.

3. **P1 vulnerabilities (10 items):** The 10 P1 vulnerabilities from the Wave 5 register (VULN-005, VULN-008, VULN-011, VULN-012, VULN-015, VULN-016, VULN-017, VULN-019, VULN-020, VULN-025) were not addressed in this fix cycle and remain open. All are estimated at S effort.

4. **`public_legacy.set_own_role` still exists:** The old function in `public_legacy` was not removed. This is not a vulnerability (the schema is locked down per health check `public_legacy_app_accessible`), but it is technical debt that should be cleaned up.

---

## Conclusion

All 4 P0 vulnerabilities are **CONFIRMED FIXED** via independent live database verification. The attack vectors are closed, the blast radius is zero, and the secure package mutation path is fully operational. The remaining work consists of P1 items (audit logging, legacy column cleanup, and the 10 P1 vulnerabilities from the Wave 5 register), all estimated at S effort.

**Final Scorecard:**
- **P0s CONFIRMED FIXED: 4 / 4**
- **P0s STILL_OPEN: 0 / 4**
- **VULN-003 attack vector: CLOSED** ✅
- **VULN-004 auto-resolved: YES** ✅
- **Remaining quick wins: P1 audit logging (~15-25 LOC) + 10 P1 items**
- **Updated total effort estimate for remaining issues: ~10 days (P1 items only)**
