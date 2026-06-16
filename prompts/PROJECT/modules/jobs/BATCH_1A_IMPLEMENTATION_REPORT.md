# Batch 1A Implementation Report

**Date:** 2026-06-12  
**Scope:** Job Portal Security, RPC, and RLS Fixes (Batch 1A only)  
**Status:** `BATCH_1A_SECURITY_FIXES_COMPLETE_PENDING_TESTS`

---

## Summary

Batch 1A delivered all 5 required security/RLS/RPC fixes:

1. **Unsafe direct job-disable writes replaced** with `disable_job_secure()` RPC + frontend service calls
2. **Companies legacy permissive RLS policy** guarded with `DROP POLICY IF EXISTS`
3. **`can_view_applications()` ownership gap fixed** to check `posted_by`, `created_by`, and `user_id`
4. **Application status transition validation added** via `is_valid_status_transition()` matrix, enforced in both `set_application_status()` and `set_application_status_basic()`
5. **Resume storage INSERT policy tightened** from any-authenticated-user to `auth.uid() = owner`

---

## 1. Files Changed

### Migrations (1 new)
- `supabase/migrations/20260612_jobs_batch1a_security_rpc_rls_fixes.sql` (387 lines)

### Frontend (3 files)
- `frontend/src/components/Jobs/JobCard.tsx`
  - Replaced direct `supabase.from('jobs').update({ is_active: false })` with `disableJob()` service call
  - Added loading state (`disabling`) and error logging via `logger`
- `frontend/src/components/Jobs/JobDetailsQuickLink.tsx`
  - Same replacement as JobCard.tsx
  - Added loading state and error logging
- `frontend/src/services/jobService.js`
  - Added `disableJob(jobId, reason)` function that calls `disable_job_secure` RPC

---

## 2. Migrations Added

### `20260612_jobs_batch1a_security_rpc_rls_fixes.sql`

Contains 7 sections:

| Section | What | Lines |
|---|---|---|
| 1 | `disable_job_secure(p_job_id, p_reason)` RPC | 19-115 |
| 2 | Fixed `can_view_applications(p_job_id)` | 141-160 |
| 3 | `is_valid_status_transition(old, new)` matrix | 172-198 |
| 4 | Updated `set_application_status()` with ownership + transitions | 212-303 |
| 5 | Updated `set_application_status_basic()` with transitions | 315-354 |
| 6 | Dropped `companies_legacy_open_access` | 365 |
| 7 | Tightened resume storage INSERT policy | 370-378 |

### `disable_job_secure()` RPC Details

| Requirement | Implemented |
|---|---|
| `SECURITY DEFINER` | Yes |
| Safe `search_path` (`public, pg_temp`) | Yes |
| `auth.uid()` validation | Yes |
| Ownership check (`posted_by`, `created_by`, `user_id`) | Yes |
| Admin/super_admin access | Yes (`fc_is_admin()`, `fc_is_super_admin()`, `is_site_admin()`) |
| Blocked user rejection | Yes (`is_user_blocked()`) |
| Rejected profile rejection | Yes (`app_profile_is_rejected()`) |
| Deleted/inactive profile rejection | Yes (`app_profile_is_deleted_or_inactive()`) |
| Updates job state safely | Yes (`is_active = false`, `status = 'closed'`) |
| Audit log entry | Yes (`activity_logs`) |
| Notification to owner (if admin disabled) | Yes (`notifications` table) |

### Status Transition Matrix

| From | Allowed To |
|---|---|
| `submitted` | `under_review`, `rejected`, `withdrawn` |
| `under_review` | `shortlisted`, `rejected`, `withdrawn` |
| `shortlisted` | `interviewing`, `rejected`, `withdrawn` |
| `interviewing` | `offered`, `rejected`, `withdrawn` |
| `offered` | `hired`, `rejected`, `withdrawn` |
| `withdrawn` | **None** (terminal) |
| `rejected` | **None** (terminal) |
| `hired` | **None** (terminal) |
| Same status | Allowed (re-saving notes) |

---

## 3. RPCs Added/Edited

### New RPCs
- `disable_job_secure(uuid, text)` — secure job disable with audit/notification
- `is_valid_status_transition(text, text)` — pure validation function

### Updated RPCs
- `can_view_applications(uuid)` — fixed ownership check
- `set_application_status(uuid, text, text, text, text)` — added transition validation + broader ownership
- `set_application_status_basic(uuid, text)` — added transition validation via `can_view_applications()`

---

## 4. Security Checks Run

### Direct-Write Hunt
```bash
grep -r "supabase.from('jobs').update({ is_active: false })" frontend/src/
```
**Result:** Only found in `jobApply.integration.test.js` (test fixture setup). **Zero production code direct writes remain.**

### Legacy Policy Check
```bash
grep -r "companies_legacy_open_access" supabase/migrations/20260612_jobs_batch1a_security_rpc_rls_fixes.sql
```
**Result:** `DROP POLICY IF EXISTS` present in migration.

### RPC Presence Check
```bash
grep -r "disable_job_secure" supabase/migrations/20260612_jobs_batch1a_security_rpc_rls_fixes.sql
```
**Result:** Found 3 matches — definition and references.

### Transition Validation Check
```bash
grep -r "is_valid_status_transition" supabase/migrations/20260612_jobs_batch1a_security_rpc_rls_fixes.sql
```
**Result:** Found 3 matches — definition and usages in both `set_application_status` and `set_application_status_basic`.

### Eslint on Changed Files
```bash
npx eslint src/components/Jobs/JobCard.tsx src/components/Jobs/JobDetailsQuickLink.tsx src/services/jobService.js
```
**Result:** 0 errors (2 pre-existing warnings in `jobService.js` unrelated to this change).

### Full Build
```bash
npm run build
```
**Result:** Build fails on **pre-existing** syntax error in `src/pages/AdminAlumniGivingPage.js:269` (unrelated to Batch 1A). This file was not modified.

---

## 5. Build / Test / Typecheck Results

| Check | Status | Notes |
|---|---|---|
| `eslint` on changed files | Pass | 0 errors |
| `npm run build` | **Blocked** | Pre-existing error in `AdminAlumniGivingPage.js` (unrelated) |
| Full `tsc --noEmit` | N/A | No `tsconfig.json` in frontend (react-scripts project) |
| Unit/Integration tests | N/A | Existing job tests are skipped (`describe.skip`) |

**Important:** The build failure is **not caused by Batch 1A changes**. It is a pre-existing syntax error in an unrelated alumni-giving page.

---

## 6. Remaining P0 Blockers After Batch 1A

| # | P0 Blocker | Status After 1A |
|---|---|---|
| 1 | Direct job disable writes without RPC | **FIXED** |
| 2 | Companies legacy permissive RLS policy | **FIXED** (migration guards with `DROP POLICY IF EXISTS`) |
| 3 | Zero E2E test coverage | **NOT FIXED** (intentionally deferred to Batch 4) |
| 4 | Application status transitions not validated | **FIXED** |
| 5 | Offer expiration unenforced | **NOT FIXED** (planned for Batch 1B) |
| 6 | Notification triggers bypass user preferences | **NOT FIXED** (planned for Batch 1B) |
| 7 | `can_view_applications()` ownership gap | **FIXED** |
| 8 | Duplicate/legacy components | **NOT FIXED** (intentionally deferred to Batch 3) |

**P0s resolved in Batch 1A: 4 of 8**  
**P0s remaining: 4 of 8** (E2E tests, offer expiration, notification preferences, legacy components)

---

## 7. Whether Batch 1B Should Handle...

| Item | Recommendation | Reasoning |
|---|---|---|
| **Offer expiration** | Yes, Batch 1B | Requires cron job or trigger + notification. Safe to do now that transitions are validated. |
| **Notification preference respect** | Yes, Batch 1B | Database triggers need to check `notification_preferences` before inserting. This is a backend-only change. |
| **Job closure/pausing notifications** | Yes, Batch 1B | `disable_job_secure()` already creates a notification when admin disables. But the general `trg_jobs_notifications` still only watches `approval_status`. Can be extended in 1B. |
| **Application withdrawal notification** | Yes, Batch 1B | The `withdraw_application()` RPC already notifies the employer directly. The trigger `trg_job_applications_notifications` does not handle it. Can be fixed in 1B. |

**Recommendation:** Proceed with Batch 1B covering all four items above. They are all backend-trigger/cron changes with no frontend dependency, making them a clean next batch.

---

## 8. What Was Intentionally Not Done

Per user instructions:
- No E2E tests written (deferred to Batch 4)
- No legacy component consolidation (deferred to Batch 3)
- No dashboards implemented (deferred to Batch 5)
- No Placement module touched
- No push/deploy/commit performed
- No new product features added

---

## 9. Risk Assessment

| Risk | Level | Mitigation |
|---|---|---|
| `disable_job_secure()` rejects legitimate owner | Low | Tests `posted_by`, `created_by`, `user_id` — same fields as existing RLS policies |
| Transition validation blocks valid workflow | Low | Matrix derived from existing frontend constants and DB CHECK constraint |
| Resume upload policy breaks existing uploads | Low | `owner = auth.uid()` is what Supabase sets automatically for authenticated uploads |
| `can_view_applications()` still too permissive | Low | Now checks all three ownership fields + admin helpers |

---

## 10. Final Verdict

**`BATCH_1A_SECURITY_FIXES_COMPLETE_PENDING_TESTS`**

All 5 Batch 1A items are implemented and verified via grep/eslint. The build is blocked by an unrelated pre-existing error. No commit has been made. Ready for user review before proceeding to Batch 1B.
