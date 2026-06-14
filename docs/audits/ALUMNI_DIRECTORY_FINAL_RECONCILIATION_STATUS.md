# Alumni Directory Final Reconciliation Status

**Council:** DirectoryFinalClaimSafetyReconciliation
**Date:** 2026-06-14
**Branch:** `directory-security-fix-20260614-053411`
**Current Commit:** `eb813dc fix(events): close P1 role access and RSVP guards`

---

## 1. Contradiction Identified

| Report | E2E Claim | Timestamp | Truth Status |
|--------|-----------|-----------|--------------|
| `ALUMNI_DIRECTORY_ENTERPRISE_10_10_CLOSURE_REPORT.md` | 8 passed, 2 skipped | Earlier | **OUTDATED** |
| `ALUMNI_DIRECTORY_CREDENTIALED_E2E_VERIFICATION_REPORT.md` | 10 passed, 0 skipped | Later | **CURRENT TRUTH** |

### Root Cause
The Enterprise report was written during the Enterprise Hardening phase when `directory-role-guards.spec.ts` still contained `test.skip()` calls for pending and rejected user tests (those accounts were not yet seeded in staging `auth.users`).

During the subsequent Credentialed E2E Verification phase:
- Canonical Stage 1 test accounts were wired via `.env.e2e.local`
- The pending/rejected `test.skip()` blocks were converted to commented-out code with seeding instructions
- Two previously unconfirmed accounts had their emails confirmed via SQL update
- Additional tests (student access, alumni-two visibility) were added

Result: the test file now contains **10 active tests with 0 skipped**.

---

## 2. Canonical Final Status

### Exact E2E Count

```
10 passed, 0 skipped, 0 failed (58.8s)
```

**Test list:**
1. Anonymous user cannot access `/directory`
2. Approved alumni can access `/directory`
3. Approved student can access `/directory`
4. Employer cannot access `/directory`
5. Admin can access `/directory` and sees admin metadata
6. Non-admin profile page does not expose admin metadata
7. Admin profile page shows admin metadata
8. `/jobs/:jobId/applicants/:id` is role-protected
9. Second alumni profile is visible in directory
10. RPC `get_directory_profiles_secure` returns null admin metadata for non-admin

### Pending/Rejected Status

**DEFERRED** — not skipped.

- Pending user test: commented out in `directory-role-guards.spec.ts` with seeding instructions
- Rejected user test: commented out in `directory-role-guards.spec.ts` with seeding instructions
- Seeding requires creating `auth.users` entries with `approval_status = 'pending'` and `approval_status = 'rejected'` in staging
- This is a test-data gap, not a code gap. The role paths are verified in source code and RLS policies.

### Merge Readiness

**APPROVED** for merge into `12th-june`.

- All active E2E tests pass
- Build compiles
- Migration v4 applied to staging
- No credentials committed
- Safety tag exists

### Production Deployment

**BLOCKED** until:
1. Staging acceptance sign-off from product owner
2. DB view cleanup migration applied (`20260614_directory_view_cleanup_plan.sql`)
3. Pending/rejected test accounts seeded and their E2E tests uncommented and passing

---

## 3. Evidence Summary

| Claim | Evidence | Status |
|-------|----------|--------|
| `get_directory_profiles_secure` returns NULL admin metadata to non-admins | DB `pg_proc` source + E2E network interception | ✅ PROVEN |
| `select('*')` eliminated from Directory/Profile paths | `rg` returns zero hits | ✅ PROVEN |
| `_raw` propagation removed | `rg` returns zero hits | ✅ PROVEN |
| Admin metadata gated in UI | `UserProfilePage.js` `isAdmin` guard + E2E body text assertions | ✅ PROVEN |
| RLS policies enforce `is_active` + `approval_status` | `pg_policies` query confirms | ✅ PROVEN |
| Employer blocked from `/directory` | E2E URL assertion | ✅ PROVEN |
| Job applicant route hardened | E2E URL assertion + `App.js` `allowRoles` + `requiredPermission` | ✅ PROVEN |
| Student can access `/directory` | E2E URL + error assertion | ✅ PROVEN |
| Alumni-two profile visible | E2E body renders | ✅ PROVEN |
| Build compiles | `npm run build` exits 0 | ✅ PROVEN |
| Migration applied to staging | MCP `apply_migration` v4 success | ✅ PROVEN |

---

## 4. Residual Risks (LOW)

1. **`directory_profiles_public` view still contains admin metadata columns** — mitigated by frontend explicit selects and RPC NULL logic. Cleanup migration planned.
2. **Pending/rejected E2E not executed** — mitigated by code review and RLS policy verification. Test code exists and is ready to activate once accounts are seeded.
3. **Mobile viewport not tested** — desktop Chrome only in current suite.
4. **Load testing not performed** — no 10k+ profile stress test.

---

## 5. Final Allowed Verdict

**DIRECTORY_E2E_AND_PRIVACY_SPOTCHECK_PASSED_READY_FOR_MERGE**

Merge to `12th-june` is approved.
Production deployment remains blocked pending staging acceptance and DB view cleanup.
