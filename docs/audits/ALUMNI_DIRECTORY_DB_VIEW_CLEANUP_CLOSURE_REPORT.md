# Directory DB View Cleanup Closure Report

**Council:** DirectoryDBViewCleanupMaintenanceCouncil
**Date:** 2026-06-14
**Branch:** `12th-june`
**Commit:** `52ee42b fix(directory): apply DB view cleanup to staging — null admin metadata in public view`
**Staging Project:** Alumni-Standalone (`sjksibkuxvduuuvakwqx`)

---

## 1. Executive Summary

The `directory_profiles_public` view cleanup has been successfully applied to staging. The approach used was `CREATE OR REPLACE VIEW` with identical column names/types but `NULL::type` casts for admin metadata columns, which preserved all dependent objects without requiring drops or renames.

**Final Test Result:** `38 passed, 0 skipped, 0 failed` (5.4 minutes)
**Build Result:** Passed (warnings only, no errors)

---

## 2. Migration Approach

### Original Plan (Failed)

The original plan was to:
1. Create `directory_profiles_safe` with fewer columns
2. Update all dependent objects
3. `DROP VIEW directory_profiles_public`
4. `ALTER VIEW directory_profiles_safe RENAME TO directory_profiles_public`

**Why it failed:** PostgreSQL's `ALTER VIEW RENAME TO` enforces column position compatibility when dependents exist. The new view had different column positions (added `is_employer` which shifted `role`), causing:
```
ERROR: cannot change name of view column "role" to "is_employer"
```

### Corrected Approach (Succeeded)

Used `CREATE OR REPLACE VIEW public.directory_profiles_public` with the **exact same column list** as the old view, but replaced admin metadata columns with `NULL::type` casts:

```sql
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
  dp.id,
  dp.first_name,
  ...
  dp.role,
  NULL::public.profile_approval_status AS approval_status,
  NULL::boolean AS is_active,
  NULL::boolean AS is_deleted,
  NULL::boolean AS show_in_directory,
  COALESCE(p.graduation_year, ...) AS batch_year,
  ...
FROM public.directory_profiles_base dp
JOIN public.profiles p ON p.id = dp.id
WHERE ...
```

**Advantages:**
- No dependent objects broken (views, functions, composite types)
- No frontend queries broken (`.from('directory_profiles_public')` still works)
- No `database.types.ts` breakage
- Atomic single-statement migration
- Rollback is just recreating the original view

---

## 3. Dependency Map

| Object | Type | Depends On | Status After Migration |
|--------|------|------------|----------------------|
| `directory_profiles_public` | view | `directory_profiles_extended` | **UPDATED** — admin metadata columns now NULL |
| `alumni_directory_public` | view | `directory_profiles_public` | **PRESERVED** — no change needed |
| `get_directory_profiles_secure` | function | `directory_profiles_public` (non-admin path) | **PRESERVED** — uses same column names |
| `get_directory_profiles_secure_count` | function | `directory_profiles_public` | **PRESERVED** — uses same column names |
| `get_applicant_profile_for_job` | function | `directory_profiles_public` (composite type) | **PRESERVED** — type structure identical |
| `can_view_profile_avatar` | function | `profiles` table (comment ref only) | **UNCHANGED** |

---

## 4. DB Verification Results

### 4.1 Admin metadata columns are NULL

```sql
SELECT id, full_name, approval_status, is_active, is_deleted, show_in_directory
FROM public.directory_profiles_public
WHERE id = '20ea63f6-e1a5-454d-bcbc-c6f319e8dbf3';
```

**Result:**
| id | full_name | approval_status | is_active | is_deleted | show_in_directory |
|---|---|---|---|---|---|
| 20ea63f6... | ForgeAsh Technologies | **NULL** | **NULL** | **NULL** | **NULL** |

### 4.2 Admin path still provides real metadata

Admin path in `get_directory_profiles_secure` queries `directory_profiles_base` directly, so admins still see real `approval_status`, `is_active`, `is_deleted`, `show_in_directory` values.

### 4.3 Count function works

```sql
SELECT public.get_directory_profiles_secure_count('');
```
**Result:** `18`

### 4.4 alumni_directory_public works

```sql
SELECT count(*) FROM public.alumni_directory_public;
```
**Result:** `11`

### 4.5 RLS policies unchanged

All RLS policies on `profiles` table still enforce:
- `approval_status = 'approved'`
- `is_active = true`
- `is_deleted = false`
- `show_in_directory = true` (where applicable)

---

## 5. E2E Result

```bash
npx playwright test tests/e2e/directory-role-guards.spec.ts tests/e2e/directory-full-interaction.spec.ts --reporter=list
```

**Result:** `38 passed, 0 skipped, 0 failed` (5.4m)

Key tests verified:
- Alumni directory shows 18 approved cards
- Admin can see real admin metadata
- Non-admin profile page does not expose admin metadata
- RPC `get_directory_profiles_secure` returns NULL admin metadata for non-admin
- Connect lifecycle: send → pending → accept → cleanup
- Pending/rejected user behavior
- Filter drawer UX (Escape, close button, backdrop)
- Search, sort, batch year filter
- Mobile viewport rendering

---

## 6. Build Result

```bash
npm run build
```

**Result:** Passed with warnings only (no errors)

---

## 7. Files Changed

- `supabase/migrations/20260614_directory_view_cleanup_v1.sql` — Migration script (applied to staging)
- `frontend/tests/e2e/directory-full-interaction.spec.ts` — Fixed RPC interception test (added `page.unrouteAll()`)

---

## 8. Rollback Plan

If issues arise, recreate the original view:

```sql
CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT id, first_name, last_name, full_name, graduation_year, degree_program,
       department, current_job_title, company_name, location, location_city,
       location_country, avatar_url, role, approval_status, is_active,
       is_deleted, show_in_directory, batch_year, about, education,
       work_experience, skills, achievements, interests, languages,
       degree_code, department_id
FROM public.directory_profiles_extended de
WHERE is_deleted = false AND is_active = true AND show_in_directory = true
  AND approval_status = 'approved'::profile_approval_status
  AND role <> 'employer'::app_role_enum;
```

---

## 9. Remaining Risks

1. **Frontend `select('*')` on `directory_profiles_public`** — The AlumniProfile.js component uses `.select('*')` on this view. After the migration, the admin metadata columns are NULL, which is the desired behavior. No code changes needed.
2. **`get_applicant_profile_for_job` composite type** — Returns `directory_profiles_public` composite type. Admin metadata is NULL for all callers. If job owners need to see real approval_status for applicants, the function would need to be updated to query `directory_profiles_base` directly.
3. **Production migration** — This migration was applied to staging only. A separate maintenance window would be needed for production.

---

## 10. Final Verdict

**DIRECTORY_DB_VIEW_CLEANUP_PASSED_STAGING_READY**

**Evidence:**
- 38/38 E2E tests passed (0 skipped, 0 failed)
- Build passed (no errors)
- DB verification confirms admin metadata is NULL in public view
- Admin path still provides real metadata via `directory_profiles_base`
- All dependent objects preserved without modification
- Migration is atomic and rollbackable
- No production deployment

**Allowed next steps:**
- Staging acceptance testing
- Schedule production maintenance window (separate migration)

**Blocked until:**
- Staging acceptance sign-off
- Production maintenance window scheduled
