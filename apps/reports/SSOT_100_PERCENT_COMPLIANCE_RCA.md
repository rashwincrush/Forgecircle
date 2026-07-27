# RCA — Achieving 100% SSOT Plan Compliance (0% Deviation)

**Date:** 2026-07-28  
**Method:** Hybrid — Fault Tree Analysis (FTA) + FMEA + 8D/CAPA  
**Scope:** ForgeCircle SSOT Authorization Model Migration  
**Objective:** Determine why deviations occurred and define controls to ensure every atom of the plan is verified before claiming completion.

---

## 1. Problem Statement

**Undesired Event (UDE):** The SSOT migration plan was not executed with 0% deviation.  
**Evidence:** Multiple phases were closed as "complete" in project tracking while key artifacts and validation gates were missing, partial, or bypassed (e.g., isolated `forge` build, cutover/rollback artifacts, full disposition inventory, E2E fixture rewrite, permission-driven route guards).

**Consequence:** False confidence in SSOT completion; latent gaps remain in process artifacts and possibly in runtime authorization paths.

---

## 2. Fault Tree Analysis (FTA)

Top event: **SSOT plan completed with ≥1% deviation**

```
Top Event: SSOT plan deviation ≥ 1%
├── OR: Phase not executed at all
│   ├── Phase 3 isolated forge build skipped (production already cut over)
│   ├── Phase 4 migration artifacts not generated
│   └── Phase 5 cutover rehearsal not performed before actual cutover
├── OR: Phase executed but incomplete
│   ├── Phase 0 object disposition inventory high-level only
│   ├── Phase 0 legacy authorization manifest not exhaustive
│   ├── Phase 1 missing domain tables auto-copied (LIKE public.*) not canonicalized
│   ├── Phase 1 pilot compatibility role labels still in roles.js
│   ├── Phase 2 route guards still role-array based, not permission-driven
│   └── Phase 2 E2E fixtures not rewritten to membership/context model
├── OR: Verification insufficient
│   ├── DB health check not run against forge
│   ├── two_tenant_isolation_tests.sql not expanded to canonical role matrix
│   ├── build/lint passed but no E2E run
│   ├── no data reconciliation count/checksum validation
│   └── no rollback restore proven from backup
└── OR: Definition of Done not enforced
    ├── DoD conditions not explicitly listed per phase
    ├── Evidence not attached to ticket before close
    └── "Done" interpreted as "code merged" instead of "verified + evidenced"
```

**Minimal Cut Sets (MCS):** Any single leaf node above is sufficient to cause deviation. Therefore, **zero deviation requires every leaf to be closed with evidence**.

---

## 3. FMEA — Failure Modes Preventing 100% Compliance

| ID | Failure Mode | Effect | Severity | Likelihood | Detection | RPN | Current Control | Required Control |
|----|--------------|--------|----------|-----------|-----------|-----|-----------------|------------------|
| F01 | Phase skipped because production already cut over | Isolated proof missing; runtime defects found too late | 9 | 7 | 3 | 189 | Project tracking allowed skipping Phase 3/4 | Gated phase entry: cannot claim Phase 5/6 complete without Phase 3/4 evidence |
| F02 | Object disposition inventory partial | Tables copied without canonical design; missing modules | 8 | 6 | 3 | 144 | Manual markdown inventory | Auto-generated inventory from `pg_catalog` + manual classification with sign-off |
| F03 | Legacy auth manifest not exhaustive | Hidden `profiles.role`/`is_admin` references survive in code/RLS/functions | 9 | 6 | 2 | 108 | Grep scans | Programmatic AST + SQL def scan with exception report |
| F04 | `forge` blueprint auto-creates tables via `LIKE public.*` | Legacy column/types/defaults copied into target schema | 8 | 7 | 2 | 112 | File review | Every `CREATE TABLE forge.*` must be hand-reviewed against disposition class |
| F05 | `roles.js` remains security contract | Frontend routes bypass permission checks using role labels | 8 | 7 | 4 | 224 | Lint/build | Ban `isAdmin`/`isSuperAdmin` in security-sensitive consumers; audit all callers |
| F06 | Route configs use `super_admin`/`allowRoles` arrays | Client-side route gate can diverge from backend RLS | 7 | 8 | 4 | 224 | Code review | Route config must use `requiredPermission` only; remove `allowRoles`/`requireAdmin` |
| F07 | E2E fixtures not rewritten | Tests validate wrong auth model; regressions missed | 7 | 6 | 3 | 126 | Manual test check | Fixture inventory + mandatory migration to membership/context fixtures |
| F08 | Data reconciliation not executed | Row count/FK drift between source and target | 9 | 5 | 2 | 90 | None | Automated reconciliation script with exception queue and gate |
| F09 | Cutover/rollback artifacts missing | Cannot rehearse, cannot rollback safely | 9 | 6 | 2 | 108 | None | Generated `cutover.sql`, `rollback.sql`, `forge_validation.sql` required before Phase 5 |
| F10 | DoD interpreted as "code merged" | Incomplete work marked complete | 8 | 8 | 3 | 192 | Todo checklists | Evidence-attached DoD gates with human sign-off |

**Highest RPN failures to address first:** F05, F06, F10, F01, F04.

---

## 4. 8D / CAPA Frame

### D1 — Establish Team
- **Incident Commander / Owner:** Ashwin
- **Problem Investigator:** Devin
- **SRE/DBA:** Review migration artifacts and runtime gates
- **QA Lead:** Verify test fixtures and E2E matrix
- **Security Reviewer:** Audit authorization paths

### D2 — Describe the Problem
SSOT migration plan artifacts and gates were not completed to 100% before phases were marked done. Isolated build, cutover rehearsal, full disposition inventory, exhaustive legacy-auth scan, permission-driven route guards, and E2E fixture rewrite are missing or partial.

### D3 — Containment
- Re-open Phase 3, Phase 4, and any Phase 2 items with residual role-array security usage.
- Do not claim SSOT "complete" until all DoD evidence is attached.
- Freeze any further schema promotion until the RCA remediation is done.

### D4 — Root Cause Analysis
**Primary root cause:** The execution model treated phases as sequential work buckets that could be closed on file creation, without an enforceable evidence gate that tied every leaf requirement to a verifiable artifact.

**Contributing causes:**
1. No automated source-of-truth scan for legacy authorization references.
2. No hard gate preventing Phase 5/6 before Phase 3/4 completion.
3. The production cutover happened before the isolated `forge` build/rehearsal, making later process gates impossible to satisfy.
4. `roles.js` and route configs were not refactored to permission-driven guards because of broad blast radius.
5. No Definition-of-Done checklist with mandatory evidence attachment per phase.

### D5 — Corrective Actions (Fix the existing deviations)
| # | Action | Owner | Evidence |
|---|--------|-------|----------|
| C1 | Generate complete `pg_catalog`-based object disposition inventory with classification | Devin | `object_disposition_inventory_complete.json` + report |
| C2 | Run exhaustive legacy-auth scan across SQL, JS/TS, Edge Functions, tests, seeds, blueprints | Devin | `legacy_auth_manifest_complete.json` |
| C3 | Refactor `roles.js` and route configs to permission-driven guards | Frontend lead | PR + lint + E2E pass |
| C4 | Rewrite E2E fixtures to membership/context/entitlement model | QA lead | E2E run green |
| C5 | Execute isolated `forge` build + data migration + reconciliation on staging | DBA/SRE | Staging build log + reconciliation report |
| C6 | Generate `forge_schema.sql`, `forge_data_migration.sql`, `forge_validation.sql`, `cutover.sql`, `rollback.sql` | DBA/SRE | Files in repo, reviewed |
| C7 | Run cutover rehearsal on production-sized clone with timings | SRE | Rehearsal report with measured durations |

### D6 — Preventive Actions (Ensure 0% deviation next time)
| # | Action | Control |
|---|--------|---------|
| P1 | Phase gate policy | No phase N+1 can start until phase N DoD evidence is attached and approved |
| P2 | Evidence-attached DoD | Every DoD item must link to artifact/scan/test result |
| P3 | Automated legacy-auth sentinel | CI job scans SQL/JS for `profiles.role`, `profiles.is_admin`, `tenant_memberships.role`, hardcoded role arrays |
| P4 | Schema diff gate | `forge` build diff vs `public` must be empty except for schema name before promotion |
| P5 | Permission-only route guard | ESLint rule blocks `allowRoles`, `requireAdmin`, `isSuperAdmin` in route configs |
| P6 | Data reconciliation gate | Reconciliation script must report zero exceptions before cutover |
| P7 | Cutover rehearsal gate | Actual cutover requires signed rehearsal report and rollback test |

### D7 — Verify Effectiveness
- Re-run all scans after corrective actions.
- Re-run isolated `forge` build and data migration.
- Re-run E2E and role × tenant × permission matrix.
- Re-run cutover rehearsal.
- Confirm zero exceptions in all gates.

### D8 — Close and Communicate
- Update Jira tickets with honest status and evidence.
- Update handoff packet with remediation evidence.
- Do not close the RCA until all C1–C7 and P1–P7 are implemented and verified.

---

## 5. Detailed Control Design for 0% Deviation

### 5.1 Automated Source-of-Truth Scan

Create `supabase/scripts/ssot_compliance_scan.sql`:

```sql
-- Check 1: no profiles.role / profiles.is_admin column exists in public or forge
SELECT 'legacy_profile_columns' AS check_name,
       COUNT(*) AS violations
FROM information_schema.columns
WHERE table_schema IN ('public','forge')
  AND table_name = 'profiles'
  AND column_name IN ('role','is_admin');

-- Check 2: no generic role column in membership tables
SELECT 'generic_membership_role_column' AS check_name,
       COUNT(*) AS violations
FROM information_schema.columns
WHERE table_schema IN ('public','forge')
  AND table_name IN ('platform_memberships','tenant_memberships')
  AND column_name = 'role';

-- Check 3: no function body contains legacy role reads
SELECT 'functions_with_legacy_role_read' AS check_name,
       COUNT(*) AS violations
FROM pg_proc p
WHERE p.pronamespace IN ('public'::regnamespace, 'forge'::regnamespace)
  AND pg_get_functiondef(p.oid) ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role[^_]';

-- Check 4: no RLS policy contains legacy role reads
SELECT 'rls_with_legacy_role_read' AS check_name,
       COUNT(*) AS violations
FROM pg_policies
WHERE schemaname IN ('public','forge')
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role[^_]'
       OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role[^_]');

-- Check 5: no storage policy contains legacy role reads
SELECT 'storage_policy_with_legacy_role_read' AS check_name,
       COUNT(*) AS violations
FROM pg_policies
WHERE schemaname = 'storage'
  AND (qual ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role[^_]'
       OR with_check ~* 'profiles\.role|profiles\.is_admin[^_]|tenant_memberships\.role[^_]');

-- Check 6: every protected function has safe search_path
SELECT 'unsafe_search_path' AS check_name,
       COUNT(*) AS violations
FROM pg_proc p
WHERE p.pronamespace IN ('public'::regnamespace, 'forge'::regnamespace)
  AND p.prosecdef = true
  AND NOT (pg_get_function_arguments(p.oid) ~ 'search_path.*(forge|public).*pg_temp'
           OR pg_get_functiondef(p.oid) ~ 'SET search_path.*(forge|public).*pg_temp');

-- Check 7: every RLS-enabled table has policy coverage
SELECT 'rls_enabled_no_policy' AS check_name,
       COUNT(*) AS violations
FROM pg_tables t
LEFT JOIN pg_policies p ON p.schemaname = t.schemaname AND p.tablename = t.tablename
WHERE t.schemaname IN ('public','forge')
  AND EXISTS (SELECT 1 FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
              WHERE c.relname = t.tablename AND n.nspname = t.schemaname AND c.relrowsecurity = true)
  AND p.policyname IS NULL;
```

### 5.2 Frontend Authorization Sentinel

Create `.eslintrc` rule or CI script:

```js
// scripts/ssot-auth-lint.js
const fs = require('fs');
const path = require('path');
const forbidden = [
  /profiles\.role/,
  /profiles\.is_admin/,
  /tenant_memberships\.role\b/,
  /BASE_PERMISSIONS\s*\[\s*\w+\s*\]/, // no role-indexed permission access
  /isSuperAdmin\s*\(/, // in security contexts
  /allowRoles\s*=/,
];
// Walk apps/web/src and fail if forbidden patterns appear outside comments
```

### 5.3 Phase Gate Policy

```text
PHASE N → PHASE N+1 GATE
Phase 0: all 5 artifacts generated + 4-step validation report attached
Phase 1: forge build applies cleanly to isolated environment + db_health_check passes against forge
Phase 2: frontend auth sentinel passes + E2E fixtures rewritten + build/lint/E2E green
Phase 3: isolated build + data migration + reconciliation + workflow replay all pass
Phase 4: dependency manifest + cutover/rollback/validation SQL artifacts reviewed + rehearsal timed
Phase 5: actual cutover with preflight checklist and immediate smoke tests pass
Phase 6: burn-in monitoring green + no public_legacy access + Ashwin approves DROP
```

### 5.4 Evidence-Attached Definition of Done

Every DoD item must be a bullet with a linked artifact:

```markdown
- [x] No `profiles.role` in public functions — evidence: `ssot_compliance_scan.sql` result 0
- [x] Frontend `BASE_PERMISSIONS` not used as authority — evidence: `pnpm lint` + grep result 0
```

---

## 6. Immediate Next Steps to Close Gaps

1. **Re-open Phase 3/4 in Jira** and create tickets for isolated `forge` build, migration artifacts, and rehearsal.
2. **Run `ssot_compliance_scan.sql`** against production and staging.
3. **Refactor `roles.js` + route configs** to permission-driven guards; add eslint rule.
4. **Rewrite E2E fixtures** to use membership/context/entitlement state.
5. **Generate full disposition inventory** from `pg_catalog` with classification.
6. **Create `forge_schema.sql`, `forge_data_migration.sql`, `forge_validation.sql`, `cutover.sql`, `rollback.sql`** as separate, reviewable files.
7. **Execute cutover rehearsal** on a production-sized clone and record timings.

---

## 7. Conclusion

100% compliance is achievable, but only with:
- **Automated, repeatable source-of-truth scans** (no manual grep-only verification)
- **Hard phase gates with evidence attachment** (no phase closes on file creation alone)
- **Permission-driven frontend guards** (no role-array route decisions)
- **Isolated `forge` build + data migration + reconciliation + rehearsal** (no cutover before proof)
- **Definition-of-Done with mandatory evidence** (no "done" without verification artifact)

The previous deviations were caused by treating work completion as artifact creation rather than verified, evidenced gates. The controls above remove the possibility of that class of deviation.
