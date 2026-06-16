# ForgeCircle Manual UAT Test Credentials (LOCAL ONLY — DO NOT COMMIT)

> This file is intentionally in `.gitignore`. Never commit it.

## Test Environment
- Frontend: http://localhost:3000
- Supabase Project: sjksibkuxvduuuvakwqx.supabase.co

## Shared Test Password
All pre-seeded E2E test users use: `E2E_TestPassword_123!`

## Role Matrix

| Role | Email | Password | Expected State |
|------|-------|----------|----------------|
| anon | — | — | No session |
| pending student | e2e.pending@forgecircle.test | E2E_TestPassword_123! | `approval_status = pending`, `role = student` |
| rejected user | e2e.rejected@forgecircle.test | E2E_TestPassword_123! | `approval_status = rejected`, `role = student` |
| blocked/inactive | e2e.blocked@forgecircle.test | E2E_TestPassword_123! | `blocked_at = set`, `role = student` |
| approved student | e2e.student@forgecircle.test | E2E_TestPassword_123! | `approval_status = approved`, `role = student` |
| approved alumni | e2e.alumni@forgecircle.test | E2E_TestPassword_123! | `approval_status = approved`, `role = alumni` |
| approved employer | e2e.employer@forgecircle.test | E2E_TestPassword_123! | `approval_status = approved`, `role = employer` |
| admin | e2e.admin@forgecircle.test | E2E_TestPassword_123! | `role = admin` |
| super_admin | e2e.superadmin@forgecircle.test | E2E_TestPassword_123! | `role = super_admin` |

## Notes
- These users are for manual UAT only.
- Do not use for production or share outside the core team.
- If states drift during testing, run the reset script.
