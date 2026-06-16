# P4 03 — Demo Account Verification

**Date:** 2026-06-07
**Phase:** 3
**Status:** VERIFIED — All 7 E2E accounts confirmed in database

---

## Account Status

| Role | Email | Account Exists | Approved | Active | Not Blocked | Profile Complete | Demo Data Ready | Notes |
|------|-------|---------------|----------|--------|-------------|-----------------|---------------|-------|
| **super_admin** | e2e.superadmin@forgecircle.test | Yes | Yes | Yes | Yes | Yes (full_name) | — | Verified |
| **admin** | e2e.admin@forgecircle.test | Yes | Yes | Yes | Yes | Yes (full_name) | — | Verified |
| **alumni** | e2e.alumni@forgecircle.test | Yes | Yes | Yes | Yes | Yes (full_name) | — | Verified |
| **student** | e2e.student@forgecircle.test | Yes | Yes | Yes | Yes | Yes (full_name) | — | Verified |
| **employer** | e2e.employer@forgecircle.test | Yes | Yes | Yes | Yes | Yes (full_name) | — | Verified |
| **pending** | e2e.pending@forgecircle.test | Yes | **No** | Yes | Yes | No (empty full_name) | — | Pending approval (good for demo) |
| **rejected** | e2e.rejected@forgecircle.test | Yes | **No** | Yes | Yes | No (empty full_name) | — | Pending approval (may need reject status) |

---

## Findings

### Accounts in Good State (5/7)

| Account | Status | Use in Demo |
|---------|--------|-------------|
| e2e.superadmin@forgecircle.test | approved, active, not blocked | **Primary admin demo** |
| e2e.admin@forgecircle.test | approved, active, not blocked | **Secondary admin demo** |
| e2e.alumni@forgecircle.test | approved, active, not blocked | **Alumni demo** |
| e2e.student@forgecircle.test | approved, active, not blocked | **Student demo** |
| e2e.employer@forgecircle.test | approved, active, not blocked | **Employer demo** |

### Accounts Needing Attention (2/7)

| Account | Issue | Recommendation |
|---------|-------|---------------|
| e2e.pending@forgecircle.test | approval_status = `pending`, empty full_name | **Keep as-is** — useful for demonstrating pending approval flow |
| e2e.rejected@forgecircle.test | approval_status = `pending` (not `rejected`), empty full_name | **May need fix** — if you want to demonstrate rejected user flow, this account should have `approval_status = 'rejected'` and `is_active = false` |

---

## Demo Role Coverage

| Role | Account | Coverage | Status |
|------|---------|----------|--------|
| super_admin | e2e.superadmin@forgecircle.test | Full admin + system access | Ready |
| admin | e2e.admin@forgecircle.test | Standard admin | Ready |
| student | e2e.student@forgecircle.test | Student features | Ready |
| alumni | e2e.alumni@forgecircle.test | Alumni features | Ready |
| employer | e2e.employer@forgecircle.test | Employer features | Ready |
| mentor | — | Mentor profile + requests | **No dedicated mentor account** |
| pending user | e2e.pending@forgecircle.test | Pending approval flow | Ready |

---

## Mentor Path Gap

**Finding:** No dedicated E2E mentor account exists.

**Options:**
1. Use `e2e.alumni@forgecircle.test` and register as mentor (alumni can become mentors)
2. Create a separate `e2e.mentor@forgecircle.test` account
3. Accept that mentor path may need manual setup during demo

**Recommendation:** Option 1 is simplest — use the alumni account to demonstrate mentor registration and mentorship request flow.

---

## Passwords

Passwords are defined in `frontend/.env.e2e.example`:
- All E2E accounts: `E2E_TestPassword_123!`

**Do not expose passwords in public documentation.**

---

## Demo Account Verification Status

| Check | Result |
|-------|--------|
| super_admin account exists and active | **PASS** |
| admin account exists and active | **PASS** |
| student account exists and active | **PASS** |
| alumni account exists and active | **PASS** |
| employer account exists and active | **PASS** |
| pending account exists (for approval demo) | **PASS** |
| No accounts are blocked | **PASS** |
| No accounts are soft-deleted | **PASS** |

---

## Next Step

Proceed to **Phase 4 — E2E/Demo Data Cleanup Decision**.
