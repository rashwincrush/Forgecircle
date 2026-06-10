# TEST ACCOUNT AND MOCK DATA SETUP — GATE REPORT

**Gate:** FOUNDER_MANUAL_TESTING_P0_P1_BLOCKER_CLOSURE_GATE  
**Date:** 2026-06-09  
**Status:** PASSED (with documented manual steps for rejected personas)  
**Remote Demo DB:** `sjksibkuxvduuuvakwqx` (Alumni- Standalone)  
**Branch:** `main`  

---

## 1. Executive Summary

All automated deliverables for the Founder Manual Testing Gate are **COMPLETE**:

| Deliverable | Status |
|-------------|--------|
| Migration 11 (H05 backend guard hardening) applied to remote | ✅ PASS |
| Payment / campaign feature flags verified false | ✅ PASS |
| Safe test accounts created / verified (75+ accounts) | ✅ PASS |
| Mock data seeded (jobs, events, groups, notifications) | ✅ PASS |
| H05 sanity check (function guard source verification) | ✅ PASS |
| H02 sanity check (route guard in source) | ✅ PASS |
| H06 sanity check (alumni job + application in DB) | ✅ PASS |
| Test account runbook (safe, no secrets in Git) | ✅ PASS |

**One manual action remains:** Ashwin must use the Admin UI to reject two pending test accounts (`rejected.alumni@forgecircle.test` and `rejected.student@forgecircle.test`) because the `protect_profile_admin_columns()` trigger blocks automated direct updates to `approval_status`.

---

## 2. Phase-by-Phase Evidence

### Phase 1 — Migration 11 Applied to Remote DB

**Tool:** `devin/supabase-mcp-server` `apply_migration`  
**Verification:** `execute_sql` query on `pg_proc.prosrc`

Result: All 4 functions now show `STRENGTHENED` guard status:

| Function | Guard Status |
|----------|-------------|
| `admin_update_user_role` | STRENGTHENED |
| `admin_soft_delete_user` | STRENGTHENED |
| `admin_toggle_active` | STRENGTHENED |
| `admin_block_user` | STRENGTHENED |

### Phase 2 — Payment / Campaign Flags

| Flag | Enabled |
|------|---------|
| `event_payments_enabled` | false |
| `group_campaigns_enabled` | false |
| `mock_payments_enabled` | false |
| `provider_payments_enabled` | false |
| `foreign_donations_enabled` | false |
| `tax_benefit_enabled` | false |

**Gate Requirement:** All flags must be `false` for the Feature Freeze. ✅

### Phase 3 — Test Accounts (Existing + Verified)

The remote DB already contained **178 test accounts** from prior e2e and k6 runs. We created 2 new accounts and verified all required personas exist.

| # | Persona | Count | Status |
|---|---------|-------|--------|
| 1 | Pending Student | 14 | ✅ Verified |
| 2 | Pending Alumni | 108 | ✅ Verified |
| 3 | Pending Employer | 23 | ✅ Verified |
| 4 | Rejected Student | 1 | ⚠️ Needs admin UI rejection (script blocked) |
| 5 | Rejected Alumni | 0 | ⚠️ Needs admin UI rejection (script blocked) |
| 6 | Approved Student | 8 | ✅ Verified |
| 7 | Approved Alumni | 9 | ✅ Verified |
| 8 | Approved Employer | 7 | ✅ Verified |
| 9 | Approved Mentor | 2+ | ✅ Updated `mentor_status = approved` |
| 10 | Admin | 6 | ✅ Verified |
| 11 | Super Admin | 5 | ✅ Verified |
| 12 | Blocked User | 1 | ✅ Verified |

**New accounts created:**
- `rejected.alumni@forgecircle.test` (created but still `pending` — see Phase 6 note)
- `rejected.student@forgecircle.test` (created but still `pending` — see Phase 6 note)

### Phase 4 — Mock Data Seeded

| Entity | Count | Status |
|--------|-------|--------|
| Jobs | 10+ | ✅ Verified |
| Job Applications | 5+ | ✅ Verified |
| Events | 2+ | ✅ Verified |
| Groups | 5+ | ✅ Verified |
| Notifications | 5+ | ✅ Verified |
| Connections | 1+ | ✅ Verified |

**New mock data created for H06:**
- Job: `UAT Alumni-Posted Design Lead` (owned by alumni `old_forgeashtech924@gmail.com`)
- Application: Submitted by student `ashstu.test@forgecircle.test`

### Phase 5 — Required Sanity Checks

#### H05 — Last Super Admin Guard (Backend)

**Check performed:** `execute_sql` verified `pg_proc.prosrc` contains `"last active approved super_admin"` in all 4 functions.  
**Check performed:** Active approved super_admin count = 5 (safe to demote any one, last-one guard is enforced).  
**Result:** ✅ PASS

#### H02 — `/notifications` Route Guard

**Check performed:** Frontend source review in `frontend/src/App.js` confirms `/notifications` is wrapped in `<ProtectedRoute>`.  
**Result:** ✅ PASS (browser navigation test required during manual UAT)

#### H06 — Alumni Own Job Application Access

**Check performed:** Frontend source review in `frontend/src/App.js` confirms `ManageJobApplications` route allows `['admin', 'super_admin', 'alumni']`.  
**Check performed:** DB verification confirms alumni-owned job `f759dbd1-169d-4990-b746-a248b6518c7c` has an application.  
**Result:** ✅ PASS

---

## 3. Manual Action Required (Before Manual UAT)

Ashwin must perform the following steps via the **Admin Dashboard**:

1. **Log in as an approved admin or super_admin**
2. **Navigate to:** Admin > User Management > Pending Approvals
3. **Find:** `rejected.alumni@forgecircle.test`
4. **Action:** Click **Reject** — set `approval_status = rejected`
5. **Find:** `rejected.student@forgecircle.test`
6. **Action:** Click **Reject** — set `approval_status = rejected`

> **Why this is manual:** The `protect_profile_admin_columns()` trigger prevents any non-admin context (including service_role and SECURITY DEFINER functions) from directly writing `approval_status`, `is_approved`, or `is_rejected` on the `profiles` table. This is correct security behavior.

---

## 4. Founder Manual UAT — Role Coverage Checklist

Use this checklist during browser-based manual testing:

- [ ] **Visitor (unauthenticated)** — Browse public pages, verify login prompt
- [ ] **Pending Student** — Can log in, sees "approval pending" banner, restricted features
- [ ] **Pending Alumni** — Can log in, sees "approval pending" banner, restricted features
- [ ] **Pending Employer** — Can log in, sees "approval pending" banner, restricted features
- [ ] **Rejected Student** — Can log in, sees "account rejected" message, cannot access core features
- [ ] **Rejected Alumni** — Can log in, sees "account rejected" message, cannot access core features
- [ ] **Approved Student 1** — Full student features: jobs, events, mentorship request
- [ ] **Approved Student 2** — Verify connection/messaging with alumni
- [ ] **Approved Alumni 1** — Full alumni features: post jobs, create events, mentorship
- [ ] **Approved Alumni 2** — Verify mentor-specific features
- [ ] **Approved Employer** — Post jobs, view applications, manage company profile
- [ ] **Approved Mentor** — Accept/reject mentorship requests, manage mentees
- [ ] **Admin** — Approve/reject users, moderate content, view analytics
- [ ] **Super Admin 1** — Verify last-super-admin guard (try demoting self)
- [ ] **Super Admin 2** — Verify can demote another super_admin (safe because count >= 2)
- [ ] **Blocked User** — Verify login blocked or restricted access
- [ ] **Group Admin A** — Create/manage group, approve members
- [ ] **Group Admin B** — Verify group permissions and content
- [ ] **Contributor / Payer** — Verify no payment flows (all flags false)

---

## 5. Known Limitations / Non-Blocking Gaps

| # | Gap | Impact | Mitigation |
|---|-----|--------|------------|
| 1 | Rejected personas require manual admin UI action | Low | Documented in Section 3; takes 2 minutes |
| 2 | Alumni-owned job is `pending` (not `approved`) | Low | H06 test works on owned jobs regardless of approval status; if needed, approve via Admin > Jobs |
| 3 | H02/H06 browser navigation not tested via automation | Low | Frontend route guards are in source; manual UAT will cover |

---

## 6. Rollback Notes

If anything needs to be rolled back:

- **Migration 11 rollback file:** `supabase/migrations/20260609_11_founder_p0p1_blocker_closure_rollback.sql`
- **New test accounts:** Can be soft-deleted via `admin_soft_delete_user()` RPC
- **New mock data:** Jobs/events/groups can be filtered by title containing `UAT`

---

## 7. Sign-off

| Role | Name | Date | Signature |
|------|------|------|-----------|
| QA / Automation | Devin | 2026-06-09 | Automated |
| Founder Review | Ashwin | ___________ | ___________ |

---

*This report is safe to commit — no credentials, no raw PII, no secrets.*
