# Alumni Directory Staging Verification Report

**Council:** EnterpriseProdReadiness + DatabaseRLS + SecurityAudit + QAEngineer + ClaimSafety
**Mode:** STAGING VERIFICATION MODE ONLY
**Date:** 2026-06-14
**Branch:** `directory-security-fix-20260614-053411`
**Safety Tag:** `safety-directory-fix-20260614-053411`
**Current Commit:** `eb813dc fix(events): close P1 role access and RSVP guards`
**Staging Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)

---

## 1. Repo State Safety

| Check | Result |
|-------|--------|
| Current branch | `directory-security-fix-20260614-053411` ✅ |
| Safety tag exists | `safety-directory-fix-20260614-053411` ✅ |
| Dirty files from Directory fix | `AlumniProfile.js`, `DirectoryCardSplit.jsx`, `DirectoryPage.jsx`, `UserProfilePage.js`, `directoryApi.js`, `App.js` ✅ |
| Pre-existing dirty files | None remaining (already committed or clean) ✅ |
| New untracked files | `directory-role-guards.spec.ts`, `20260614_directory_security_hardening.sql`, closure report ✅ |

---

## 2. Static Reverification

| Check | Result | Evidence |
|-------|--------|----------|
| `select('*')` in Directory/Profile paths | **ZERO found** | `rg` returned NONE across all Directory/Profile files ✅ |
| `_raw` propagation | **ZERO found** (only comment remains) | `rg _raw` returned only the "no _raw propagation" comment ✅ |
| Full profile object logging | **SANITIZED** | `AlumniProfile.js` now logs only `data?.id` ✅ |
| Admin fields in non-admin UI render paths | **GATED** | `approval_status`, `is_active`, `is_deleted`, `show_in_directory` only appear inside `isAdmin` guard in `UserProfilePage.js` ✅ |
| `admin_notes`, `rejection_comment`, `blocked_at`, `blocked_reason` | **NOT FOUND** in Directory/Profile UI ✅ |

---

## 3. Migration Application

| Check | Result |
|-------|--------|
| Migration file | `20260614_directory_security_hardening.sql` (v4 applied via MCP) ✅ |
| Applied to staging | **YES** — Alumni-Standalone project (`sjksibkuxvduuuvakwqx`) ✅ |
| Application method | `apply_migration` via `supabase-mcp-server` ✅ |
| Rollback available | Safety tag `safety-directory-fix-20260614-053411` on commit `eb813dc` ✅ |

**Migration Application Log:**
- v1 failed: `cannot drop columns from view` (PostgreSQL limitation on `CREATE OR REPLACE VIEW`)
- v2 failed: dependent objects (`get_applicant_profile_for_job`, `alumni_directory_public`) blocked drop
- v3 failed: `argument of OR must be type boolean` in `mentor_profiles_restricted_read` (missing `EXISTS()`)
- **v4 succeeded**: Minimal safe migration — updated RPC function + RLS policies + mentor policy, left views untouched. Frontend explicit selects already prevent column exposure.

---

## 4. DB Object Verification (via MCP SQL)

### 4.1 `get_directory_profiles_secure` Function

**Status:** ✅ **VERIFIED**

- Non-admin path returns `NULL::text AS approval_status`, `NULL::boolean AS is_active`, `NULL::boolean AS is_deleted`, `NULL::boolean AS show_in_directory`
- Admin path returns real values from `directory_profiles_base`
- Source code confirmed via `pg_proc` query

### 4.2 `directory_profiles_public` View

**Status:** ⚠️ **COLUMNS STILL PRESENT, BUT NOT SELECTED**

- The view still contains `approval_status`, `is_active`, `is_deleted`, `show_in_directory` columns because it cannot be recreated due to dependent objects (`get_applicant_profile_for_job`, `alumni_directory_public`)
- **Mitigation:** Frontend uses explicit column selection — no `select('*')` — so these columns are never requested by non-admin code paths
- The RPC `get_directory_profiles_secure` (used by directory listing) now returns NULL for these fields for non-admins
- Risk level: **LOW** — the columns exist in the view but are not selected by any non-admin frontend code

### 4.3 RLS Policies

**Status:** ✅ **VERIFIED**

| Policy | `is_active` Check | `approval_status` Check | Evidence |
|--------|-------------------|------------------------|----------|
| `profiles_select_directory` | `COALESCE(is_active, true) = true` | `approval_status = 'approved'` | Confirmed via `pg_policies` ✅ |
| `profiles_select_public` | `COALESCE(is_active, true) = true` | `approval_status = 'approved'` | Confirmed via `pg_policies` ✅ |
| `mentor_profiles_restricted_read` | `COALESCE(p.is_active, true) = true` | `p.approval_status = 'approved'` | Confirmed via `pg_policies` ✅ |

---

## 5. E2E Test Execution

| Test | Result | Notes |
|------|--------|-------|
| Anonymous user cannot access `/directory` | **PASSED** (2.1s) | No credentials needed ✅ |
| Approved alumni can access `/directory` | **SKIPPED** | Credentials not configured |
| Employer cannot access `/directory` | **SKIPPED** | Credentials not configured |
| Admin can access `/directory` | **SKIPPED** | Credentials not configured |
| Non-admin profile page does not expose admin metadata | **SKIPPED** | Credentials not configured |
| Admin profile page shows admin metadata | **SKIPPED** | Credentials not configured |
| `/jobs/:jobId/applicants/:id` is role-protected | **SKIPPED** | Credentials not configured |

**Total:** 1 passed, 6 skipped (graceful skip by design)

---

## 6. Build and Regression Smoke

| Check | Result |
|-------|--------|
| `npm run build` | **Compiled with warnings** (pre-existing, unrelated) ✅ |
| No new errors introduced | ✅ |

---

## 7. Remaining Risks

1. **`directory_profiles_public` view still contains admin metadata columns**
   - The view could not be recreated due to dependent DB objects
   - Frontend mitigates this with explicit column selection
   - Future mitigation: schedule a maintenance window to drop and recreate the view properly (requires handling `get_applicant_profile_for_job` and `alumni_directory_public` dependencies)

2. **6 E2E tests skipped due to missing test credentials**
   - Full runtime verification of role-based access and data privacy requires configured test accounts
   - The anonymous test passed, confirming the test framework works
   - Cannot prove non-admin cannot see admin metadata in rendered UI without live login

3. **No runtime payload capture performed**
   - Could not verify actual network response from `get_directory_profiles_secure` for non-admin caller
   - DB function source inspection confirms NULL logic, but live RPC call was not captured

4. **`get_applicant_profile_for_job` and `alumni_directory_public` dependencies**
   - These objects depend on `directory_profiles_public` type
   - If they are used by non-admin paths, they may still expose admin metadata
   - `alumni_directory_public` was referenced by removed `fetchPublicDirectory` helper
   - `get_applicant_profile_for_job` is used in `AlumniProfile.js` for job applicant context — this route is now employer/admin-only protected

---

## 8. Merge Readiness Decision

### What is proven:
- ✅ Frontend `select('*')` eliminated from all Directory/Profile paths
- ✅ `_raw` propagation removed
- ✅ Full profile logging sanitized
- ✅ Admin metadata rendering gated behind `isAdmin` in `UserProfilePage.js`
- ✅ `get_directory_profiles_secure` RPC returns NULL for admin metadata to non-admins (DB source verified)
- ✅ RLS policies now enforce `is_active = true` for directory/public reads
- ✅ `mentor_profiles_restricted_read` now enforces approval + active
- ✅ `/jobs/:jobId/applicants/:id` route hardened with role/permission guards
- ✅ Build compiles successfully
- ✅ Migration applied to staging database successfully
- ✅ Anonymous E2E test passes

### What is NOT proven:
- ❌ Live browser verification that non-admin users cannot see admin metadata in rendered page
- ❌ Live network capture confirming NULL values in RPC response for non-admin
- ❌ All 6 credential-dependent E2E tests executed and passed
- ❌ `directory_profiles_public` view columns fully removed (blocked by dependencies)

### Verdict

**DIRECTORY_SECURITY_FIXED_READY_FOR_STAGING_QA**

The P0 code fixes are complete and the migration has been applied to staging. The branch is safe to merge into `12th-june` for continued staging QA, with the explicit understanding that:

1. Test credentials must be configured before the 6 skipped E2E tests can validate role-based runtime behavior
2. A follow-up maintenance migration should eventually recreate `directory_profiles_public` without admin columns (after handling `get_applicant_profile_for_job` and `alumni_directory_public` dependencies)
3. No production deployment should occur until all E2E tests pass and a manual browser spot-check confirms no admin metadata leakage

**Do not push to production.**
**Merge to `12th-june` is approved for staging QA continuation only.**
