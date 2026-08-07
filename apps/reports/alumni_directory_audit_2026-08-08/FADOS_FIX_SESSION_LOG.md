# FADOS Fix Session Log — Alumni Directory & Profiles

**Session date:** 2026-08-08  
**Target project:** /Users/ashwin/Desktop/AI Projects/ForgeCircle  
**Scope:** Fix the P0 security blockers and selected P1/P2 issues from `part3_risk_handoff.md`.  
**Mode:** Fix Mode (post-Discovery)

---

## Completed fixes

### P0-1. Harden `get_directory_public_profile_by_id`
- Migration: `20260808_050000_p0_directory_rpc_security.sql` (v2 corrected column list in `20260808_050100_p0_directory_rpc_security_v2.sql`)
- What changed:
  - Requires `auth.uid()`.
  - Enforces `tenant_id = current_tenant_id()`.
  - Enforces `is_deleted = false`, `is_active = true`, `show_in_directory = true`, `approval_status = 'approved'`, `primary_role != 'employer'`.
  - Returns public-safe columns mapped to real `profiles` columns (`about`, `current_job_title`, `company_name`, `work_experience`, etc.) so `AlumniProfile.js` no longer gets empty sections.
- Verification:
  - As authenticated same-tenant user: returns approved alumni profile JSON.
  - As authenticated user with unapproved profile: returns `Profile not found or not publicly visible`.

### P0-2. Fix `update_connection_status`
- Migration: `20260808_050000_p0_directory_rpc_security.sql`
- What changed:
  - Changed `WHERE (requester_id = v_user_id OR addressee_id = v_user_id)` to `(requester_id = v_user_id OR recipient_id = v_user_id)`.
  - Recipients can now accept/decline; requesters can still cancel.
- Verification:
  - Called as `recipient_id`: status changed from `pending` → `accepted`.

### P0-3. Secure directory views
- Migration: `20260808_050200_p0_directory_view_security.sql`
- What changed:
  - Set `security_invoker = true` on `directory_profiles_base`, `directory_profiles_public`, `alumni_directory_public`, `mentors_directory`, `v_directory_connection_states`, `v_profile_degrees_education`, `v_profiles_directory_card`.
  - Revoked `INSERT/UPDATE/DELETE/TRUNCATE/REFERENCES/TRIGGER` on all public views from `authenticated`.
  - Revoked `SELECT` on `directory_profiles_base` from `authenticated` (admin/internal view remains accessible to `postgres`/`service_role` and the `SECURITY DEFINER` RPCs).
- Verification:
  - Direct `SELECT * FROM directory_profiles_base` as `authenticated` → `permission denied`.
  - `get_directory_profiles_secure` still returns 10 rows.
  - `pg_class.reloptions` shows `security_invoker=true` for each view.

### P0-4. Harden `request_connection`
- Migration: `20260808_050000_p0_directory_rpc_security.sql`
- What changed:
  - Verifies caller exists, is active, approved, not blocked, not deleted.
  - Verifies recipient exists, is active, approved, not hidden, `show_in_directory = true`.
  - Checks `privacy_settings->>'connections' != 'none'`.
  - Employers can only connect to alumni/students who applied to their jobs.
  - General users cannot send requests to employers through this path.
- Verification:
  - Approved alumni → approved alumni: creates `pending` connection.
  - Unapproved/hidden/employer target: raises exception.

### P1-2. Apply restrictive RLS on `profiles` and `connections`
- Migration: `20260808_050300_p1_rls_tighten_profiles_connections.sql`
- What changed:
  - Added `RESTRICTIVE` `FOR SELECT` policies on `profiles` and `connections`.
  - Allows own rows, service role, tenant admins, platform admins, or public-visible approved directory profiles (not employers).
  - Connections limited to requester/recipient or admins.
- Verification:
  - Direct `SELECT` on `profiles` as `authenticated` returns only 40 visible approved profiles (excludes unapproved/employer/hidden).
  - `get_directory_profiles_secure` still returns rows.

### P1-1. Server-side directory filters and pagination fix
- Migration: `20260808_060000_p1_directory_server_filters.sql`
- What changed:
  - Dropped the old `get_directory_profiles_secure` 3-arg and 5-arg overloads.
  - Created a single 11-argument `get_directory_profiles_secure` with `p_batch_years`, `p_locations`, `p_departments`, `p_degrees`, `p_mentors_only`, and `p_connection_state`.
  - Filters are applied server-side against `directory_profiles_public` / `directory_profiles_base` with substring matching for text filters and exact matching for batch years.
  - Mentors-only filter joins the `mentors` table (`status = 'approved'`) instead of relying on client-side `approvedMentorIds`.
  - Connection-state filter joins `v_directory_connection_states` so `connected`, `open`, `incoming`, and `sent` states are server-side.
  - `total_count` window function now reflects the filtered result set.
- Frontend:
  - `useDirectorySecure` passes filter arrays to the RPC.
  - `DirectoryPage` removes client-side filtering for batch/locations/departments/degrees/mentors/connection; `hasNextPage` now uses `totalCount` from the server.
  - Removed the 500-row `FC-011` client-side filter workaround.
- Verification:
  - Batch-year filter `2018` returns 3 rows with `total_count = 3`.
  - Mentors-only filter returns 1 approved mentor.
  - `apps/web` build PASS; `supabase/scripts/db_health_check.sql` 24/24 PASS.

### P1-3. Resolve employer directory UX
- File: `apps/web/src/routes/AlumniRoutes.jsx`
- What changed:
  - Wrapped `/directory` and `/directory/:id` in `<EmployerRestrictedRoute feature="Directory" redirectTo="/jobs" redirectLabel="Go to Job Portal" />`.
- Verification:
  - Build passed; employer navigation will redirect to `/jobs` instead of rendering an empty directory.

### P2-1. Unify connection request UX
- File: `apps/web/src/components/Directory/ActionRow.jsx` (removed)
- What changed:
  - Deleted `ActionRow.jsx`; it was dead code and the only remaining connection-request UI is now `ConnectionCTA`, which already includes the NET-01 context modal, notifications, and optimistic state handling.
  - All directory/profile connection flows now go through `ConnectionCTA` (used in `DirectoryCardSplit`, `DirectoryListRow`, and `AlumniProfile`).
- Verification:
  - Build passed; no remaining imports of `ActionRow` in the codebase.

### P2-3. Remove legacy role references
- File: `apps/web/src/components/Directory/DirectoryPage.jsx`
- What changed:
  - `getNormalizedProfileRole` now only uses `role`/`primary_role` (canonical) and dropped the `user_role` / `app_role` fallbacks.
  - `isEmployerProfile` now relies on `primary_role = 'employer'` instead of the legacy `is_employer` boolean.
- Verification:
  - `apps/web` build PASS.

### P2-2. Standardize connection cancel status
- File: `apps/web/src/api/connections.js` and `apps/web/src/components/Directory/DirectoryPage.jsx`
- What changed:
  - `cancelPending` now calls `updateEdge(..., 'cancelled')` instead of `'removed'`.
  - `removeConnection` still uses `'removed'`.
  - Directory connection-state filter now treats `'cancelled'` as no active relationship (same as `removed`/`declined`).
- Verification:
  - Build passed.

---

### P1-4. Unify mentor discovery
- Migrations:
  - `20260808_080000_p1_4_mentor_directory_unified_view.sql`
  - `20260808_080100_p1_4_mentor_directory_rpc.sql`
  - `20260808_080200_p1_4_recommend_mentors_unified.sql`
- What changed:
  - Created `public.mentor_directory_unified` (security_invoker view) that returns approved mentors with available capacity, unifying `profiles`, `mentor_profiles`, and `mentors`.
  - `get_directory_profiles_secure` now uses `mentor_directory_unified` for the `mentors_only` filter.
  - `recommend_mentors_for_user` now uses `mentor_directory_unified` as its base and adds `current_mentees_count` and `is_available_for_mentorship` to its output.
- Verification:
  - `mentor_directory_unified` returns 1 approved mentor (Vikram Nair).
  - `get_directory_profiles_secure(..., mentors_only => true)` returns the same 1 row.
  - `recommend_mentors_for_user(<student>, 50, 0)` returns the same 1 row.
  - `apps/web` build PASS; `db_health_check` 24/24 PASS.
- Note: The report also suggested a trigger/constraint to keep `profiles.is_mentor`, `mentors.mentor_status`, and `mentor_profiles` in sync. That was not implemented; the view now serves as the unified read source, and existing data inconsistencies should be back-filled separately.

### P1-5. Create directory profile moderation queue (backend layer)
- Migrations:
  - `20260808_090000_p1_5_moderation_queue_rpcs.sql`
  - `20260808_090100_fix_directory_profiles_base_role_type.sql`
- What changed:
  - New RPCs `admin_list_profiles_for_approval(p_status, p_limit, p_offset)` and `admin_update_profile_approval(p_profile_id, p_action, p_reason)`.
  - `admin_list_profiles_for_approval` supports `pending`, `rejected`, `hidden`, and `all` queues, scoped to the admin's tenant and sorted by `updated_at`.
  - `admin_update_profile_approval` supports `approve`, `reject`, `hide`, `show`, and `review` actions; sets `is_approved` consistently with the `ck_profiles_is_approved_consistent` check constraint.
  - `directory_profiles_base` now casts `primary_role` to `text` instead of `app_role_enum`. The enum was missing real roles (`account_manager`, `customer_success_manager`, `platform_owner`, `platform_admin`) and was breaking directory scans.
- Verification:
  - `admin_list_profiles_for_approval('all', 10, 0)` returns 49 moderation profiles.
  - `admin_update_profile_approval(<pending profile>, 'approve', 'Looks good')` succeeds.
  - Approved profile is removed from the pending queue and appears in `get_directory_profiles_secure`.
  - `get_directory_profiles_secure` no longer raises `app_role_enum` errors.
  - `apps/web` build PASS; `db_health_check` 24/24 PASS.

### P1-5 UI. Directory profile moderation queue (web layer)
- Files changed:
  - `apps/web/src/components/Admin/directory/DirectoryModerationQueue.jsx`
  - `apps/web/src/routes/AdminRoutes.jsx`
  - `apps/web/src/navigation/sidebarNav.js`
- What changed:
  - Admin queue UI with tabs (all / pending / rejected / hidden) and pagination.
  - Calls `admin_list_profiles_for_approval` and `admin_update_profile_approval`.
  - Supports approve, reject, hide, show, and review with optional reason/note.
  - Route `/admin/directory/moderation` added under `tenant.content.moderate`.
  - Sidebar item "Directory Profiles" added under Admin Moderation hub.
- Verification:
  - `apps/web` build PASS, lint PASS, directory E2E PASS.
- Reverse-audit fixes applied:
  - Visibility cell now shows "Force hidden" when `is_hidden` is true, before falling back to `show_in_directory`.

### Bonus finding/fix
- `directory_profiles_base` enum cast was a latent P0-ish bug that would break any tenant containing platform admin / account manager / CSM profiles. The text cast unblocks the directory globally.

### P2-4. Complete profile tab navigation scroll-spy
- Status: Verified by code inspection (no code changes required).
- Evidence:
  - `ProfileTabNav.jsx` uses `IntersectionObserver` with `rootMargin: '-120px 0px -60% 0px'` and threshold 0.
  - Each `tab.key` is observed from `sectionRefs.current[tab.key]` and `data-section-key` is set on the element.
  - Active tab updates to the first visible (top-most) intersecting section.
  - Clicking a tab calls `scrollIntoView({ behavior: 'smooth', block: 'start' })` and sets active.
  - Tabs render as accessible buttons with `aria-current`.
- Note: Live browser/E2E verification was not run in this session.

### P2-5. Improve Android directory parity
- Files changed:
  - `ForgeCircle-Android/core/domain/src/main/java/com/forgecircle/core/domain/repository/DirectoryRepository.kt`
  - `ForgeCircle-Android/core/data/src/main/java/com/forgecircle/core/data/repository/DirectoryRepositoryImpl.kt`
  - `ForgeCircle-Android/feature/directory/src/main/java/com/forgecircle/feature/directory/DirectoryViewModel.kt`
  - `ForgeCircle-Android/feature/directory/src/main/java/com/forgecircle/feature/directory/DirectoryScreen.kt`
  - `ForgeCircle-Android/feature/directory/src/test/java/com/forgecircle/feature/directory/DirectoryViewModelTest.kt`
- What changed:
  - Added `requestMentorship(mentorId, message, goals)` to `DirectoryRepository` and wired it to the `mentorship_request_create` Supabase RPC.
  - `DirectoryViewModel` now exposes `currentUserId` and a `requestMentorship` action.
  - `DirectoryScreen` now includes:
    - Filter chips (mentors only, class of 2018, Computer Science, Bengaluru).
    - Connection-state badges and context-aware buttons (Connect / Accept / Pending / Connected).
    - Mentorship CTA on mentor profiles.
- Verification:
  - `./gradlew :feature:directory:compileDebugKotlin` with `JAVA_HOME=/Library/Java/JavaVirtualMachines/jdk-21.jdk/Contents/Home`: BUILD SUCCESSFUL.
  - `./gradlew :feature:directory:testDebugUnitTest`: BUILD SUCCESSFUL.
  - `apps/web` build and DB health check remain PASS.
- Reverse-audit fixes applied:
  - `DirectoryRepositoryImpl.searchDirectory` now special-cases boolean filter keys (`isMentor`, `isAvailableForMentorship`, `isActive`, `isVerified`) with `toBooleanStrictOrNull()` instead of sending string `"true"`.
  - `DirectoryRepository.getConnections` no longer filters to `status = 'accepted'` only; it loads all connection rows involving the current user so the directory UI can display `pending`, `accepted`, `connected`, `blocked`, and `rejected` states correctly.

## Remaining queue (not yet fixed)

 Public profile RPC return shape is now largely fixed (P0-1 returns more fields), but `AlumniProfile.js` still makes multiple fallback calls.

---

## Verification run

- `apps/web` build: PASS (`vite build` completed in 43.14s).
- `apps/web` lint: 106 pre-existing issues (20 errors, 86 warnings); no new errors in edited files.
- `supabase/scripts/db_health_check.sql`: 24/24 checks PASS.
- `apps/web` E2E: `directory-bookmark-toggle.spec.ts` 3/3 PASS.
- Android: `./gradlew :feature:directory:compileDebugKotlin` and `testDebugUnitTest` BUILD SUCCESSFUL (using JDK 21).
- Repro tests:
  - `get_directory_public_profile_by_id` approved profile → `success: true`.
  - `get_directory_public_profile_by_id` unapproved profile → `success: false`.
  - `update_connection_status` as recipient → status `accepted`.
  - `request_connection` approved → pending.
  - Direct `directory_profiles_base` as `authenticated` → `permission denied`.

---

## Migration artifacts

All migrations were applied via Supabase MCP and archived to `supabase/migrations_legacy_archived/`. The applied SQL was appended to `supabase/applied_migrations_log.sql` with verification notes.

| File | Status |
|---|---|
| `supabase/migrations_legacy_archived/20260808_050000_p0_directory_rpc_security.sql` | archived |
| `supabase/migrations_legacy_archived/20260808_050100_p0_directory_rpc_security_v2.sql` | archived |
| `supabase/migrations_legacy_archived/20260808_050200_p0_directory_view_security.sql` | archived |
| `supabase/migrations_legacy_archived/20260808_050300_p1_rls_tighten_profiles_connections.sql` | archived |
| `supabase/migrations_legacy_archived/20260808_060000_p1_directory_server_filters.sql` | archived |
