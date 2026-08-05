# Platform Owner — Deep Audit From PO's Perspective

**Date:** 2026-08-05
**Role:** Platform Owner (Priority 10 — highest priority platform role)
**Method:** Production DB queries (ForgeCircle MCP) + source code reading + evidence packet review
**Scope:** All 101 eagle findings filtered through PO's eyes — what does PO experience, what's broken, what's missing, what's wrong in the documentation

---

## PO's Job-To-Be-Done (What PO Does Every Day)

Based on `role-data-platform.js` stages 1-9, PO's daily work is:

1. **Receive invitation** → set password → land on platform dashboard
2. **Review platform dashboard** — KPI cards (Total Institutions, MRR, Active %, Churn Risk), package distribution chart, quick actions
3. **Manage institutions** — list all tenants, create new tenants, edit tenant details
4. **Manage packages** — create/edit packages, view feature coverage across tenants
5. **Template Studio** — view/edit templates available to tenants
6. **Platform Health** — cross-tenant health metrics, bulk activate/suspend tenants
7. **Platform Users** — assign platform roles, add/remove users from tenants
8. **Support, Security & Role Swap** — support tickets, access control panel, role swap
9. **Settings & Platform Config** — profile, security, notifications, SMTP, storage, feature flags

---

## Critical Discovery: PO's Production Permissions Don't Match Documentation

### What the DB Actually Grants PO

The `get_my_permissions()` function has a **special case for platform_owner**:

```sql
IF v_platform_role = 'platform_owner' THEN
    SELECT jsonb_agg(DISTINCT name) INTO v_permissions FROM permission_catalog;
```

**PO gets ALL 67 permissions from `permission_catalog`** at runtime — not just the 14 explicitly assigned in `role_permissions`.

### What role-data-platform.js Claims

| Claim (role-data line 168) | Reality (production DB) | Status |
|----------------------------|-------------------------|--------|
| "PO has platform.security.alert" | TRUE — PO gets all 67 permissions including this one | CORRECT |
| "PO lacks platform.impersonation.start" (line 168) | **FALSE** — PO gets all 67 permissions including `platform.impersonation.start` | **WRONG** |
| "CANNOT use View-As impersonation — PO lacks platform.impersonation.start" | **FALSE** — PO CAN use View-As in production | **WRONG** |

### What authUtils.js (Frontend Mock) Claims

The frontend mock in `authUtils.js:123-153` lists 28 permissions for PO — but this is only used in preview mode. In production, `get_app_context()` calls `get_my_permissions()` which returns all 67.

**Impact from PO's perspective:** If PO uses preview/mock mode (e.g., Founder Cockpit role swap preview), they would see fewer permissions than they actually have. But in production, PO has everything.

---

## Gap Analysis — All 101 Findings Filtered Through PO's Eyes

### Gaps That DIRECTLY Affect PO (PO experiences these)

| Eagle | # | Severity | What PO Experiences Today | What PO Should Experience | Fix Type |
|-------|---|----------|---------------------------|--------------------------|----------|
| W2 | P0→FALSE | Access Control hidden in preview mode | In production: PO CAN access Access Control. In preview mode: PO CANNOT (frontend mock lacks `platform.security.alert`) | PO should see Access Control in both production AND preview mode | Code: Add `platform.security.alert` to PO's array in `authUtils.js` |
| role-data | P1 | Role-data says "No View-As" but PO actually has it | PO reads role-data documentation saying they can't use View-As, but in production they CAN | Role-data should say PO CAN use View-As | Doc: Fix `role-data-platform.js` stage 8 |
| W5 | P1 | If PO also has a tenant role, they see tenant-scoped sidebar items | PO with tenant_admin role sees jobs, mentorship, events in sidebar alongside platform items | PO should see only platform items (or have a context switcher) | Code: Fix `useSidebarNavigation.js` hasTenantRole logic |
| W6 | P2 | PO with tenant_admin always lands on /platform, can't switch to tenant context | PO can't operate as tenant_admin without View-As | PO should have a role switcher in header | Code: Add role context switcher |
| K1 | P2 | SandboxAnalyticsDashboard exists but PO can't access it (no route) | PO sees the component in codebase but it's orphaned — no route, no sidebar item | Either add route or remove component | Code: Add route or remove |
| K7 | P2 | Template Studio tabs may be incomplete | PO opens Template Studio, some tabs may not work | All 4 tabs should be functional | Code: Verify/complete tabs |
| G17 | P3 | PO has same password requirements as regular users | PO should have MFA enforcement given they have ALL permissions | PO should be required to enable MFA | Code: Add MFA check for PO |
| T16 | P0 (test) | No test verifies PO's role swap feature works | PO's role swap is untested — could break without anyone noticing | E2E test should verify role swap | Test: Create role swap spec |
| T17 | P0 (test) | No test verifies PO's dashboard metrics are accurate | Dashboard could show wrong numbers without detection | E2E test should verify metrics match DB | Test: Create dashboard metrics spec |
| T18 | P0 (test) | No test verifies PO can invite/deactivate users | User management could break without detection | E2E test should verify invite/deactivate | Test: Create user management spec |
| T19 | P0 (test) | No test verifies PO's admin actions are logged | Audit trail could be broken without detection | E2E test should verify audit log entries | Test: Create audit trail spec |

### Gaps That Affect PO INDIRECTLY (PO manages the platform these affect)

| Eagle | # | Severity | How It Affects PO | Fix Type |
|-------|---|----------|-------------------|----------|
| G1/W1/B2 | P0 | AM/CSM/IO can access each other's routes | PO is responsible for platform security. If roles can cross-access, that's PO's security problem. | Code+DB: Split `platform.tenants.manage` |
| G3 | P1 | No IO→CSM handoff | PO can't see if tenants are falling through cracks between IO and CSM | Code+DB: Add handoff mechanism |
| G4 | P1 | No CSM→AM data flow | PO can't see if health insights reach AM for renewals | Code: Add health data to renewals |
| G6 | P1 | No tenant lifecycle state machine | PO can't answer "What lifecycle stage is this tenant in?" | DB: Add lifecycle_stage to tenants |
| G7 | P1 | No role-specific notifications | PO doesn't get proactive alerts about renewals, health drops, onboarding completions | Code+DB: Add platform notifications |
| G8 | P1 | No audit trail for platform role actions | PO can't see who changed what when investigating issues | DB: Add platform_role_audit_log |
| W3 | P1 | Role-data is static, no sync | PO might be reading stale documentation | Code: Build sync script |
| W8 | P1 | No onboarding→success trigger | PO can't guarantee tenants transition from IO to CSM automatically | DB: Add trigger |
| S2 | P1 | Cross-functional E2E tests all fail | PO can't trust the test suite to catch regressions | Test: Fix test infrastructure |
| T1 | P0 (test) | No permission boundary matrix test | PO can't verify role isolation is enforced | Test: Create matrix test |
| T7 | P0 (test) | No cross-role workflow test | PO can't verify IO→CSM→AM handoff works | Test: Create workflow test |
| T8 | P0 (test) | No multi-tenant isolation test | PO can't verify platform roles see all tenants | Test: Create isolation test |

### Gaps That DON'T Affect PO (PO has all permissions, these are for other roles)

| Eagle | # | Why It Doesn't Affect PO |
|-------|---|--------------------------|
| G9 | PO has `messaging.send` (gets all 67 permissions) |
| G10-G12 | PO's dashboard has different KPIs than AM/CSM/IO |
| G13-G14 | PO's components have error states (verified in evidence packet) |
| G15 | PO has access to all platform routes, no cross-role navigation needed |
| G16 | PO has platform settings (stage 9) |
| G18 | PO gets all permissions, notification preferences are less critical |
| K2-K6 | These affect PA/AM/CSM components, not PO's |
| R1-R6 | These are latent capabilities for AM/CSM/IO, PO already sees all data |
| S3 | Permission name inconsistencies don't affect PO (has all permissions) |
| S4 | PO has messaging and notifications (gets all 67) |

---

## PO Fix Plan — Prioritized From PO's Perspective

### Batch 1: Documentation Accuracy (No code changes, no DB changes)

| # | Fix | File | Why It Matters to PO |
|---|-----|------|---------------------|
| 1 | Fix "No View-As" claim — PO CAN use View-As in production | `role-data-platform.js:162-168` | PO is told they can't use a feature they actually have. Misleading documentation. |
| 2 | Update PO stage 8 to reflect actual permissions | `role-data-platform.js:155-176` | Documentation should match reality |

### Batch 2: Frontend Mock Consistency (Code only, no DB)

| # | Fix | File | Why It Matters to PO |
|---|-----|------|---------------------|
| 3 | Add `platform.security.alert` to PO's frontend mock array | `authUtils.js:123-153` | Preview mode hides Access Control from PO |
| 4 | Add `platform.impersonation.start` to PO's frontend mock array (it's already there at line 135, verify) | `authUtils.js:123-153` | Preview mode should match production |
| 5 | Add `platform.settings.manage`, `platform.smtp.configure`, `platform.storage.backup`, `platform.entitlements.manage`, `platform.email.send`, `platform.email.send_templated` to PO's frontend mock | `authUtils.js:123-153` | Preview mode should show all PO permissions |

### Batch 3: PO-Specific Code Fixes (Code only)

| # | Fix | File | Why It Matters to PO |
|---|-----|------|---------------------|
| 6 | Fix tenant membership leak for PO with tenant roles | `useSidebarNavigation.js:279-280` | PO shouldn't see tenant-scoped items unless they choose to |
| 7 | Add role context switcher for PO with dual roles | `Header.js` or new component | PO should be able to switch between platform and tenant context |
| 8 | Verify Template Studio tabs are all functional | `TemplateStudio.jsx` | PO needs all 4 tabs working |
| 9 | Resolve SandboxAnalyticsDashboard — add route or remove | `AdminRoutes.jsx` + `SandboxAnalyticsDashboard.jsx` | Dead code confuses PO's codebase |

### Batch 4: Platform-Wide Fixes PO Is Responsible For (Code + DB)

| # | Fix | Type | Why It Matters to PO |
|---|-----|------|---------------------|
| 10 | Split `platform.tenants.manage` into role-specific permissions | DB migration + code | PO is responsible for platform security — role isolation is PO's problem |
| 11 | Add role-exclusive route guards for AM/CSM/IO | Code | PO needs to ensure roles can't cross-access |
| 12 | Add tenant lifecycle state machine | DB migration | PO needs to see lifecycle stage for all tenants |
| 13 | Add platform role notifications | DB migration + code | PO needs proactive alerts |
| 14 | Add audit trail for platform role actions | DB migration | PO needs accountability |
| 15 | Add IO→CSM handoff mechanism | DB migration + code | PO needs to guarantee tenant transitions |
| 16 | Build role-data sync script | Code | PO needs accurate documentation |

### Batch 5: PO-Specific Tests (Test files only)

| # | Fix | File | Why It Matters to PO |
|---|-----|------|---------------------|
| 17 | Create PO role swap E2E test | `tests/e2e/platform/po-role-swap.spec.ts` | PO's role swap is untested |
| 18 | Create PO dashboard metrics accuracy test | `tests/e2e/platform/po-dashboard-metrics.spec.ts` | PO's dashboard numbers could be wrong |
| 19 | Create PO user management test | `tests/e2e/platform/po-user-management.spec.ts` | PO's user invite/deactivate is untested |
| 20 | Create PO audit trail test | `tests/e2e/platform/po-audit-trail.spec.ts` | PO's actions should be logged |
| 21 | Create permission boundary matrix test | `tests/e2e/platform/permission-boundary-matrix.spec.ts` | PO needs to verify role isolation |

### Batch 6: P2/P3 Quality Items

| # | Fix | Why It Matters to PO |
|---|-----|---------------------|
| 22 | Add MFA enforcement for PO | PO has ALL permissions — should have highest security |
| 23 | Fix cross-functional E2E test infrastructure | PO can't trust test suite |
| 24 | Clean up stale comments in capabilityAdapter.js | Codebase hygiene |
| 25 | Audit unused permission strings | PO should know which permissions are real |
| 26 | Add axe-core accessibility scan for PO routes | PO's dashboards should be accessible |
| 27 | Add keyboard nav test for PO routes | PO's dashboards should be keyboard-navigable |

---

## Summary: PO Has 27 Fixes Needed

| Priority | Count | Type |
|----------|-------|------|
| P0 (documentation + frontend mock) | 5 | Doc + Code |
| P1 (PO-specific code + platform-wide) | 11 | Code + DB |
| P2 (tests + quality) | 8 | Test + Code |
| P3 (hygiene) | 3 | Code |

**Most critical for PO:** Fix the documentation that says "No View-As" when PO actually has View-As in production. This is a factual error in role-data-platform.js that misleads anyone reading the PO role documentation.

**Most critical for platform security (PO's responsibility):** Split `platform.tenants.manage` so AM/CSM/IO can't cross-access each other's routes.
