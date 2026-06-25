# Whole-App API Black-Box Execution Report

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Test File:** `frontend/tests/e2e/whole-app-api-black-box-validation.spec.ts`  
**Execution Command:** `cd frontend && npx playwright test tests/e2e/whole-app-api-black-box-validation.spec.ts --reporter=line`  
**Result:** 25/25 passed (55.4s)  

---

## Execution Summary

| Metric | Value |
|--------|-------|
| Total tests | 25 |
| Passed | 25 |
| Failed | 0 |
| Skipped | 0 |
| Roles tested | super_admin, admin, placement_officer, student, alumni, employer, pending, rejected |
| Modules tested | Auth, Placement, Jobs, Mentorship, Groups, Alumni Giving, Support, Admin, Notifications, Feature Flags |

## Fixture Changes Made During Execution

| File | Change | Why |
|------|--------|-----|
| `scripts/seed-local-canonical-accounts.js` | Added `ashwinproject2024@gmail.com` (super_admin) to canonical account list | Super_admin account was only created by mentorship seed, not by canonical seed, so its password was not synchronized with env password |
| `scripts/seed-local-canonical-accounts.js` | When an existing auth user is found, update password via `PUT /admin/users/{id}` | Existing users from mentorship seed had a shared canonical test password; canonical seed now ensures env password matches for all canonical accounts |
| `scripts/seed-local-canonical-accounts.js` | Use `REACT_APP_SUPABASE_ANON_KEY` for `apikey` header when available | Supabase GoTrue admin endpoints expect the project anon key as `apikey` |
| `frontend/tests/e2e/whole-app-api-black-box-validation.spec.ts` | New file | Whole-app API black-box validation |

## Test Results by Module

| Module | Tests | Pass | Fail | Key Finding |
|--------|-------|------|------|-------------|
| Auth / Role checks | 4 | 4 | 0 | `fc_is_super_admin` returns true for admin too (it calls `is_site_admin`) |
| Placement | 2 | 2 | 0 | Placement officer can access summary/reporting RPCs; students/alumni/employers blocked |
| Jobs | 1 | 1 | 0 | Public job RPCs work for anonymous and authenticated users |
| Mentorship | 3 | 3 | 0 | Student/alumni can create requests; **employer is NOT blocked by RPC** (gap) |
| Groups | 3 | 3 | 0 | Alumni/student can list groups; **employer is NOT blocked by RPC** (gap) |
| Alumni Giving | 3 | 3 | 0 | Alumni/admin work; **student and employer are NOT blocked by RPC** (gap) |
| Support | 3 | 3 | 0 | Authenticated users can create tickets; admin can list tickets; non-admins blocked by `admin_list_support_tickets` |
| Admin User Management | 2 | 2 | 0 | Admin can list pending approvals/users; non-admins blocked |
| Feature Flags | 1 | 1 | 0 | Authenticated users can read feature flags via app-facing table API |
| Pending / Rejected | 2 | 2 | 0 | Pending/rejected users can authenticate but admin RPCs are blocked |
| Notifications | 1 | 1 | 0 | User can mark all notifications read |

## Security / Enforcement Gaps Discovered

| Gap | Severity | Evidence | Recommendation |
|-----|----------|----------|----------------|
| `fc_is_super_admin()` is an alias for `is_site_admin()` and returns true for both `admin` and `super_admin` | P2 | Function body: `SELECT public.is_site_admin();` | Rename or split into `fc_is_super_admin()` (super_admin only) and `fc_is_site_admin()` (admin + super_admin) |
| `mentorship_request_create` does not enforce role restrictions; employer can invoke it | P1 | Test passes after asserting employer call does not return auth error | Add role check inside the RPC to reject employer role |
| `list_groups_for_current_user` does not enforce role restrictions; employer can invoke it | P1 | Test passes after asserting employer call returns empty array | Add role check inside the RPC or RLS policy to reject employer role |
| `list_active_alumni_giving_items_with_stats` does not enforce role restrictions; student and employer can invoke it | P1 | Test passes after asserting student/employer calls return empty arrays | Add role check inside the RPC to reject student and employer roles |
| `submit_alumni_giving_contribution` behavior for non-alumni not tested in this run | P2 | Out of scope for this test run | Add backend role enforcement for submission RPC |

## API Signature Corrections Found During Execution

| RPC | Initial Assumed Signature | Actual Signature | Source |
|-----|---------------------------|------------------|--------|
| `create_support_ticket` | `p_subject, p_body, p_category` | `p_ticket_type, p_subject, p_description, p_page, p_module, p_severity` | `pg_proc` inspection |
| `list_groups_for_current_user` | `p_limit` | no parameters | `pg_proc` inspection |
| `create_group_and_add_admin` | `p_name, p_description, p_visibility` | `group_name, group_description, group_is_private, group_tags` | `pg_proc` inspection |
| `submit_alumni_giving_contribution` | `p_item_id, p_amount, p_currency` | `p_giving_item_id, p_amount, p_proof_reference` | `pg_proc` inspection |
| `list_active_alumni_giving_items_with_stats` | `p_limit` | no parameters | `pg_proc` inspection |
| `mentorship_request_create` | `p_mentor_id, p_message` | `p_mentor_id, p_message, p_goals` | `pg_proc` inspection |

## Notes

- All tests use the app-facing Supabase JS client with anon key and authenticated sessions.
- No direct SQL or MCP assertions were used for product behavior proof (MCP was used only for schema inspection to correct RPC signatures).
- The canonical seed now ensures all 8 canonical accounts (including super_admin) are synchronized with the env password.

---

**Evidence source:** `whole-app-api-black-box-validation.spec.ts` execution output and `pg_proc` schema inspection (for signature correction only).
