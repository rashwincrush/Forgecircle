# Independent Verification Report — Wave 6.1
## Council: TechnicalAuditCouncil
## Persona: FeatureTrustAuditor
## Date: 2026-08-02

## Verification Methodology
- Read actual source code (migration files, frontend code, edge functions), not just reports
- Ran SQL queries via MCP `execute_sql` to verify live database state (pg_proc, information_schema.routine_privileges, pg_get_functiondef)
- Cross-referenced findings across Wave 1-5 reports and live DB state
- Compared migration file definitions against live database function definitions to detect drift
- Verified authorization checks by reading function bodies from live DB, not just migration files

---

## P0 Verifications

| VULN ID | Title | Wave 5 Verdict | Independent Verdict | Evidence |
|---------|-------|----------------|---------------------|----------|
| VULN-001 | change_tenant_package RPC missing from database | OPEN | **CONFIRMED** | MCP `execute_sql`: `SELECT proname FROM pg_proc ... WHERE proname = 'change_tenant_package'` returned `[]` (empty). Function exists in migration file `supabase/migrations/20260730_408000_v1_change_tenant_package.sql:10-91` with full authz (auth.uid(), is_super_admin, has_platform_permission_for_user, has_tenant_permission) but was NEVER applied to the live database. The live `update_tenant` function does NOT call `change_tenant_package` — it directly updates `tenants.plan` without the package change logic. |
| VULN-002 | set_own_role RPC missing from database | OPEN | **CONFIRMED** | MCP `execute_sql`: `SELECT proname FROM pg_proc ... WHERE proname = 'set_own_role'` returned `[]` (empty). Function exists in migration files `20260730_411000` (line 108) and `20260730_411100` (line 139) but was NEVER applied to the live database. Edge function `supabase/functions/set-role/index.ts:126` calls `supabaseRpc.rpc("set_own_role", { p_new_role: role })` — this call will fail with PGRST202 (function not found) since the RPC doesn't exist in the live DB. |
| VULN-003 | assign_tenant_package has NO authorization check — privilege escalation | OPEN | **CONFIRMED** | MCP `execute_sql`: `SELECT pg_get_functiondef(oid) FROM pg_proc WHERE proname = 'assign_tenant_package'` returned the live function definition. The `public.assign_tenant_package` function is `SECURITY DEFINER` with `SET search_path TO 'public', 'pg_temp'` but has **NO** `auth.uid()` check, **NO** `is_admin_like()` check, **NO** `has_platform_permission_for_user()` check, and **NO** `has_tenant_permission()` check anywhere in the function body. The function starts directly with billing cycle validation and package lookup. Any authenticated user can call this RPC to assign any package to any tenant. (Note: A `public_legacy.assign_tenant_package` version DOES have `is_admin_like(auth.uid())` check, but the `public` schema version exposed via PostgREST does NOT.) |
| VULN-004 | Compound privilege escalation — assign_tenant_package is sole package mutation path with no authz | OPEN | **CONFIRMED** | (1) `change_tenant_package` does not exist in live DB (confirmed via SQL — empty result). (2) `assign_tenant_package` in `public` schema has no authz (confirmed via `pg_get_functiondef` — no auth checks in body). (3) Other package-mutating RPCs that INSERT into `tenant_entitlements` were checked: `activate_package_for_tenant` HAS authz (`IF NOT is_service_role() AND NOT is_super_admin() THEN RAISE EXCEPTION`), `assign_tenant_entitlement` HAS authz (`PERFORM require_super_admin()`). (4) `update_tenant` HAS authz (`has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage') OR is_super_admin()`) but only updates `tenants.plan` directly — does NOT call `change_tenant_package` or `assign_tenant_package`. Conclusion: `assign_tenant_package` is the sole UNGUARDED path to mutate tenant entitlements. The compound vulnerability is real. |

---

## P1 Spot-Check Verifications

| VULN ID | Title | Wave 5 Verdict | Independent Verdict | Evidence |
|---------|-------|----------------|---------------------|----------|
| VULN-005 | assign_tenant_role lacks service_role EXECUTE grant | OPEN | **CONFIRMED** | MCP `execute_sql`: `SELECT routine_name, grantee, privilege_type FROM information_schema.routine_privileges WHERE routine_name = 'assign_tenant_role'` returned grants for `anon`, `authenticated`, `postgres` only. `service_role` is NOT listed. The function is SECURITY DEFINER and used by edge functions, but service_role cannot call it. |
| VULN-013 | 723 dead endpoints — RPCs in database with no frontend caller | OPEN | **CONFIRMED** | Read `apps/web/tests/audit/dead-endpoints-report.json:12-23`: `total_rpcs_in_database: 1176`, `total_rpcs_called_from_frontend: 355`, `total_dead_endpoints: 723`, `dead_endpoints_by_severity: {HIGH: 116, MEDIUM: 171, LOW: 436}`. All numbers match the vulnerability register exactly. |
| VULN-015 | 2 contract mismatches — get_or_create_dm_thread parameter name mismatch | OPEN | **PARTIALLY_CONFIRMED** | MCP `execute_sql`: Live DB function is `get_or_create_dm_thread(p_user1 uuid, p_user2 uuid)` — parameters are `p_user1`/`p_user2`. Frontend code at `apps/web/src/utils/supabase.js:1030` uses CORRECT names `p_user1`/`p_user2` as the PRIMARY call. Line 1033 uses INCORRECT names `user1`/`user2` as a FALLBACK. The mismatch exists but is in a fallback code path, not the primary path. The primary call (line 1030) will succeed. The vulnerability is less severe than described — the frontend has a correct primary path with an incorrect fallback, not an incorrect primary path. |
| VULN-016 | assign_tenant_role doesn't log to role_assignment_log | OPEN | **REFUTED** | MCP `execute_sql`: `SELECT pg_get_functiondef(p.oid) FROM pg_proc ... WHERE proname = 'assign_tenant_role'` returned the LIVE function definition, which INCLUDES `INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason) VALUES (...)`. The live DB function DOES log to role_assignment_log. The migration file `20260730_411100_v1_canonical_tenant_role_enum.sql:210-255` indeed lacks the logging (confirming the register's claim about the migration file), but the live DB has a NEWER version of the function (with `p_module_scope` parameter and role_assignment_log logging) that was applied after migration 411100. **This is a significant discrepancy** — the audit appears to have checked the migration file rather than the live DB state. |
| VULN-020 | No self-assignment guards in role assignment RPCs | OPEN | **CONFIRMED** | MCP `execute_sql`: `assign_platform_role` live function definition has `IF NOT is_service_role() AND NOT can_manage_platform_role(p_new_role::text) THEN RAISE EXCEPTION` but NO check for `p_target_user_id = auth.uid()`. `assign_tenant_role` live function definition has `IF NOT is_service_role() AND NOT can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN RAISE EXCEPTION` but NO check for `p_target_user_id = auth.uid()`. Neither function prevents self-assignment. A user with role management permission could assign themselves a higher role. |

---

## Discrepancies Found

### 1. VULN-016 REFUTED — assign_tenant_role DOES log to role_assignment_log in live DB

**Wave 5 claim:** "assign_tenant_role doesn't log to role_assignment_log" — based on migration file `20260730_411100_v1_canonical_tenant_role_enum.sql:210-255` which indeed lacks the INSERT.

**Independent finding:** The LIVE database function (verified via `pg_get_functiondef`) includes `INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)`. The live function also has a `p_module_scope jsonb` parameter not present in migration 411100, confirming it's a newer version.

**Root cause of discrepancy:** The audit checked the migration file definition rather than the live database state. A later migration or MCP `apply_migration` call updated `assign_tenant_role` to include logging, but this was not reflected in the audit.

**Impact on trust:** This suggests that some Wave 5 findings may be based on migration file analysis rather than live DB verification. However, the P0 findings (VULN-001, VULN-002) were correctly identified — those functions are genuinely missing from the live DB.

### 2. VULN-015 PARTIALLY_CONFIRMED — Parameter mismatch is in fallback, not primary path

**Wave 5 claim:** "Frontend uses 'user1'/'user2', DB expects 'p_user1'/'p_user2'" — implies the primary call uses wrong names.

**Independent finding:** The frontend at `supabase.js:1030` uses CORRECT names `p_user1`/`p_user2` as the primary call. The incorrect names `user1`/`user2` are only used as a fallback at line 1033. The vulnerability is less severe than described — the primary path works correctly.

### 3. No new vulnerabilities found by independent verification

The independent audit did not find any vulnerabilities that Wave 5 missed. The 32 vulnerabilities in the register appear comprehensive for the areas audited.

---

## Trust Verdict

### **CONFIDENCE_MEDIUM**

**Rationale:**
- **P0 verifications: 4/4 CONFIRMED** — All four P0 vulnerabilities are real and verified against live DB state. This is strong evidence that the critical security findings are accurate.
- **P1 spot-checks: 3/5 CONFIRMED, 1/5 PARTIALLY_CONFIRMED, 1/5 REFUTED** — The majority of P1 findings are accurate, but:
  - VULN-016 was REFUTED — the live DB function includes logging that the migration file lacks, indicating the audit checked migration files rather than live DB for this finding.
  - VULN-015 was PARTIALLY_CONFIRMED — the severity was overstated; the primary code path uses correct parameter names.
- **Discrepancy pattern:** The VULN-016 refutation reveals a methodology gap in Wave 5 — some findings were based on migration file content rather than live database state. This means other findings based on migration file analysis (rather than live DB verification) may also be stale or inaccurate. However, the P0 findings that were verified against live DB (VULN-001, VULN-002, VULN-003, VULN-004) are all confirmed accurate.

**Recommendation:** Re-audit all P1 findings that were based on migration file analysis (rather than live DB queries) to determine if they have been fixed since the audit. The VULN-016 pattern suggests that post-audit fixes may have been applied to the live DB without updating the vulnerability register.

---

## Summary Statistics

| Metric | Count |
|--------|-------|
| P0 vulnerabilities confirmed | 4/4 |
| P0 vulnerabilities refuted | 0/4 |
| P1 vulnerabilities confirmed | 3/5 |
| P1 vulnerabilities partially confirmed | 1/5 |
| P1 vulnerabilities refuted | 1/5 |
| Discrepancies found | 2 |
| New vulnerabilities found | 0 |
| Final trust verdict | CONFIDENCE_MEDIUM |
