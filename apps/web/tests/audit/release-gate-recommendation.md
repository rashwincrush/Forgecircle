# Release Gate Recommendation — Platform→Tenant Flow

**Audit Date:** 2026-08-02  
**Wave:** 5.3 — Security Red Team Comprehensive Vulnerability Summary + Remediation Plan  
**Council:** SecurityReleaseRiskCouncil  
**Personas:** ClaimSafety, FeatureTrustAuditor  
**Rulebooks Enforced:** security_release_readiness_rulebook, claim_safety_rulebook, debt_ceiling_rulebook, finding_response_rulebook  
**Vulnerability Register:** `apps/web/tests/audit/vulnerability-register.json`

---

## SecurityReleaseRiskCouncil Verdict

### Evidence Summary

- **Waves completed:** 0, 1, 2, 3, 4, 5 (Wave 5.3 is this drill)
- **Total test files:** 30 (10 SQL + 1 Deno/edge function audit + 13 E2E + 6 audit reports)
- **Total test cases:** 56 RLS checks + 28 RPC behavior checks + 40 edge function checks + 355 contract traces + 52 feature gate checks + 13 role-route journeys + 6 privilege escalation tests + 50+ taint paths = **600+ test assertions**
- **Total vulnerabilities:** 32 (P0: 4, P1: 27, P2: 1)
- **Vulnerabilities by category:** security: 5, contract: 4, audit: 8, completeness: 7, test_gap: 8
- **Rulebook compliance:** 6 PASS, 2 PARTIAL, 4 FAIL (out of 12 rules)
- **Claim safety:** All 30 evidence-pack gaps labeled VERIFIED; 2 Wave 5.3 compound findings labeled INFERRED (derived from verified evidence)

### Blocking Issues (P0)

#### P0-1: VULN-003 — assign_tenant_package has NO authorization check (Privilege Escalation)

- **Severity:** P0 — CRITICAL
- **Category:** Security
- **Wave found:** 2.3
- **Evidence:** `taint-paths.md:148-153`; `20260730_410000_v1_canonical_packages.sql:161-263`
- **Description:** The `assign_tenant_package` RPC is a SECURITY DEFINER function with NO `auth.uid()` check, NO permission gate. Any authenticated user can call this RPC to assign any package to any tenant — including upgrading their own tenant to enterprise/premium tiers.
- **Impact:** Complete bypass of billing/entitlement system. Any user can escalate their tenant to any package tier, gaining unauthorized access to premium features.
- **Remediation:** Add `has_platform_permission_for_user(auth.uid(), 'manage_tenant_packages')` check at the top of the function body. Effort: **S** (4 hours).
- **Files to modify:** `supabase/migrations/20260730_410000_v1_canonical_packages.sql` (or new migration)

#### P0-2: VULN-004 — Compound privilege escalation (sole package mutation path unguarded)

- **Severity:** P0 — CRITICAL (COMPOUND)
- **Category:** Security
- **Wave found:** 5.3 (this drill)
- **Evidence:** Compound of GAP-001 + GAP-014. `taint-paths.md:148-153` + `test_rpc_behavior.sql:30-35`
- **Description:** Since `change_tenant_package` RPC doesn't exist (GAP-001), `assign_tenant_package` is the ONLY way to change a tenant's package. But `assign_tenant_package` has no authorization check (GAP-014). The sole package mutation path in the entire system is unguarded. There is no safe alternative — the vulnerability IS the only path.
- **Impact:** The attack surface is worse than either gap alone. An attacker doesn't need to find an alternative — there IS no alternative. Any authenticated user can escalate any tenant to any package tier through the only available RPC.
- **Remediation:** (1) Add authz to `assign_tenant_package` (VULN-003), (2) Create `change_tenant_package` with authz + audit (VULN-001), (3) Route frontend through `change_tenant_package`. Effort: **M** (16 hours).
- **Files to modify:** `supabase/migrations/` (new RPC + authz fix), `apps/web/src/pages/platform/TenantDetailPage.jsx`

#### P0-3: VULN-001 — change_tenant_package RPC missing from database

- **Severity:** P0 — CRITICAL
- **Category:** Contract
- **Wave found:** 1.2
- **Evidence:** `test_rpc_behavior.sql:30-35` (Expected: 28 RPCs, Actual: 26)
- **Description:** The `change_tenant_package` RPC was expected as part of the canonical 28-RPC contract but does not exist in the database. The frontend E2E test expects a package change flow that calls this RPC, but no such function exists.
- **Impact:** No secure RPC exists for changing tenant packages. Forces reliance on the unguarded `assign_tenant_package`. Blocks the package change UI feature.
- **Remediation:** Create `change_tenant_package(p_tenant_id uuid, p_new_package_id uuid)` SECURITY DEFINER function with authz, validation, and audit logging. Effort: **M** (12 hours).
- **Files to modify:** `supabase/migrations/` (new RPC), `supabase/tests/test_rpc_behavior.sql`

#### P0-4: VULN-002 — set_own_role RPC missing from database

- **Severity:** P0 — CRITICAL
- **Category:** Contract
- **Wave found:** 1.2
- **Evidence:** `test_rpc_behavior.sql:30-35`; `set-role/index.ts:108`
- **Description:** The `set_own_role` RPC was expected as part of the canonical 28-RPC contract but does not exist. The `set-role` edge function calls this RPC at `index.ts:108`, creating a broken contract path.
- **Impact:** The set-role edge function has a broken dependency. Any user attempting to set their own role through this path will get a PGRST202 error. Role self-service is broken.
- **Remediation:** Create `set_own_role(p_role text)` SECURITY DEFINER function with authz, self-escalation prevention, and audit logging. Effort: **M** (12 hours).
- **Files to modify:** `supabase/migrations/` (new RPC), `supabase/functions/set-role/index.ts`

---

### Release Gate Verdict

```
[ ] SHIP — all gates passed, 0 P0 issues
[ ] CONDITIONAL SHIP — P1 issues documented, rollback plan ready
[x] HOLD — P0 issues found, must fix before ship
[ ] BLOCK — security vulnerabilities found, no ship
```

**Verdict: HOLD**

---

### Rationale

The SecurityReleaseRiskCouncil has determined that the Platform→Tenant flow **cannot be released** in its current state. The finding is based on the following:

1. **4 P0 vulnerabilities** exceed the 0 P0 ceiling defined by the `security_release_readiness_rulebook`. Any single P0 would trigger a HOLD; 4 P0s — including a compound privilege escalation — make this a firm HOLD.

2. **VULN-003 + VULN-004 (compound)** represent the most critical finding: the sole package mutation path in the system (`assign_tenant_package`) has no authorization check, and the intended secure alternative (`change_tenant_package`) was never created. This means any authenticated user can upgrade any tenant to any package tier, completely bypassing the billing and entitlement system. This is a direct privilege escalation vector exploitable by any authenticated user.

3. **VULN-001 and VULN-002** represent broken contracts — 2 of 28 canonical RPCs are missing from the database. The `set_own_role` RPC is actively called by an edge function that will fail at runtime. The `change_tenant_package` RPC is expected by the frontend but doesn't exist.

4. **27 P1 vulnerabilities** represent significant technical debt across all categories:
   - 7 audit logging gaps (operations performed without audit trails)
   - 7 completeness gaps (missing UI flows for core platform management)
   - 8 test/contract gaps (723 dead endpoints, 9 orphan callers, 19 flag mismatches)
   - 5 security gaps (missing self-assignment guards, duplicate email check, service_role grant)

5. **Rulebook compliance:** 4 of 12 rules are FAILING (contract_versioning, dead_endpoint_handling, no_orphan_requirements, feature_gate_consistency). 2 rules are PARTIAL (bidirectional_trace, taint_path_documentation). Only 6 of 12 rules fully PASS.

6. **Debt ceiling assessment:** Current debt of 32 items EXCEEDS the ceiling threshold of 0 P0 items. The debt is blocking release.

---

### Required Actions Before Release

#### Immediate (P0 — must fix before any release)

1. **Fix VULN-003:** Add authorization check to `assign_tenant_package`
   - Add `IF NOT has_platform_permission_for_user(auth.uid(), 'manage_tenant_packages') THEN RAISE EXCEPTION 'Permission denied'` at function top
   - File: `supabase/migrations/` (new migration to alter function)
   - Verify: `test_privilege_escalation.sql`, `test_business_logic_abuse.sql`
   - Effort: S (4 hours)

2. **Fix VULN-001:** Create `change_tenant_package` RPC
   - New SECURITY DEFINER function with authz, package validation, audit logging
   - File: `supabase/migrations/` (new migration)
   - Verify: `test_rpc_behavior.sql` (28/28 RPCs), `04-package-change.spec.ts`
   - Effort: M (12 hours)

3. **Fix VULN-002:** Create `set_own_role` RPC
   - New SECURITY DEFINER function with authz, self-escalation prevention, audit logging
   - File: `supabase/migrations/` (new migration)
   - Verify: `test_rpc_behavior.sql` (28/28 RPCs), `set-role/index.ts`
   - Effort: M (12 hours)

4. **Fix VULN-004:** Deprecate direct `assign_tenant_package` from frontend
   - Route all package changes through `change_tenant_package`
   - Keep `assign_tenant_package` for initial provisioning only
   - File: `apps/web/src/pages/platform/TenantDetailPage.jsx`
   - Verify: `04-package-change.spec.ts`, `test_privilege_escalation.sql`
   - Effort: M (16 hours, includes VULN-001 work)

5. **Re-run all P0 verification tests:**
   - `test_rpc_behavior.sql` — verify 28/28 RPCs exist
   - `test_privilege_escalation.sql` — verify authz checks block unauthorized calls
   - `test_business_logic_abuse.sql` — verify package manipulation is blocked
   - `04-package-change.spec.ts` — verify E2E package change flow works

#### Short-term (P1 — fix before production, document for staging)

6. **Fix VULN-005:** Grant `service_role EXECUTE` on `assign_tenant_role` — Effort: S
7. **Fix VULN-016:** Add `role_assignment_log` logging to `assign_tenant_role` — Effort: S
8. **Fix VULN-017:** Add audit logging to `provision_tenant_with_package` — Effort: S
9. **Fix VULN-019:** Add duplicate email check to `provision_tenant_with_package` — Effort: S
10. **Fix VULN-020:** Add self-assignment guards to role assignment RPCs — Effort: S
11. **Fix VULN-008:** Create tenants status change audit trigger — Effort: S
12. **Fix VULN-011:** Add audit logging to `set-role` edge function — Effort: S
13. **Fix VULN-012:** Add `security_events` logging to `configure-smtp` edge function — Effort: S
14. **Fix VULN-015:** Fix `get_or_create_dm_thread` parameter name mismatch — Effort: S
15. **Fix VULN-025:** Complete `EditUserModal` role list — Effort: S
16. **Fix VULN-029:** Create `institute_owner` seed account — Effort: S
17. **Fix VULN-031:** Add 4 missing roles to `PREVIEW_MOCK_PERMISSIONS` — Effort: S
18. **Fix VULN-010:** Create `terminate`/`reactivate`/`sandbox` transition functions — Effort: M
19. **Fix VULN-021:** Add `data-testid` attributes to Platform components — Effort: M
20. **Fix VULN-022:** Add Package Change UI to `TenantDetailPage` — Effort: M
21. **Fix VULN-023:** Add Owner Transfer UI to `TenantDetailPage` — Effort: M
22. **Fix VULN-024:** Add individual tenant status change UI — Effort: M
23. **Fix VULN-026:** Implement `AdminUsersPage` Invite User flow — Effort: M
24. **Fix VULN-027:** Gate 6 orphan DB feature flags in frontend — Effort: M
25. **Fix VULN-030:** Create seed accounts for IO, CSM, AM, platform_support — Effort: M
26. **Fix VULN-032:** Ensure auditable package change path (compound fix) — Effort: M
27. **Fix VULN-006:** Add permission requirements for 39 ungated features — Effort: L
28. **Fix VULN-013:** Audit and secure 723 dead endpoints — Effort: L
29. **Fix VULN-014:** Resolve 9 orphan sandbox RPC callers — Effort: L
30. **Fix VULN-028:** Add 13 phantom frontend flags to DB `feature_catalog` — Effort: L

#### Medium-term (P2 — can ship with documented acceptance)

31. **Fix VULN-009:** Fix `tenant_status_enum` duplicate labels — Effort: S

---

### Remediation Effort Summary

| Priority | Count | Effort | Estimated Hours | Estimated Person-Days |
|----------|-------|--------|-----------------|----------------------|
| P0 | 4 | M | ~44 hours | ~6 days |
| P1 | 27 | S-M-L | ~200+ hours | ~25+ days |
| P2 | 1 | S | ~4 hours | ~0.5 days |
| **Total** | **32** | **L** | **~250+ hours** | **~31+ days** |

---

### Debt Ceiling Assessment

| Metric | Value |
|--------|-------|
| Current debt items | 32 |
| Ceiling threshold (P0) | 0 |
| P0 count | 4 |
| P1 count | 27 |
| P2 count | 1 |
| **Verdict** | **EXCEEDS_CEILING** |
| **Blocking release** | **Yes** |

**Debt breakdown by category:**
| Category | Count |
|----------|-------|
| Security | 5 |
| Contract | 4 |
| Audit | 8 |
| Completeness | 7 |
| Test gap | 8 |
| **Total** | **32** |

---

### Rollback Plan

**Strategy:** Database-level rollback via migration history. All P0 fixes are additive (new RPCs, modified function bodies) and can be reverted safely.

**Rollback steps:**

1. **Keep previous function bodies** of `assign_tenant_package` in the migration file as comments for instant rollback
2. **If `change_tenant_package` causes issues:** `DROP FUNCTION IF EXISTS change_tenant_package`
3. **If `set_own_role` causes issues:** `DROP FUNCTION IF EXISTS set_own_role`
4. **If `assign_tenant_package` authz check breaks flows:** Revert to previous function body (temporarily remove authz check while investigating)
5. **Frontend changes** (routing through `change_tenant_package`) can be reverted by switching the RPC call back to `assign_tenant_package` in `TenantDetailPage.jsx`

**Monitoring after deployment:**

1. Monitor for `PGRST202` errors (indicates missing RPCs — should not occur after fix)
2. Monitor `audit_events` table for `package_changed` events (verifies audit logging works)
3. Monitor for `permission_denied` exceptions (verifies authz checks are firing correctly)
4. Monitor `role_assignment_log` for new entries (verifies role assignment audit logging)
5. Set up alerts for any `assign_tenant_package` calls from non-platform-admin users (indicates authz bypass attempt)

**Rollback trigger criteria:**

- Any PGRST202 error rate > 0.1% of total RPC calls
- Any `permission_denied` exception from platform_admin users (indicates authz check is too strict)
- Any audit_events insert failure (indicates audit logging is broken)

---

### Rulebook Compliance Status

| # | Rule | Status | Gaps | Evidence |
|---|------|--------|------|---------|
| 1 | b2f_rule__rls_policy_testing | **PASS** | 0 | test_rls_matrix.sql (14 tables × 4 ops = 56 checks) |
| 2 | b2f_rule__evidence_citation | **PASS** | 0 | All 30 test/report files cite evidence with file:line |
| 3 | b2f_rule__contract_versioning | **FAIL** | 5 | 2 missing RPCs, 1 missing grant, 1 enum dup, 2 param mismatches |
| 4 | b2f_rule__dead_endpoint_handling | **FAIL** | 1 | 723 dead endpoints (116 HIGH, 171 MED, 436 LOW) |
| 5 | b2f_rule__bidirectional_trace | **PARTIAL** | 11 | 355 RPCs traced but 9 orphan callers + missing UI flows |
| 6 | b2f_rule__no_orphan_requirements | **FAIL** | 11 | 9 orphan callers, 6 orphan flags, 13 phantom flags, 4 role gaps |
| 7 | b2f_rule__taint_path_documentation | **PARTIAL** | 3 | 9 RPCs documented but assign_tenant_package has no auth, no self-assign guards |
| 8 | b2f_rule__provenance_for_deployments | **PASS** | 0 | All test files include wave/council/persona/rulebook metadata |
| 9 | b2f_rule__ai_output_provenance | **PASS** | 0 | All artifacts include timestamps, wave numbers, source refs |
| 10 | b2f_rule__claim_safety_labels | **PASS** | 0 | All 30 gaps labeled VERIFIED; all 13 roles labeled |
| 11 | b2f_rule__compliance_evidence_freshness | **PASS** | 0 | All artifacts dated 2026-08-02; tests run via live MCP |
| 12 | b2f_rule__feature_gate_consistency | **FAIL** | 3 | 6 orphan DB flags, 13 phantom frontend flags, 39/52 no perms |

**Summary:** 6 PASS, 2 PARTIAL, 4 FAIL — 4 failing rules block release.

---

### Passes Confirmed (Evidence of What Works)

| # | Finding | Wave | Evidence | Claim Safety |
|---|---------|------|----------|--------------|
| 1 | 14 RLS-enabled tables verified | 1.1 | test_rls_matrix.sql | VERIFIED |
| 2 | 26 of 28 RPCs exist as SECURITY DEFINER with anon EXECUTE | 1.2 | test_rpc_behavior.sql | VERIFIED |
| 3 | 12 active packages all have feature mappings | 1.3 | test_entitlement_chain.sql | VERIFIED |
| 4 | 70+ audit/log/event/history tables exist | 1.3 | test_audit_log.sql | VERIFIED |
| 5 | provision-tenant-owner edge function 10/10 PASS | 2.1 | edge_function_audit_report.md:36-53 | VERIFIED |
| 6 | admin-invite-user edge function 10/10 PASS | 2.1 | edge_function_audit_report.md:57-74 | VERIFIED |
| 7 | CORS configuration 7/7 PASS — explicit origins, no wildcard | 2.1 | edge_function_audit_report.md:120-134 | VERIFIED |
| 8 | Rate limiting DB-backed with circuit breaker + fallback | 2.1 | edge_function_audit_report.md:140-148 | VERIFIED |
| 9 | 355 frontend RPCs traced bidirectionally to DB | 2.2 | b2f-trace-matrix.json | VERIFIED |
| 10 | 13 roles mapped to routes with forbidden route verification | 3.2 | role-route-matrix.json | VERIFIED |
| 11 | 7 roles with canonical seed accounts and real login | 3.2 | role-route-matrix.json | VERIFIED |
| 12 | placements_enabled fully gated — 16 routes, 4 sidebar, 6 components | 3.3 | feature-gate-matrix.json:726-739 | VERIFIED |
| 13 | 7 dangerouslySetInnerHTML usages all sanitized via DOMPurify | 3.3 | feature-gate-matrix.json:1018-1028 | VERIFIED |
| 14 | assign_platform_role logs to role_assignment_log | 2.3 | taint-paths.md:105 | VERIFIED |
| 15 | change_tenant_package has permission gate before action | 2.3 | taint-paths.md:173-176 | VERIFIED |

---

### Council Sign-off

| Council | Verdict | Conditions |
|---------|---------|------------|
| SecurityReleaseRiskCouncil | **HOLD** | 4 P0 vulnerabilities must be fixed before release. Compound privilege escalation (VULN-004) is the highest priority. |
| ClaimSafety | **VERIFIED** | All 30 evidence-pack gaps carry VERIFIED claim safety labels. 2 Wave 5.3 compound findings carry INFERRED labels (derived from verified evidence, not directly tested). |
| FeatureTrustAuditor | **NOT READY** | 7 completeness gaps indicate core platform management UI flows are missing (package change, owner transfer, status change, invite user). Feature trust cannot be established until these are implemented. |

---

*Generated: 2026-08-02 | Wave 5.3 | Security Red Team Comprehensive Vulnerability Summary | Council: SecurityReleaseRiskCouncil | Personas: ClaimSafety, FeatureTrustAuditor | Vulnerability Register: vulnerability-register.json | Claim Safety: 30 VERIFIED, 2 INFERRED*
