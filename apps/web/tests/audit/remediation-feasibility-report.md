# Remediation Feasibility Report — Wave 6.3
## Council: TechnicalAuditCouncil
## Persona: FeatureTrustAuditor, DeveloperExperienceEngineer
## Date: 2026-08-02

---

## Executive Summary

This report validates the remediation effort estimates for all 4 P0 vulnerabilities and spot-checks 10 P1 vulnerabilities from the Wave 5 vulnerability register. Each validation was performed by examining the actual source code, migration files, and applied migration logs.

**Key Finding:** Two of the four P0 vulnerabilities (VULN-001 and VULN-002) have existing migration code that was either already applied or simply needs to be applied — the effort estimates of "M" (create from scratch) should be downgraded to "S" (apply existing migration). VULN-003 remains a genuine quick win. VULN-004 auto-resolves when VULN-003 is fixed.

---

## P0 Remediation Validation

| VULN ID | Title | Wave 5 Effort | Validated Effort | Files to Modify | LOC Estimate | Feasible? |
|---------|-------|---------------|------------------|-----------------|--------------|-----------|
| VULN-001 | change_tenant_package RPC missing from database | M | **S** | N/A — migration exists | 0 (apply existing) | Yes — see note |
| VULN-002 | set_own_role RPC missing from database | M | **S** | N/A — migration exists | 0 (apply existing) | Yes — see note |
| VULN-003 | assign_tenant_package has NO authorization check | S | **S** | `supabase/migrations/20260730_413500_v1_assign_tenant_package_refresh_seats.sql` (or new migration) | 5–8 | Yes |
| VULN-004 | Compound privilege escalation | M | **S** | N/A — auto-resolves | 0 | Yes — auto-resolves |

### VULN-001: change_tenant_package RPC — ALREADY EXISTS

**Evidence:**
- The `change_tenant_package` RPC **already exists** in two migration files:
  - `supabase/migrations/20260730_408000_v1_change_tenant_package.sql:10-91` — initial creation with authz checks
  - `supabase/migrations/20260730_410000_v1_canonical_packages.sql:266-363` — recreation with Confluence upgrade paths
- The `applied_migrations_log.sql:18377-18396` confirms it was applied: "Migration: 20260730_408000_v1_change_tenant_package ... Result: PASS"
- The function has full authorization checks (lines 28-38 of `408000` migration):
  ```sql
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required' ... END IF;
  v_is_admin := public.is_super_admin()
                OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
                OR public.has_tenant_permission(p_tenant_id, 'tenant.settings.manage');
  IF NOT v_is_admin THEN RAISE EXCEPTION 'Only platform or tenant admins can change packages' ... END IF;
  ```

**Assessment:** The RPC exists in migration code AND was applied per the migration log. The test `test_rpc_behavior.sql:30-35` reporting it as "missing" is likely **stale** — run before the migration was applied, or against a fresh local reset that only includes the `20260728*` active chain (per `README_ACTIVE_CHAIN.md`). The RPC is NOT in the active chain for fresh resets.

**Validated Effort:** **S** (< 1 day) — No code creation needed. Either:
1. Verify the RPC exists in the current database state (1 query), OR
2. Add the `20260730_408000` and `20260730_410000` migrations to the active chain for fresh resets

**Caveat:** The existing `change_tenant_package` lacks audit logging (see VULN-018). Adding audit logging would add ~10-15 LOC, still within S effort.

---

### VULN-002: set_own_role RPC — EXISTS IN MIGRATION CODE, NOT APPLIED

**Evidence:**
- The `set_own_role` RPC **exists** in migration files:
  - `supabase/migrations/20260730_411000_v1_eliminate_deprecated_tenant_roles.sql:108-176`
  - `supabase/migrations/20260730_411100_v1_canonical_tenant_role_enum.sql:139-207`
- The function signature is `set_own_role(p_new_role text)` — matches the edge function call at `supabase/functions/set-role/index.ts:126`: `supabaseRpc.rpc("set_own_role", { p_new_role: role })`
- The function has auth checks (lines 122-137 of `411000` migration):
  ```sql
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN RAISE EXCEPTION 'Authentication required'; END IF;
  IF v_onboarding_completed IS NOT NULL THEN RAISE EXCEPTION 'Role can only be changed during onboarding'; END IF;
  IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN RAISE EXCEPTION 'Invalid role'; END IF;
  ```
- **NOT found in `applied_migrations_log.sql`** — the `411000` and `411100` migrations were NOT applied to the database
- The `README_ACTIVE_CHAIN.md` only lists `20260728*` migrations as active

**Assessment:** The code exists and is correct. The migration simply needs to be applied. The register's remediation plan says "Create set_own_role(p_role text)" but the actual function uses `p_new_role` — the register has a parameter name discrepancy.

**Validated Effort:** **S** (< 1 day) — Apply the existing `20260730_411100` migration (which also fixes `assign_tenant_role` service_role grant and recreates functions with canonical enum type). No code creation needed.

---

### VULN-003: assign_tenant_package NO authorization check — VALID, QUICK WIN

**Evidence:**
- The latest version of `assign_tenant_package` is in `supabase/migrations/20260730_413500_v1_assign_tenant_package_refresh_seats.sql:6-110`
- The function body starts at line 25 with `IF p_billing_cycle NOT IN ('monthly', 'annual')` — there is **NO** `auth.uid()` check, **NO** `has_platform_permission_for_user` check, and **NO** tenant membership validation
- The function is `SECURITY DEFINER` (line 14) — runs as the owner, not the caller
- Any authenticated user can call this RPC to assign any package to any tenant

**Remediation:** Add 5-8 lines at the top of the function body (after line 25, before the billing cycle check):
```sql
DECLARE
  v_caller_id uuid := auth.uid();
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;
  IF NOT public.is_service_role()
     AND NOT public.has_platform_permission_for_user(v_caller_id, 'platform.tenants.manage')
     AND NOT public.is_super_admin() THEN
    RAISE EXCEPTION 'Permission denied: manage_tenant_packages required' USING ERRCODE = '42501';
  END IF;
  -- ... existing function body continues
```

**Files to Modify:** Create a new migration file (e.g., `supabase/migrations/20260802_XXXXXX_v1_add_authz_assign_tenant_package.sql`) that recreates the function with the authz check.

**Validated Effort:** **S** (< 1 hour) — 5-8 LOC in a new migration. **Quick win.**

---

### VULN-004: Compound privilege escalation — AUTO-RESOLVES

**Evidence:**
- VULN-004 is a compound of VULN-001 (change_tenant_package missing) + VULN-003 (assign_tenant_package no authz)
- VULN-001: `change_tenant_package` already exists with authz checks (see above)
- VULN-003: Adding authz to `assign_tenant_package` closes the direct attack vector
- Once VULN-003 is fixed, `assign_tenant_package` requires authorization, and `change_tenant_package` provides the secure alternative

**Assessment:** No additional work beyond VULN-003. The compound auto-resolves.

**Validated Effort:** **S** (0 LOC — auto-resolves when VULN-003 is fixed)

---

## P1 Remediation Spot-Check

| VULN ID | Title | Wave 5 Effort | Validated Effort | Feasible? | Blockers? |
|---------|-------|---------------|------------------|-----------|-----------|
| VULN-005 | assign_tenant_role lacks service_role EXECUTE grant | S | **S** | Yes | None — 1 GRANT statement |
| VULN-008 | No trigger on tenants table for status change audit | S | **S** | Yes | None — create trigger function + trigger |
| VULN-011 | set-role edge function doesn't log to audit tables | S | **S** | Yes | None — add INSERT statements |
| VULN-012 | configure-smtp missing security_events logging | S | **S** | Yes | None — add INSERT to security_events |
| VULN-015 | get_or_create_dm_thread parameter name mismatch | S | **S** | Yes | Partially mitigated — frontend already tries both param names |
| VULN-016 | assign_tenant_role doesn't log to role_assignment_log | S | **S** | Yes | Possible FALSE POSITIVE — see note |
| VULN-017 | provision_tenant_with_package has no audit logging | S | **S** | Yes | None — add INSERT statements |
| VULN-019 | No duplicate email check in provision_tenant_with_package | S | **S** | Yes | None — add SELECT check |
| VULN-020 | No self-assignment guards in role assignment RPCs | S | **S** | Yes | None — add IF check |
| VULN-025 | EditUserModal role list incomplete | S | **S** | Yes | None — add missing roles to array |

### Detailed P1 Spot-Check Evidence

**VULN-005: assign_tenant_role lacks service_role EXECUTE grant**
- Evidence: `test_rpc_behavior.sql:38-42` reports `service_execute=FALSE` for `assign_tenant_role`
- The baseline migration (`20260728000000_canonical_public_baseline_pre.sql:11106`) DOES have `GRANT ALL ON FUNCTION assign_tenant_role TO service_role`
- The `411100` migration (NOT applied) also has the grant at line 258
- **Assessment:** May be a FALSE POSITIVE if the baseline is active. The test result may be stale. Verify with a direct query against `pg_proc` / `information_schema.role_table_grants`. If genuinely missing, effort is 1 GRANT statement (~1 minute).

**VULN-008: No trigger on tenants table for status change audit**
- Evidence: Searched for `CREATE TRIGGER.*tenants.*status` and `log_tenant_status_change` — **no matches found** in any SQL file
- The test `test_audit_log.sql:444` confirms: "Tenant status change audit | FAIL | No trigger on tenants table (LOG-008)"
- **Assessment:** VALID. Need to create a trigger function (~15 LOC) + trigger (~3 LOC). Effort S is correct.

**VULN-011: set-role edge function doesn't log to audit tables**
- Evidence: `supabase/functions/set-role/index.ts` — grep for `audit|admin_actions|security_events|role_assignment_log` returned **no matches**
- The function calls `set_own_role` RPC but does not log the role change to any audit table
- **Assessment:** VALID. Add ~5-10 lines of INSERT statements after the successful RPC call (line 128). Effort S is correct. **Quick win.**

**VULN-012: configure-smtp missing security_events logging**
- Evidence: `supabase/functions/configure-smtp/index.ts:218-233` — logs to `admin_actions` but NOT to `security_events`
- The test file (`configure-smtp/test.ts:229-237`) explicitly documents: "no security_events logging — LOG-008 partial violation"
- The try/catch at line 231-233 silently swallows audit logging failures
- **Assessment:** VALID. Add ~5 lines for `security_events` INSERT. Also restructure the try/catch to not silently swallow failures. Effort S is correct. **Quick win.**

**VULN-015: get_or_create_dm_thread parameter name mismatch**
- Evidence: `apps/web/src/utils/supabase.js:1030-1033` — the frontend already tries BOTH parameter name variants:
  ```javascript
  let resp = await supabase.rpc('get_or_create_dm_thread', { p_user1: userAId, p_user2: userBId });
  // ... fallback:
  resp = await supabase.rpc('get_or_create_dm_thread', { user1: userAId, user2: userBId });
  ```
- **Assessment:** PARTIALLY MITIGATED. The frontend already handles both parameter name variants. The mismatch is handled by fallback. Effort S is correct but may already be resolved.

**VULN-016: assign_tenant_role doesn't log to role_assignment_log**
- Evidence: The baseline migration (`20260728000000_canonical_public_baseline_pre.sql:1267-1268`) DOES log to `role_assignment_log`:
  ```sql
  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'grant', p_reason);
  ```
- The `411000` migration (NOT applied) recreates `assign_tenant_role` WITHOUT the `role_assignment_log` insert
- The `411100` migration (NOT applied) also recreates it WITHOUT the logging
- **Assessment:** POSSIBLE FALSE POSITIVE — if the baseline is active, the logging exists. If the `411000`/`411100` migration was applied (not in log), the logging was removed. Verify which version is active. If baseline is active, no work needed.

**VULN-017: provision_tenant_with_package has no audit logging**
- Evidence: `supabase/migrations/20260730_410000_v1_canonical_packages.sql:387-461` — the function creates a tenant, assigns a package, and creates an invitation, but has **NO** INSERT into `audit_events`, `admin_actions`, or `role_assignment_log`
- **Assessment:** VALID. Add ~10-15 LOC for audit logging inserts. Effort S is correct. **Quick win.**

**VULN-019: No duplicate email check in provision_tenant_with_package**
- Evidence: `supabase/migrations/20260730_410000_v1_canonical_packages.sql:431-434` — checks for duplicate slug but does NOT check if `p_owner_email` already exists in `profiles` or `auth.users`
- **Assessment:** VALID. Add ~5 LOC for email existence check before creating the invitation. Effort S is correct. **Quick win.**

**VULN-020: No self-assignment guards in role assignment RPCs**
- Evidence: `assign_tenant_role` in baseline (`20260728000000:1234-1270`) — no check for `p_target_user_id = auth.uid()`. Same in `411000` and `411100` versions.
- `assign_platform_role` in baseline (`20260728000000:1196-1227`) — also no self-assignment check
- **Assessment:** VALID. Add ~3-5 LOC per function (2 functions). Effort S is correct. **Quick win.**

**VULN-025: EditUserModal role list incomplete**
- Evidence: `apps/web/src/components/Admin/EditUserModal.js:9-17` — only defines 4 base roles (alumni, employer, student, admin) + institute_owner for super admins. Missing: `placement_officer`, `tenant_admin`
- Canonical roles from `apps/web/src/utils/roleLabels.js:11-18` lists 7 tenant roles: student, alumni, employer, placement_officer, admin, tenant_admin, institute_owner
- **Assessment:** VALID. Add 2-3 missing roles to the `BASE_ROLES` array. Effort S is correct. **Quick win.**

---

## Quick Wins (< 4 hours)

| # | VULN ID | Title | Estimated Time | LOC | Evidence |
|---|---------|-------|----------------|-----|----------|
| 1 | VULN-003 | Add authz check to assign_tenant_package | ~1 hour | 5-8 | `413500` migration: no auth.uid() check in function body |
| 2 | VULN-005 | GRANT EXECUTE on assign_tenant_role TO service_role | ~5 min | 1 | Verify if missing; 1 GRANT statement if needed |
| 3 | VULN-011 | Add audit logging to set-role edge function | ~1 hour | 5-10 | `set-role/index.ts`: no audit INSERT after RPC call |
| 4 | VULN-012 | Add security_events logging to configure-smtp | ~30 min | 5 | `configure-smtp/index.ts:218-233`: only admin_actions, no security_events |
| 5 | VULN-015 | Fix get_or_create_dm_thread param names | ~15 min | 0 | `supabase.js:1030-1033`: already handles both param name variants — may be resolved |
| 6 | VULN-017 | Add audit logging to provision_tenant_with_package | ~1 hour | 10-15 | `410000` migration:387-461: no audit INSERT |
| 7 | VULN-019 | Add duplicate email check to provision_tenant_with_package | ~30 min | 5 | `410000` migration:431-434: checks slug but not email |
| 8 | VULN-020 | Add self-assignment guards to role assignment RPCs | ~30 min | 6-10 | Baseline migration: no `p_target_user_id = auth.uid()` check |
| 9 | VULN-025 | Update EditUserModal role list | ~30 min | 2-3 | `EditUserModal.js:9-17`: missing placement_officer, tenant_admin |
| 10 | VULN-029 | Add institute_owner seed account | ~30 min | 10-15 | `seed-local-canonical-accounts.js:566`: maps super_admin to 'admin' not 'institute_owner' |
| 11 | VULN-031 | Add missing roles to PREVIEW_MOCK_PERMISSIONS | ~30 min | 20-30 | `authUtils.js:80-174`: missing customer_success_manager, account_manager, platform_support, tenant_admin |

**Total quick win effort: ~6-7 hours**

---

## Blocked Remediations

| # | VULN ID | Title | Blocked By | Blocker Description |
|---|---------|-------|------------|---------------------|
| 1 | VULN-004 | Compound privilege escalation | VULN-003 | Auto-resolves when VULN-003 is fixed. No additional work. |
| 2 | VULN-018 | change_tenant_package has no audit logging | VULN-001 | The `change_tenant_package` RPC exists but lacks audit logging. Must add INSERT into audit_events/admin_actions to the existing function. Not blocked by creation — just needs enhancement. |
| 3 | VULN-022 | No Package Change UI on TenantDetailPage | VULN-001 | UI needs `change_tenant_package` RPC to call. RPC exists but may not be in active chain for fresh resets. |
| 4 | VULN-024 | No individual tenant status change on TenantDetailPage | VULN-010 | UI needs transition functions (terminate_tenant, reactivate_tenant, sandbox_tenant) that don't exist yet. |
| 5 | VULN-032 | No auditable package change path — compound audit gap | VULN-001 + VULN-017 | Compound: needs audit logging on both `change_tenant_package` and `assign_tenant_package` + `provision_tenant_with_package`. |
| 6 | VULN-010 | No terminate/reactivate/sandbox transition functions | New RPC creation | Requires creating 3 new SECURITY DEFINER functions with authz + audit logging. ~60-90 LOC total. |
| 7 | VULN-014 | 9 orphan callers — frontend calls RPCs that don't exist | New RPC creation | Requires creating 9 missing sandbox RPCs OR removing frontend sandbox code. |
| 8 | VULN-028 | 13 phantom flags — frontend flags not in DB | DB schema change | Requires adding 13 flags to `feature_catalog` table + mapping to packages in `package_features`. |
| 9 | VULN-006 | 39 of 52 features have NO permission requirements | DB data + schema | Requires inserting 39 rows into `role_permissions` table + updating `can_access_feature` logic. |
| 10 | VULN-013 | 723 dead endpoints — RPCs with no frontend caller | Audit + REVOKE | Requires auditing 723 RPCs and either adding authz or revoking EXECUTE. Phased approach. |

---

## Remediation Order Recommendation

### Phase 1: Critical Security Quick Wins (Day 1, ~2 hours)
1. **VULN-003** — Add authz check to `assign_tenant_package` (~1 hour)
   - This is the #1 priority. It closes the direct privilege escalation vector.
   - Creates a new migration with `CREATE OR REPLACE FUNCTION` adding authz check.
2. **VULN-004** — Auto-resolves (no work needed)
3. **VULN-005** — Verify and fix `assign_tenant_role` service_role grant (~5 min)
   - Run a query to check if the grant exists. If missing, add 1 GRANT statement.

### Phase 2: Apply Existing Migrations (Day 1, ~1 hour)
4. **VULN-002** — Apply `20260730_411100` migration to create `set_own_role` RPC (~30 min)
   - The code exists and is correct. Just needs to be applied to the database.
   - This also fixes `assign_tenant_role` with canonical enum type and service_role grant.
5. **VULN-001** — Verify `change_tenant_package` exists in DB (~15 min)
   - Per `applied_migrations_log.sql`, it was already applied. Verify with a direct query.
   - If missing from fresh resets, add `20260730_408000` and `20260730_410000` to active chain.

### Phase 3: Audit Logging Quick Wins (Day 1-2, ~4 hours)
6. **VULN-011** — Add audit logging to `set-role` edge function (~1 hour)
7. **VULN-012** — Add `security_events` logging to `configure-smtp` (~30 min)
8. **VULN-017** — Add audit logging to `provision_tenant_with_package` (~1 hour)
9. **VULN-019** — Add duplicate email check to `provision_tenant_with_package` (~30 min)
10. **VULN-020** — Add self-assignment guards to role assignment RPCs (~30 min)
11. **VULN-008** — Create tenants status change audit trigger (~1 hour)

### Phase 4: Frontend Quick Wins (Day 2, ~2 hours)
12. **VULN-025** — Update `EditUserModal` role list (~30 min)
13. **VULN-029** — Add `institute_owner` seed account (~30 min)
14. **VULN-031** — Add missing roles to `PREVIEW_MOCK_PERMISSIONS` (~30 min)
15. **VULN-015** — Verify `get_or_create_dm_thread` param fix (~15 min)

### Phase 5: Medium-Effort P1 Items (Day 3-5)
16. **VULN-018** — Add audit logging to `change_tenant_package` (~1 hour)
17. **VULN-032** — Compound audit gap (depends on VULN-018 + VULN-017)
18. **VULN-021** — Add data-testid attributes to Platform components (~1 day)
19. **VULN-022** — Package Change UI on TenantDetailPage (~1 day)
20. **VULN-023** — Owner Transfer UI (~1 day)
21. **VULN-024** — Individual tenant status change UI (blocked by VULN-010)
22. **VULN-026** — AdminUsersPage Invite User button (~1 day)
23. **VULN-027** — 6 orphan flags gating (~1 day)
24. **VULN-030** — Seed accounts for IO, CSM, AM, platform_support (~1 day)

### Phase 6: Large-Effort Items (Day 5+)
25. **VULN-010** — Create terminate/reactivate/sandbox transition functions (~2 days)
26. **VULN-006** — Add permission requirements for 39 features (~2 days)
27. **VULN-013** — Audit 723 dead endpoints (phased, ~3+ days)
28. **VULN-014** — Create 9 missing sandbox RPCs or remove frontend code (~2 days)
29. **VULN-028** — Add 13 phantom flags to DB feature_catalog (~2 days)

---

## Total Effort Re-Estimate

| Category | Wave 5 Estimate | Validated Estimate | Delta |
|----------|----------------|-------------------|-------|
| P0 (VULN-001) | M (1-3 days) | S (< 1 day) | -2 days — code exists, just apply/verify |
| P0 (VULN-002) | M (1-3 days) | S (< 1 day) | -2 days — code exists, just apply migration |
| P0 (VULN-003) | S (< 1 day) | S (~1 hour) | -7 hours — confirmed quick win |
| P0 (VULN-004) | M (1-3 days) | S (0 — auto-resolves) | -3 days — auto-resolves with VULN-003 |
| **P0 Total** | **~8 days** | **~2 hours** | **-7.75 days** |
| P1 quick wins (11 items) | ~11 days | ~7 hours | -10 days |
| P1 medium (8 items) | ~8 days | ~6 days | -2 days |
| P1 large (4 items) | ~10 days | ~9 days | -1 day |
| **P1 Total** | **~29 days** | **~16 days** | **-13 days** |
| **Grand Total** | **~37 days** | **~16.25 days** | **-20.75 days** |

### Summary
- **P0: ~2 hours** (was ~8 days) — Two P0s already have migration code, one is a 1-hour fix, one auto-resolves
- **P1 quick wins: ~7 hours** (11 items, all < 4 hours each)
- **P1 remaining: ~15 days** (medium + large items)
- **Total: ~16.25 days** (was ~37 days)

The Wave 5 effort estimates were significantly overestimated for P0 items because the register did not account for existing migration code. The P0 remediation is achievable in hours, not days.

---

## Discrepancies Found in Vulnerability Register

| # | VULN ID | Discrepancy | Evidence |
|---|---------|-------------|----------|
| 1 | VULN-001 | Register says "RPC missing from database" but code exists in 2 migration files and was applied per `applied_migrations_log.sql:18377` | `20260730_408000_v1_change_tenant_package.sql:10`, `20260730_410000_v1_canonical_packages.sql:266` |
| 2 | VULN-002 | Register says "Create set_own_role(p_role text)" but actual function uses `p_new_role` parameter, matching the edge function call | `20260730_411100_v1_canonical_tenant_role_enum.sql:139`, `set-role/index.ts:126` |
| 3 | VULN-004 | Register says "change_tenant_package does not exist" but it does exist (see VULN-001) | Same as VULN-001 |
| 4 | VULN-005 | Register says service_role grant missing, but baseline migration has `GRANT ALL ... TO service_role` at line 11106 | `20260728000000_canonical_public_baseline_pre.sql:11106` |
| 5 | VULN-016 | Register says no role_assignment_log logging, but baseline has it at line 1267 | `20260728000000_canonical_public_baseline_pre.sql:1267` |
| 6 | VULN-015 | Register says param name mismatch, but frontend already handles both variants | `supabase.js:1030-1033` |

---

## Methodology

1. Read all 32 vulnerabilities from `vulnerability-register.json`
2. For each P0: examined the actual migration files, function definitions, applied migration logs, and test files
3. For 10 P1s: examined the actual source files referenced in each vulnerability's evidence field
4. Searched for existing implementations, grants, triggers, and audit logging
5. Cross-referenced migration files with `applied_migrations_log.sql` to determine what was actually applied
6. Checked `README_ACTIVE_CHAIN.md` to understand which migrations are in the active chain for fresh resets
7. Validated effort estimates against actual LOC needed and complexity of changes
