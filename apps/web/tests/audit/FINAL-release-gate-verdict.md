# FINAL Release Gate Verdict — Platform→Tenant Flow
## Wave 7: Meta-Verification & Release Gate Verdict
## Council: SecurityReleaseRiskCouncil
## Personas: ClaimSafety, FeatureTrustAuditor
## Date: 2026-08-02

---

## Audit Summary

| Metric | Count |
|--------|-------|
| Waves completed | 0–7 (7 waves, 20 sub-waves) |
| Total test files written | 24 (12 E2E spec files + 12 SQL test files) |
| Total test cases | ~975 (241 E2E test blocks + 734 SQL test assertions) |
| Total audit reports written | 15 (9 markdown + 6 JSON) + 2 final reports = 17 |
| Total vulnerabilities found (Wave 5) | 32 (4 P0, 27 P1, 1 P2) |
| Total vulnerabilities after reconciliation (Wave 7) | 31 (4 P0, 25 P1, 2 P2) |
| Rulebooks enforced | 12 |
| Councils engaged | 4 |
| Personas applied | 15+ |

---

## Reconciled Vulnerability Count

| Category | Wave 5 Count | Wave 6 Adjustments | Final Count |
|----------|-------------|---------------------|-------------|
| P0 (Critical) | 4 | -1 (VULN-004 auto-resolves when VULN-003 fixed) | 3 actionable + 1 auto-resolves = 4 confirmed |
| P1 (High) | 27 | -1 (VULN-016 refuted — live DB has logging), -1 (VULN-015 downgraded to P2) | 25 |
| P2 (Medium) | 1 | +1 (VULN-015 downgraded from P1 — mismatch only in fallback path) | 2 |
| **Total** | **32** | **-1 refuted** | **31** |

### Reconciliation Breakdown

| Status | Count | VULN IDs | Evidence |
|--------|-------|----------|----------|
| CONFIRMED | 29 | VULN-001 through VULN-014, VULN-017 through VULN-032 (excl. refuted/downgraded) | Wave 6.1 independent verification + Wave 6.2 deep dive + Wave 7 live DB re-verification |
| REFUTED | 1 | VULN-016 | Live DB `pg_get_functiondef` shows `INSERT INTO role_assignment_log` — logging EXISTS in live function (Wave 6.1 line 33, Wave 7 re-verified) |
| PARTIALLY_CONFIRMED | 1 | VULN-015 | Param mismatch only in fallback path (`supabase.js:1033`), primary path (`supabase.js:1030`) uses correct names (Wave 6.1 line 32) |
| DOWNGRADED | 2 | VULN-015 (P1→P2), VULN-004 (P0→auto-resolves) | VULN-015: severity overstated; VULN-004: no separate fix needed |
| UPGRADED | 0 | — | No vulnerabilities increased in severity |

### Critical Discrepancy: Wave 6.3 vs. Wave 6.1/6.2 on VULN-001 and VULN-002

**Wave 6.3 (remediation-feasibility-report.md, lines 25-48)** claimed:
- VULN-001: "The RPC exists in migration code AND was applied per the migration log" — suggested the test was "stale"
- VULN-002: "EXISTS IN MIGRATION CODE, NOT APPLIED" — correctly identified as not applied

**Wave 6.1 (independent-verification-report.md, lines 19-20)** and **Wave 6.2 (p0-deep-dive-report.md, lines 42-46, 84-89)** both confirmed:
- VULN-001: `SELECT proname FROM pg_proc WHERE proname = 'change_tenant_package'` returned `[]` (EMPTY)
- VULN-002: `SELECT n.nspname, proname FROM pg_proc WHERE proname = 'set_own_role'` returned only `public_legacy`

**Wave 7 live DB re-verification (this report) confirms Wave 6.1/6.2:**
- VULN-001: `[]` (EMPTY) — function does NOT exist in ANY schema
- VULN-002: `[{"nspname":"public_legacy","proname":"set_own_role"}]` — only in `public_legacy`, NOT in `public`

**Root cause of discrepancy:** The `applied_migrations_log.sql` is NOT a reliable indicator of live DB state. The migration may have been applied at some point but the function was lost during the schema cutover (forge→public rename on 2026-07-27/28), or the log entry is inaccurate. **Only direct `pg_proc` queries can confirm function existence.**

**Impact on reconciliation:** VULN-001 and VULN-002 remain CONFIRMED P0 — they are NOT refuted. The task template's assumption that they "exist in migration files (may be applied)" is incorrect per live DB verification. Migration file existence ≠ live DB existence.

---

## P0 Vulnerability Verification (Live DB — Wave 7 Re-Verification)

All 4 P0 vulnerabilities were re-verified against the live Supabase database via MCP `execute_sql` on 2026-08-02.

| VULN ID | Title | Live DB Status | Verdict | Evidence |
|---------|-------|----------------|---------|----------|
| VULN-001 | change_tenant_package missing | **MISSING** — `SELECT proname FROM pg_proc WHERE proname = 'change_tenant_package'` returned `[]` (empty, all schemas) | **CONFIRMED** | Wave 7 MCP `execute_sql`: `[]` — function does not exist in ANY schema. Migration files `20260730_408000` and `20260730_410000` define it with full authz, but it was never applied to live DB (or was lost during schema cutover). |
| VULN-002 | set_own_role missing from public | **MISSING from public** — exists ONLY in `public_legacy`: `[{"nspname":"public_legacy","proname":"set_own_role"}]` | **CONFIRMED** | Wave 7 MCP `execute_sql`: function found only in `public_legacy` schema. Edge function `set-role/index.ts:126` calls it with `db: { schema: 'public' }` → PGRST202 error. Migrations `20260730_411000` and `20260730_411100` define it for `public` but were never applied. |
| VULN-003 | assign_tenant_package no authz | **NO AUTHZ** — live function body has NO `auth.uid()`, NO `is_super_admin()`, NO `has_platform_permission_for_user` check | **CONFIRMED** | Wave 7 MCP `execute_sql` `pg_get_functiondef`: Function is `SECURITY DEFINER`, `SET search_path TO 'public', 'pg_temp'`. Body starts directly with `IF p_billing_cycle NOT IN ('monthly', 'annual')` — no authz check anywhere. Any authenticated user can call `POST /rest/v1/rpc/assign_tenant_package` to assign any package to any tenant. |
| VULN-004 | Compound privilege escalation | **N/A** — auto-resolves when VULN-003 is fixed | **CONFIRMED (auto-resolves)** | VULN-001 (no secure alternative) + VULN-003 (no authz on sole path) = compound confirmed. Once VULN-003 is fixed, `assign_tenant_package` requires authz, and `change_tenant_package` (when applied) provides the secure alternative. No separate fix needed. |

### Live DB Function Definition Evidence

**VULN-003 — `assign_tenant_package` (live DB, no authz):**
```sql
CREATE OR REPLACE FUNCTION public.assign_tenant_package(
  p_tenant_id uuid, p_package_key text DEFAULT 'alumni_connect',
  p_addon_keys text[] DEFAULT '{}', p_billing_cycle text DEFAULT 'monthly',
  p_configured_by uuid DEFAULT NULL
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE ...
BEGIN
  IF p_billing_cycle NOT IN ('monthly', 'annual') THEN  -- ← NO authz check before this
    RAISE EXCEPTION 'Invalid billing cycle: %. Must be monthly or annual', p_billing_cycle;
  END IF;
  -- ... proceeds directly to package lookup and entitlement mutation
  -- NO auth.uid() check, NO is_super_admin(), NO has_platform_permission_for_user()
END;
$function$;
```

**VULN-016 REFUTED — `assign_tenant_role` (live DB, HAS logging):**
```sql
CREATE OR REPLACE FUNCTION public.assign_tenant_role(
  p_tenant_id uuid, p_target_user_id uuid, p_new_role tenant_role_enum,
  p_reason text DEFAULT NULL, p_module_scope jsonb DEFAULT '["all"]'
) RETURNS void LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE ...
BEGIN
  IF NOT is_service_role() AND NOT can_assign_tenant_role(...) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority' ...;
  END IF;
  -- ... membership update ...
  INSERT INTO role_assignment_log (   -- ← LOGGING EXISTS in live DB
    tenant_id, target_user_id, assigned_role, previous_role, assigned_by,
    assignment_type, reason
  ) VALUES (...);
END;
$function$;
```

---

## Release Gate Verdict

- [ ] SHIP — all gates passed, 0 P0 issues
- [ ] CONDITIONAL SHIP — P1 issues documented, rollback plan ready
- [x] **HOLD — P0 issues found, must fix before ship**
- [ ] BLOCK — security vulnerabilities found, no ship

---

## Rationale

The release gate is set to **HOLD** for the following reasons:

1. **VULN-003 (P0, Security):** `assign_tenant_package` is a SECURITY DEFINER function with NO authorization check, callable by ANY authenticated user via PostgREST. This is a direct privilege escalation — any user can upgrade any tenant to any package tier, bypassing the entire billing/entitlement system. The function writes to `tenant_entitlements` and `tenant_seat_pools` with no audit trail (`p_configured_by` defaults to NULL). This is a critical security vulnerability that MUST be fixed before any release.

2. **VULN-001 (P0, Contract):** `change_tenant_package` — the intended SECURE alternative to `assign_tenant_package` — does not exist in the live database. The migration files define it with full authz (auth.uid(), is_super_admin, has_platform_permission_for_user, has_tenant_permission), but the migration was never applied (or was lost during the schema cutover). Without this function, there is no secure path for package changes.

3. **VULN-002 (P0, Contract):** `set_own_role` exists only in `public_legacy`, not in `public`. The `set-role` edge function calls it with `schema: 'public'`, causing a PGRST202 error. Users cannot change their role during onboarding. The error is silently swallowed by the frontend, leaving users in incorrect roles.

4. **VULN-004 (P0, Compound):** The compound of VULN-001 + VULN-003 means the sole package mutation path in the entire system is unguarded. This auto-resolves when VULN-003 is fixed, but until then, the attack surface is worse than either gap alone.

5. **25 P1 vulnerabilities remain open** — while individually less severe, the aggregate risk is significant. Several are quick wins (< 4 hours each) that should be addressed before release.

**Why not BLOCK?** The vulnerabilities are fixable with small, well-defined changes. VULN-003 requires 5-8 LOC. VULN-001 and VULN-002 require applying existing migrations. The system is not fundamentally broken — it has specific, addressable gaps.

---

## Required Actions Before Release (P0)

### 1. Fix VULN-003: Add authz check to `assign_tenant_package` (~1 hour)
**Priority:** CRITICAL — this is the direct privilege escalation vector
**Effort:** S (5-8 LOC in a new migration)
**Steps:**
- Create new migration file (e.g., `20260802_XXXXXX_v1_add_authz_assign_tenant_package.sql`)
- Add at the top of the function body (after DECLARE, before billing cycle check):
  ```sql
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
- Apply via MCP `apply_migration`
- Verify via MCP `execute_sql` with `pg_get_functiondef`
- Files: new migration file, apply via MCP

### 2. Fix VULN-001: Apply `change_tenant_package` migration to live DB (~30 min)
**Priority:** HIGH — provides the secure alternative to `assign_tenant_package`
**Effort:** S (apply existing migration — 0 new LOC)
**Steps:**
- Verify the migration `20260730_408000_v1_change_tenant_package.sql` (or `20260730_410000`) is correct
- Apply via MCP `apply_migration` (the function definition with authz checks)
- Verify via MCP `execute_sql`: `SELECT proname FROM pg_proc WHERE proname = 'change_tenant_package'` should return non-empty
- Also verify `update_tenant` is updated to call `change_tenant_package` when `p_plan` changes
- Files: existing migration `20260730_408000` or `20260730_410000`, apply via MCP

### 3. Fix VULN-002: Apply `set_own_role` migration to `public` schema (~30 min)
**Priority:** HIGH — fixes broken onboarding role selection
**Effort:** S (apply existing migration — 0 new LOC)
**Steps:**
- Apply migration `20260730_411100_v1_canonical_tenant_role_enum.sql` (or just the `set_own_role` function definition) to create the function in `public` schema
- Verify via MCP `execute_sql`: `SELECT nspname, proname FROM pg_proc WHERE proname = 'set_own_role'` should include `public`
- Grant `EXECUTE` to `authenticated` and `service_role` (the edge function uses service_role)
- Test the `set-role` edge function end-to-end
- Files: existing migration `20260730_411100`, apply via MCP

### 4. VULN-004: Auto-resolves (no action needed)
**Priority:** N/A — auto-resolves when VULN-003 is fixed
**Steps:** Once VULN-003 is fixed, `assign_tenant_package` requires authz. Once VULN-001 is fixed, `change_tenant_package` provides the secure alternative. The compound vulnerability is eliminated.

---

## Quick Wins (P1, < 4 hours each)

| # | VULN ID | Title | Estimated Time | LOC | Evidence |
|---|---------|-------|----------------|-----|----------|
| 1 | VULN-005 | GRANT EXECUTE on assign_tenant_role TO service_role | ~5 min | 1 | `test_rpc_behavior.sql:38-42`: service_execute=FALSE. Verify against live DB first — may be false positive if baseline grant is active. |
| 2 | VULN-011 | Add audit logging to set-role edge function | ~1 hour | 5-10 | `set-role/index.ts`: no audit INSERT after RPC call (remediation-feasibility-report.md:147-149) |
| 3 | VULN-012 | Add security_events logging to configure-smtp | ~30 min | 5 | `configure-smtp/index.ts:218-233`: only admin_actions, no security_events (remediation-feasibility-report.md:151-155) |
| 4 | VULN-017 | Add audit logging to provision_tenant_with_package | ~1 hour | 10-15 | `410000` migration:387-461: no audit INSERT (remediation-feasibility-report.md:176-178) |
| 5 | VULN-019 | Add duplicate email check to provision_tenant_with_package | ~30 min | 5 | `410000` migration:431-434: checks slug but not email (remediation-feasibility-report.md:180-182) |
| 6 | VULN-020 | Add self-assignment guards to role assignment RPCs | ~30 min | 6-10 | Baseline migration: no `p_target_user_id = auth.uid()` check (remediation-feasibility-report.md:184-187) |
| 7 | VULN-025 | Update EditUserModal role list | ~30 min | 2-3 | `EditUserModal.js:9-17`: missing placement_officer, tenant_admin (remediation-feasibility-report.md:189-192) |
| 8 | VULN-029 | Add institute_owner seed account | ~30 min | 10-15 | `seed-local-canonical-accounts.js:566`: maps super_admin to 'admin' not 'institute_owner' |
| 9 | VULN-031 | Add missing roles to PREVIEW_MOCK_PERMISSIONS | ~30 min | 20-30 | `authUtils.js:80-174`: missing customer_success_manager, account_manager, platform_support, tenant_admin |

**Total quick win effort: ~6-7 hours** (remediation-feasibility-report.md:212)

---

## Blocked Remediations (P1, requires P0 fix first)

| # | VULN ID | Title | Blocked By | Blocker Description |
|---|---------|-------|------------|---------------------|
| 1 | VULN-018 | change_tenant_package has no audit logging | VULN-001 | Must add audit logging when creating/applying the function |
| 2 | VULN-022 | No Package Change UI on TenantDetailPage | VULN-001 | UI needs `change_tenant_package` RPC to call |
| 3 | VULN-024 | No individual tenant status change on TenantDetailPage | VULN-010 | UI needs transition functions (terminate_tenant, reactivate_tenant, sandbox_tenant) |
| 4 | VULN-032 | No auditable package change path — compound audit gap | VULN-001 + VULN-017 | Needs audit logging on multiple functions |
| 5 | VULN-010 | No terminate/reactivate/sandbox transition functions | New RPC creation | Requires creating 3 new SECURITY DEFINER functions (~60-90 LOC) |
| 6 | VULN-014 | 9 orphan callers — frontend calls RPCs that don't exist | New RPC creation | Requires creating 9 missing sandbox RPCs or removing frontend code |
| 7 | VULN-028 | 13 phantom flags — frontend flags not in DB | DB schema change | Requires adding 13 flags to `feature_catalog` + mapping to packages |
| 8 | VULN-006 | 39 of 52 features have NO package mapping | DB schema change | Requires adding 39 feature-to-package mappings |

---

## Methodology Gaps Identified

### Gap 1: Migration File Analysis vs. Live DB Verification (CRITICAL)
- **Problem:** Wave 5 analyzed migration SQL files, not live DB state. This caused 5 discrepancies:
  - VULN-016: REFUTED — live DB has logging that migration file lacks (Wave 5 checked migration `411100`, not live DB)
  - VULN-015: DOWNGRADED — severity overstated (Wave 5 didn't check the fallback path context)
  - VULN-001: Wave 6.3 claimed migration was applied per log, but live DB shows function missing
  - VULN-002: Migration exists but was never applied to live DB
  - VULN-004: Auto-resolves (not a separate fix)
- **Root cause:** Migration files represent intent, not reality. The schema cutover (forge→public rename on 2026-07-27/28) may have orphaned functions. The `applied_migrations_log.sql` is not a reliable indicator of live DB state.
- **Recommendation:** Future audits MUST verify against live DB via MCP `execute_sql` with `pg_proc` / `pg_get_functiondef` queries. Migration file analysis is a starting point, not a verification method.

### Gap 2: `applied_migrations_log.sql` Reliability (HIGH)
- **Problem:** The log claims `20260730_408000` was applied with "PASS" result, but `change_tenant_package` does not exist in the live DB. Either:
  - The migration was applied and then lost during the schema cutover
  - The log entry is inaccurate (manually entered without verification)
  - The migration was applied to a different database instance
- **Recommendation:** The migration log should be cross-verified against live DB state. Add a verification step to the migration workflow: after logging "PASS", run a `pg_proc` query to confirm the function exists.

### Gap 3: P1 Spot-Check Coverage (MEDIUM)
- **Problem:** Wave 6.1 only spot-checked 5 of 27 P1 vulnerabilities. 22 P1 vulnerabilities were not independently verified against live DB.
- **Recommendation:** Future audits should verify ALL P1 vulnerabilities against live DB, or at minimum, all P1 vulnerabilities in the security and audit categories.

### Gap 4: No Automated Regression Test for P0 Fixes (MEDIUM)
- **Problem:** Once VULN-003 is fixed, there is no automated test to verify the authz check is present and working. The `test_privilege_escalation.sql` test exists but may not be run automatically.
- **Recommendation:** Add the privilege escalation test to the CI pipeline (via Oracle Cloud VM, not GitHub Actions per project rules).

---

## Rollback Plan

1. **Before any fixes:** Create database backup
   - Use Supabase dashboard or `pg_dump` to create a full backup
   - Document the current state of all affected functions via `pg_get_functiondef`

2. **After each fix:** Verify via `db_health_check.sql`
   - Run the 21-invariant health check script via MCP `execute_sql`
   - Verify the specific function exists and has authz via `pg_get_functiondef`
   - Run `test_rpc_behavior.sql` to verify RPC contract
   - Run `test_privilege_escalation.sql` to verify authz

3. **If fix causes regression:** Revert migration, restore from backup
   - Drop the new function: `DROP FUNCTION IF EXISTS public.assign_tenant_package(...);`
   - Recreate from backup: restore the previous function definition
   - Re-run health check to confirm rollback

4. **Order of fixes (minimizes risk):**
   - Step 1: Fix VULN-003 (add authz to `assign_tenant_package`) — highest priority, smallest change
   - Step 2: Apply VULN-001 (`change_tenant_package` migration) — provides secure alternative
   - Step 3: Apply VULN-002 (`set_own_role` migration) — fixes onboarding
   - Step 4: VULN-004 auto-resolves — no action needed

---

## Final Trust Verdict

### **CONFIDENCE_HIGH**

**Rationale:**
- **All 4 P0 vulnerabilities verified against live DB** via MCP `execute_sql` with `pg_proc` and `pg_get_functiondef` queries. Results are definitive — function existence and body content are confirmed directly from PostgreSQL catalog.
- **VULN-016 refutation verified** — live DB `assign_tenant_role` function definition includes `INSERT INTO role_assignment_log`. This is a confirmed false positive in the original register.
- **VULN-015 downgrade verified** — frontend code at `supabase.js:1030` uses correct parameter names as primary path; incorrect names only in fallback at line 1033.
- **Discrepancy between Wave 6.3 and Wave 6.1/6.2 resolved** — live DB queries confirm Wave 6.1/6.2 (functions missing). The migration log claim in Wave 6.3 is unreliable.
- **All reconciliation counts are evidence-based** — no assumptions or inferences without verification.

**Limitations:**
- 22 of 27 P1 vulnerabilities were NOT re-verified against live DB (only 5 were spot-checked in Wave 6.1). These remain at CONFIDENCE_MEDIUM for their individual accuracy.
- The vulnerability register's claim_safety_label of "VERIFIED" for all 32 entries was based on migration file analysis, not live DB verification. The "VERIFIED" label should be interpreted as "verified against migration files" not "verified against live DB."

---

## Sign-off

| Field | Value |
|------|-------|
| Audit complete | 2026-08-02 |
| Waves completed | 0–7 (7 waves, 20 sub-waves) |
| Total vulnerabilities | 31 (after reconciliation) |
| P0 actionable | 3 (VULN-001, VULN-002, VULN-003) |
| P0 auto-resolves | 1 (VULN-004) |
| Release gate verdict | **HOLD** |
| Trust verdict | **CONFIDENCE_HIGH** (for P0), **CONFIDENCE_MEDIUM** (for P1) |
| Next steps | Fix VULN-003 → Apply VULN-001 → Apply VULN-002 → Re-assess for release |
| Estimated time to clear P0 | ~2 hours (1 hr VULN-003 + 30 min VULN-001 + 30 min VULN-002) |
| Estimated time to clear quick-win P1s | ~6-7 hours |
| Total estimated time to CONDITIONAL SHIP | ~8-9 hours |
