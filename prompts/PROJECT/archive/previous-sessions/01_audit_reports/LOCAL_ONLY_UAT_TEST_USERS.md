# ForgeCircle Stage 1 UAT Test Users

> LOCAL ONLY — DO NOT COMMIT

## Environment
- Frontend: http://localhost:3000
- Supabase Project: sjksibkuxvduuuvakwqx.supabase.co
- Branch: audit/existing-feature-db-gap-fixes-2025-06-07

## Shared Password
All test users below use: `E2E_TestPassword_123!`

## Required Roles (11 total)

| # | Role | Email | Password | DB State (profiles table) |
|---|------|-------|----------|---------------------------|
| 1 | anonymous | — | — | No session |
| 2 | pending student | e2e.pending@forgecircle.test | E2E_TestPassword_123! | `role='student'`, `approval_status='pending'`, `is_approved=false`, `is_active=true` |
| 3 | pending alumni | e2e.alumni1@forgecircle.test | E2E_TestPassword_123! | `role='alumni'`, `approval_status='pending'`, `is_approved=false`, `is_active=true`, `email_verified=false` |
| 4 | pending employer | **MISSING — need to create** | — | No pending employer exists in DB |
| 5 | approved student | e2e.student@forgecircle.test | E2E_TestPassword_123! | `role='student'`, `approval_status='approved'`, `is_approved=true`, `is_active=true`, `is_profile_complete=false` |
| 6 | approved alumni | e2e.alumni@forgecircle.test | E2E_TestPassword_123! | `role='alumni'`, `approval_status='approved'`, `is_approved=true`, `is_active=true`, `is_profile_complete=false` |
| 7 | approved employer | e2e.employer@forgecircle.test | E2E_TestPassword_123! | `role='employer'`, `approval_status='approved'`, `is_approved=true`, `is_active=true`, `is_profile_complete=false` |
| 8 | rejected user | e2e.rejected@forgecircle.test | E2E_TestPassword_123! | `role='student'`, `approval_status='rejected'`, `is_approved=false`, `is_active=true` |
| 9 | blocked/inactive user | e2e.blocked@forgecircle.test | E2E_TestPassword_123! | `role='student'`, `approval_status='approved'`, `is_approved=true`, `blocked_at` set, **but `is_active=true` — INCORRECT** |
| 10 | admin | e2e.admin@forgecircle.test | E2E_TestPassword_123! | `role='admin'`, `approval_status='approved'`, `is_approved=true`, `is_active=true`, `is_profile_complete=false` |
| 11 | super_admin | e2e.superadmin@forgecircle.test | E2E_TestPassword_123! | `role='super_admin'`, `approval_status='approved'`, `is_approved=true`, `is_active=true`, `is_profile_complete=false` |

## Data Issues Requiring Fix

1. **Blocked user is not actually blocked:** `e2e.blocked@forgecircle.test` has `blocked_at` set but `is_active=true`. The frontend `isBlocked` check requires `is_active=false`. **Approval needed to set `is_active=false`.**

2. **No pending employer exists:** All employer accounts (`e2e.employer`, `e2e.employer1`, `e2e.employer2`) have `approval_status='approved'`. Need to either repurpose one or create a new pending employer.

3. **All non-admin approved users have incomplete profiles:** `is_profile_complete=false` for all approved student, alumni, and employer accounts. This redirects them to `/complete-profile` instead of dashboard on login. **Approval needed to populate academic/company fields.**

## Notes
- These are for UAT only. Do not use in production.
- Email verified status varies; some test users were created without email verification.
- Do not share outside the core team.
