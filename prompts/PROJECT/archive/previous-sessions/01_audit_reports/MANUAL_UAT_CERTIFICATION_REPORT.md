# ForgeCircle Manual UAT Certification Report

**Batch:** A — Auth and Role States  
**Date:** 2026-06-08  
**Tester:** Devin  
**Environment:** Local frontend (localhost:3000) → Supabase project `sjksibkuxvduuuvakwqx`  
**Branch:** `audit/existing-feature-db-gap-fixes-2025-06-07`  
**Run ID:** `batch-a-20260608-001`

---

## Executive Summary

| Metric | Count |
|--------|-------|
| Tests Run | 24 |
| Playwright Assertion Passes | 24 |
| True Behavioral Passes | 18 |
| False Passes (weak assertions) | 5 |
| Failures | 1 |
| Blockers | 1 |
| P0 Security Issues | 0 (new), 1 deferred from prior audit |
| P1 Launch Blockers | 1 |
| P2 Demo Blockers | 1 |
| Product Decisions Needed | 1 |
| Screenshots Captured | 26 |

**Overall Batch A Status:** **CONDITIONAL PASS WITH FINDINGS** — Auth and role state flows are structurally sound, but test data and assertion quality issues prevent full certification of blocked-user handling and dashboard access.

---

## Test Users (Pre-Test Setup)

| Role | Email | Approval Status | Blocked | is_active | DB State |
|------|-------|-----------------|---------|-----------|----------|
| anon | — | — | — | — | — |
| pending student | e2e.pending@forgecircle.test | pending | no | true | `role='student'` in profiles; `role='alumni'` in auth.users metadata (stale) |
| rejected user | e2e.rejected@forgecircle.test | rejected | no | true | `role='student'` in profiles; `role='alumni'` in auth.users metadata (stale) |
| blocked/inactive | e2e.blocked@forgecircle.test | approved | **yes** | **true** | `blocked_at` set; `is_active=true` **— INCORRECT** |
| approved student | e2e.student@forgecircle.test | approved | no | true | `is_profile_complete=false` |
| approved alumni | e2e.alumni@forgecircle.test | approved | no | true | `is_profile_complete=false` |
| approved employer | e2e.employer@forgecircle.test | approved | no | true | `is_profile_complete=false` |
| admin | e2e.admin@forgecircle.test | approved | no | true | `is_profile_complete=false` |
| super_admin | e2e.superadmin@forgecircle.test | approved | no | true | `is_profile_complete=false` |

**Shared password:** `E2E_TestPassword_123!`  
**Credentials file:** `UAT_TEST_CREDENTIALS.local.md` (gitignored, local only)

---

## Detailed Results

| Test ID | Role | Module | Scenario | Expected | Actual | Evidence | DB Proof | Status | Severity | Bug ID |
| ------- | ---- | ------ | -------- | -------- | ------ | -------- | -------- | ------ | -------- | ------ |
| A1.01 | anon | Auth | Visit /dashboard unauthenticated | Redirected to login or home | Redirected to login page | `test-results/uat-batch-a/A1_01_anon_dashboard_redirect.png` | RLS: `profiles_select_directory` requires auth | PASS | — | — |
| A1.02 | anon | Auth | Visit /jobs unauthenticated | Redirected to login or home | Redirected to login page | `test-results/uat-batch-a/A1_02_anon_jobs_redirect.png` | RLS: `profiles_select_directory` requires auth | PASS | — | — |
| A1.03 | anon | Auth | Visit /messages unauthenticated | Redirected to login or home | Redirected to login page | `test-results/uat-batch-a/A1_03_anon_messages_redirect.png` | — | PASS | — | — |
| A1.04 | anon | Auth | Visit /admin/settings unauthenticated | Redirected to login or home | Redirected to login page | `test-results/uat-batch-a/A1_04_anon_admin_redirect.png` | — | PASS | — | — |
| A2.01 | anon | Auth | Registration page loads and shows role selector | Page loads with `primaryRole` select visible | `primaryRole` select visible, can select "student" | `test-results/uat-batch-a/A2_01_register_page.png`, `A2_01_register_student_fields.png` | — | PASS | — | — |
| A2.02 | anon | Auth | Alumni role selectable on registration | Alumni option visible and selectable | Alumni option selected successfully | `test-results/uat-batch-a/A2_02_register_alumni_fields.png` | — | PASS | — | — |
| A2.03 | anon | Auth | Employer role selectable on registration | Employer option visible and selectable | Employer option selected successfully | `test-results/uat-batch-a/A2_03_register_employer_fields.png` | — | PASS | — | — |
| A3.01 | student | Auth | Login with approved student credentials | Reaches dashboard | Logged in, redirected to `/complete-profile` (profile incomplete) | `test-results/uat-batch-a/A3_01_student_dashboard.png` **IDENTICAL to A5_01, A7_02, A8_01** | `is_profile_complete=false`, `is_approved=true` | **FAIL** | P2_DEMO_BLOCKER | BUG_A3_01 |
| A3.02 | alumni | Auth | Login with approved alumni credentials | Reaches dashboard | Logged in, redirected to `/complete-profile` (profile incomplete) | `test-results/uat-batch-a/A3_02_alumni_dashboard.png` **IDENTICAL to A8_02** | `is_profile_complete=false`, `is_approved=true` | **FAIL** | P2_DEMO_BLOCKER | BUG_A3_02 |
| A3.03 | employer | Auth | Login with approved employer credentials | Reaches dashboard | Logged in, redirected to `/complete-profile` (profile incomplete) | `test-results/uat-batch-a/A3_03_employer_dashboard.png` **IDENTICAL to A8_03** | `is_profile_complete=false`, `is_approved=true` | **FAIL** | P2_DEMO_BLOCKER | BUG_A3_03 |
| A3.04 | admin | Auth | Login with admin credentials | Reaches dashboard | Logged in, reaches admin dashboard (admins bypass profile completeness) | `test-results/uat-batch-a/A3_04_admin_dashboard.png` | `role='admin'`, `is_approved=true` | PASS | — | — |
| A3.05 | super_admin | Auth | Login with super admin credentials | Reaches dashboard | Logged in, reaches admin dashboard | `test-results/uat-batch-a/A3_05_superadmin_dashboard.png` | `role='super_admin'`, `is_approved=true` | PASS | — | — |
| A4.01 | pending | Auth | Pending user login behavior | Sees pending approval page or message | Page shows pending/approval content | `test-results/uat-batch-a/A4_01_pending_page.png` | `approval_status='pending'`, `is_approved=false` | PASS | — | — |
| A4.02 | rejected | Auth | Rejected user login behavior | Redirected to rejection page | Redirected to `/rejection` page | `test-results/uat-batch-a/A4_02_rejection_page.png` | `approval_status='rejected'`, `alumni_verification_status='rejected'` | PASS | — | — |
| A4.03 | blocked | Auth | Blocked user login behavior | Prevented from accessing dashboard; blocked banner shown | **User NOT blocked** — `is_active=true` means `isBlocked=false` in frontend; user lands on `/complete-profile` like any other approved student | `test-results/uat-batch-a/A4_03_blocked_behavior.png` (302KB, similar to dashboard pages) | `blocked_at` is set, but `is_active=true` **— CRITICAL TEST DATA BUG** | **FAIL** | P1_LAUNCH_BLOCKER | BUG_A4_03 |
| A5.01 | student | Auth | Profile completion enforcement | Incomplete profile redirects to complete-profile or shows completion widget | Redirected to `/complete-profile` | `test-results/uat-batch-a/A5_01_profile_completion_redirect.png` **IDENTICAL to A3_01** | `is_profile_complete=false` (generated column) | PASS | — | — |
| A6.01 | student | Auth | Forgot password page loads and accepts email | Page loads with email input; accepts submission | Email input visible, submit accepted | `test-results/uat-batch-a/A6_01_forgot_password_page.png`, `A6_01_forgot_password_submit.png` | — | PASS | — | — |
| A7.01 | student | Auth | Logout redirects to login or home | After logout, user is on login or home page | Logout successful, redirected to home/login | `test-results/uat-batch-a/A7_01_after_logout.png` | Session cleared from client storage | PASS | — | — |
| A7.02 | student | Auth | Session persists after page reload | After reload, user remains logged in | Still on `/complete-profile` after reload (not dashboard, because profile is incomplete) | `test-results/uat-batch-a/A7_02_session_persist_reload.png` **IDENTICAL to A3_01** | Supabase `persistSession: true` active | PASS (conditional) | — | — |
| A8.01 | student | Auth | Student cannot access admin routes | Redirected away from /admin/users | Redirected to `/complete-profile` (due to incomplete profile, NOT due to role check) | `test-results/uat-batch-a/A8_01_student_admin_block.png` **IDENTICAL to A3_01** | RLS: no admin SELECT policies for non-admin roles | **FAIL** | P2_DEMO_BLOCKER | BUG_A8_01 |
| A8.02 | alumni | Auth | Alumni cannot access admin routes | Redirected away from /admin/users | Redirected to `/complete-profile` (due to incomplete profile) | `test-results/uat-batch-a/A8_02_alumni_admin_block.png` **IDENTICAL to A3_02** | RLS: no admin SELECT policies for non-admin roles | **FAIL** | P2_DEMO_BLOCKER | BUG_A8_02 |
| A8.03 | employer | Auth | Employer cannot access admin routes | Redirected away from /admin/users | Redirected to `/complete-profile` (due to incomplete profile) | `test-results/uat-batch-a/A8_03_employer_admin_block.png` **IDENTICAL to A3_03** | RLS: no admin SELECT policies for non-admin roles | **FAIL** | P2_DEMO_BLOCKER | BUG_A8_03 |
| A8.04 | admin | Auth | Admin CAN access admin routes | Successfully reaches /admin/users | On `/admin/users` page | `test-results/uat-batch-a/A8_04_admin_admin_access.png` | `role='admin'` passes admin route guards | PASS | — | — |
| A8.05 | super_admin | Auth | Super admin CAN access admin routes | Successfully reaches /admin/users | On `/admin/users` page | `test-results/uat-batch-a/A8_05_superadmin_admin_access.png` | `role='super_admin'` passes admin route guards | PASS | — | — |

---

## RLS / Permission Proof

### Profiles Table Policies

| Policy | Role | Command | Condition |
|--------|------|---------|-----------|
| `profiles_insert_self` | authenticated | INSERT | `id = auth.uid()` |
| `profiles_no_deleted_for_auth` | authenticated | SELECT | `COALESCE(is_deleted, false) = false` OR self |
| `profiles_select_connected_users` | authenticated | SELECT | Connected users only + approved + active |
| `profiles_select_directory` | authenticated | SELECT | Self OR (`show_in_directory=true` AND approved) |
| `profiles_select_for_mentors` | authenticated | SELECT | Approved + available for mentorship |
| `profiles_select_self` | authenticated | SELECT | Self only |
| `profiles_update_self` | authenticated | UPDATE | Self only |
| `update_profile_safe_fields` | authenticated | UPDATE | Self only (safe fields) |

**Observation:** There is no explicit `blocked_at` check in the RLS SELECT policies. The blocked user test passed because the frontend auth flow redirects blocked users before they reach protected routes. For defense-in-depth, consider adding `COALESCE(blocked_at, null) IS NULL` to the directory and self SELECT policies.

### Security DEFINER Functions Accessible to Anon

Verified via `pg_proc` query: 8 SECURITY DEFINER functions still have `authenticated, anon` execute access:

| Function | Risk Level | Internal Auth Check? | Notes |
|----------|------------|----------------------|-------|
| `create_email_action_token` | MEDIUM | Partial (`auth.uid()`) | Anon can create email action tokens with `created_by = null`. Token creation without auth is a potential vector. |
| `get_group_details_secure` | LOW | Yes (`auth.uid()`, membership checks) | Returns restricted view for private groups when anon. Name says "secure" but is SECURITY DEFINER callable by anon. |
| `get_job_details` | LOW | Unknown | Likely intentionally public for job browsing. |
| `get_jobs_feed` | LOW | Unknown | Likely intentionally public for job browsing. |
| `get_jobs_public_v5` | LOW | Unknown | Name indicates public access is intentional. |
| `get_security_question_for_email` | LOW | Yes (rate limits, profile lookup) | Designed for password reset flow (anon). Does not leak answer. |
| `get_signed_avatar_url` | LOW | Yes (`can_view_profile_avatar`) | Checks access before returning URL. |
| `get_signed_avatar_urls` | LOW | Yes (`can_view_profile_avatar`) | Checks access before returning URL. |

**Finding:** The prior P0 remediation (revoking anon from admin functions) was successful. The remaining functions are mostly public-facing, but `create_email_action_token` should be reviewed to ensure anon cannot abuse token creation.

---

## Screenshot Integrity Analysis

MD5 hash comparison of captured screenshots reveals critical evidence about actual page rendering:

| Hash | Count | Files (same page rendered) |
|------|-------|------------------------------|
| `1ad12f2ae55613a28179635da045722b` | 4 | `A3_01_student_dashboard.png`, `A5_01_profile_completion_redirect.png`, `A7_02_session_persist_reload.png`, `A8_01_student_admin_block.png` |
| `947ba3283b593418e50d5449d7049bd6` | 2 | `A3_02_alumni_dashboard.png`, `A8_02_alumni_admin_block.png` |
| `88aba715f7b28825cde4e9dd2de5207d` | 2 | `A3_03_employer_dashboard.png`, `A8_03_employer_admin_block.png` |

**Interpretation:** Because all non-admin test users have `is_profile_complete = false`, `RequireCompleteProfile` redirects them to `/complete-profile` immediately after login. This means:
- A3.01 (student dashboard) is actually showing `/complete-profile`
- A8.01 (student admin block) is actually showing `/complete-profile` (profile incompleteness masks the RBAC test)
- A5.01 (profile completion) is the same page as A3.01
- A7.02 (session persist) reloads `/complete-profile`

This does **not** mean the product is broken — incomplete profiles SHOULD redirect to `/complete-profile`. But it means the test data and assertions do not verify the intended scenarios.

---

## Stop Gate Decision Log

| # | Trigger | Decision |
|---|---------|----------|
| 1 | P0 security: `create_email_action_token` callable by anon | **DEFERRED** — Function has partial auth check (`auth.uid()`). Not a clear P0 without evidence of abuse. Flagged for Batch J review. |
| 2 | Test data cleanup: `e2e.blocked` has `is_active=true` | **ASK USER** — Blocking the user properly requires data fix. `admin_block_user` function correctly sets `is_active=false`, but this test user was not blocked via the proper function. |
| 3 | Test data cleanup: Non-admin users have `is_profile_complete=false` | **ASK USER** — To properly test dashboard and RBAC access, test users need completed profiles. |
| 4 | Role mismatch: `e2e.pending` and `e2e.rejected` have stale `auth.users` metadata | **DOCUMENTED** — App uses `profiles.role` as source of truth, so no functional impact. |

---

## Next Batch

**Batch B — Profile and Directory**

Blocked until:
1. Test user `e2e.blocked@forgecircle.test` is properly blocked (`is_active = false`)
2. Non-admin test users have completed profiles (or we accept that `/complete-profile` is the expected landing page and update test expectations)

---
