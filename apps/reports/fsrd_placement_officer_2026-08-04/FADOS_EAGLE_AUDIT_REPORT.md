# Eagle + Audit Combination Report — Placement Officer

**Run ID:** 2026-08-04-placement-officer
**Date:** 2026-08-04

---

## Eagle 1: Gap Hunter (Data Integrity)

### DB Data Integrity Checks (all PASS)

| Check | Violations |
|---|---|
| orphaned_drives_no_company | 0 |
| orphaned_drives_no_creator | 0 |
| drives_without_tenant_id | 0 |
| companies_without_tenant_id | 0 |
| applications_without_tenant_id | 0 |
| jobs_without_tenant_id | 0 |
| offer_letters_without_tenant_id | 0 |
| cross_tenant_drives | 0 |
| po_without_tenant_membership | 0 |

### Index Coverage (all PO tables properly indexed)
- placement_drives: 5 indexes (pkey, company_id, created_by, status, tenant_id)
- companies: 6 indexes (pkey, name, created_by, placement_owner_id, tenant_id, verification_status)
- company_team_members: 6 indexes (pkey, company_id+user_id unique, company_id, invited_by, tenant_id, user_id)
- offer_letters: 11 indexes (pkey, applicant_id, application_id, employer_id, job_id, status, offer_source, tenant_id, composite indexes)
- alumni_referrals: 7 indexes (pkey, unique composite, applicant_id, job_id, shared_by_profile_id, tenant_id)
- placement_eligibility_rules: indexed on created_by, tenant_id
- placement_eligibility_overrides: indexed on application_id, created_by, tenant_id

**Verdict: PASS** — No data integrity issues, no missing indexes, no orphaned records.

---

## Eagle 2: Reverse Role (War Game — What can PO NOT do that they should?)

### Permission Gaps (PO should have but doesn't)

| Permission | Where Needed | Impact |
|---|---|---|
| `admin.console.access` | PlacementDashboard-V3 line 36 (NIRF/NAAC) | PO can't see accreditation reports |
| `view:alumni_directory` | PlacementDashboard-V3 line 35 (Alumni Engagement) | PO can't see alumni engagement data (Android has this, web doesn't) |
| `events:create` | EventsList line 154, CreateEvent line 108 | PO can't create placement events |
| `mentorship.manage` | PlacementDashboard-V3 line 34 (Mentorship Reports) | PO can't see mentorship effectiveness |

### Cross-Platform Permission Inconsistency
- **Android Permissions.kt:** PO has `view:alumni_directory`
- **Web authUtils.js:** PO does NOT have `view:alumni_directory`
- **Recommendation:** Align web to match Android

---

## Eagle 3: War Game (Adversarial — What breaks for PO?)

### P0 Breaks
1. **Dashboard shows all zeros** — `summary?.counts` path bug (line 84). RPC returns flat JSON, not nested under `counts`.
2. **NIRF/NAAC permanently hidden** — PO has `view:placement_reports` but dashboard also requires `admin.console.access`.

### P1 Breaks
3. **Post-approval routing broken** — ApprovalPendingScreen uses `profile?.role` (dropped column). All roles default to alumni routing.
4. **Dashboard RPC returns empty role_data for PO** — no CASE branch for placement_officer.
5. **Stat cards not clickable** — no drill-down navigation.

---

## Eagle 4: Eagle Commander (Synthesis)

### Priority-Ordered Fix List

| Priority | Issue | Fix | Effort |
|---|---|---|---|
| P0-1 | Dashboard data path bug | Change `summary?.counts` to `summary` | 1 line |
| P0-2 | NIRF/NAAC permission mismatch | Remove `admin.console.access` requirement | 1 line |
| P1-1 | ApprovalPendingScreen uses dropped `role` column | Use `primary_role` | 1 line |
| P1-2 | Dashboard RPC missing PO branch | Add PO CASE branch to RPC | SQL migration |
| P1-3 | Stat cards not clickable | Wrap in Link components | ~15 lines |
| P1-4 | PO missing `view:alumni_directory` (web) | Add to authUtils.js | 1 line |
| P1-5 | PO missing `events:create` | Add to authUtils.js (design decision) | 1 line |
| P2+ | AbortController, ARIA, empty states | Batch fixes | Multiple files |

---

## Audit 1: Test Coverage

### Existing PO Tests
- `tests/e2e/fsrd/placement-officer-inspector.spec.ts` — Full lifecycle inspection (8 steps)
- `tests/e2e/platform-tenant/role-journeys.spec.ts` — PO journey (lines 710-750)
- `tests/e2e/platform-tenant/feature-gates.spec.ts` — PO feature gating (24 references)
- `tests/e2e/_canonical-accounts.ts` — PO canonical account defined
- `tests/audit/role-route-matrix.json` — PO route matrix (17 references)

### Test Gaps
- No unit test for PlacementDashboard-V3 data path
- No test for ApprovalPendingScreen role routing
- No test for dashboard RPC role_data branch coverage

---

## Audit 2: Performance

### RPC Performance
- `get_dashboard_summary_for_user` — single RPC call, 8s timeout, Promise.race. Good.
- All placement list pages use pagination or load-more. Good.
- No N+1 query patterns detected in PO components.

### Missing AbortController (P2 pattern)
- 12+ components lack AbortController on API calls. Risk: stale state updates after unmount.

---

## Audit 3: Cross-Tenant Isolation

### RLS Verification
- All 10 PO tables have tenant-scoped RLS policies
- SELECT: tenant_memberships check (tenant-scoped)
- INSERT/UPDATE/DELETE: requires `tenant.members.manage` permission
- No cross-tenant leakage detected (0 violations in data integrity check)
- No FOR ALL missing USING policies

**Verdict: PASS** — Cross-tenant isolation is solid.

---

## Audit 4: Accessibility Baseline

### ARIA Gaps (P3 pattern)
- 15+ components lack proper ARIA attributes on tabs, modals, forms, charts
- Tab buttons missing `aria-controls`
- Tab panels missing `role="tabpanel"`
- Modals missing `role="dialog"`
- Form inputs missing `aria-describedby`/`aria-invalid`
- Charts missing `role="img"` and `aria-label`

### Strengths
- shared/EmptyState has `role="status"` and `aria-hidden` on icon
- OnboardingWizard has full ARIA progressbar
- ApprovalPendingScreen has ARIA live regions for errors
- HelpCenter uses Radix Popover for accessibility

---

## Overall Eagle + Audit Verdict

**GO with conditions:** 2 P0 fixes and 5 P1 fixes required before production readiness. All fixes are small, reversible, and low-risk.
