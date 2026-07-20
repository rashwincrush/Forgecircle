# CIRCLE-27 Profile Module — Discovery Report

**Target:** CIRCLE-27 Profile module  
**Repo:** `/Users/ashwin/Desktop/AI Projects/ForgeCircle`  
**Manifest:** `apps/web/src/features/profile/manifest.json`  
**DB:** `postgresql://postgres:postgres@127.0.0.1:54322/postgres`  
**Generated:** 2026-07-21

---

## 1. Executive Summary

The Profile module is **partially present but heavily drifted**. The local database contains most of the expected tables in some form, but several are renamed, columns are mis-shaped compared with `supabase/main_schema.sql`, and the RPC surface expected by the frontend/admin console is largely missing. The `profiles_enabled` feature flag does not exist, so the module cannot be gated by the feature-flag system.

| Area | Expected | Present / Correct | % Complete |
|------|----------|-------------------|------------|
| Feature flag (`profiles_enabled`) | 1 | 0 | 0% |
| Manifest routes (6) | 6 declared | 6 exist in legacy routing, 0 under `features/profile/` | ~60% |
| Backend tables (8) | 8 | 5 present (all mis-shaped); 3 missing/renamed | ~40% |
| RPCs (5) | 5 | 1 present (`get_directory_profiles_secure`, mis-shaped); 4 missing | ~20% |
| RLS policies | Per table | Present but not matching canonical shape | ~50% |
| Indexes / triggers | Per table | Indexes present; **0 triggers** on profile tables | ~60% |
| `db_health_check.sql` | 10/10 PASS | **10/10 PASS** | 100% |

**Overall module readiness: ~35-40%** against the manifest + `main_schema.sql` canonical shape.

---

## 2. Per-Object Checklist

### 2.1 Feature Flags

| Object | Status | Notes |
|--------|--------|-------|
| `profiles_enabled` | **MISSING** | Not in `public.feature_flags`. `directory_enabled` and `mentorship_enabled` exist and are `enabled = true`. |

### 2.2 Tables

| Table | Local DB Status | Canonical Source | Findings |
|-------|-----------------|-------------------|----------|
| `public.profiles` | **Present, MIS-SHAPEN** | `main_schema.sql` line 2546 | Many columns missing vs. canonical (e.g. `degree`, `major`, `is_verified`, `verified`, `verified_at`, `username`, `cover_image`, `version`, `is_hidden`, `digest_preference`, `profile_completion_percentage`, `ai_profile_generated`, `e2e_run_id`, `telegram_*`, `warning_count`, `mindset`, `mental_health`, `approach`, `thought_process`, `cognitive_skills`, `onboarding_version`, etc.). `role`, `approval_status`, `alumni_verification_status` are `text` locally but `app_role_enum` / `profile_approval_status` enums in canonical. Only 3 local CHECK constraints vs. 15+ in canonical. Extra local columns: `lifecycle_status`, `default_tenant_id`, `profile_visibility`, `is_private`, `show_email`, `show_phone`, `show_contact_info`, `searchable_in_directory`. |
| `public.profile_achievements` | **Present, MIS-SHAPEN** | `main_schema.sql` line 47803 | Local columns: `id, profile_id, title, description, issuer, date_achieved, url, visibility, created_at, updated_at`. Canonical expects: `id, profile_id, category, title, organization, year, url, description, created_at, updated_at`. Missing `category` (enum `achievement_category`), `organization`, `year`; extra `issuer`, `date_achieved`, `visibility`. |
| `public.profile_degrees` | **Present, MIS-SHAPEN** | `main_schema.sql` line 47885 | Local: `id, profile_id, degree_name, field_of_study, institution_name, start_year, end_year, is_verified, visibility, created_at, updated_at`. Canonical: `id, profile_id, degree_code, institution_name, graduation_year, is_primary, program_name, created_at, updated_at`. Missing `degree_code`, `is_primary`, `program_name`; extra `degree_name`, `field_of_study`, `start_year`, `end_year`, `is_verified`, `visibility`. |
| `public.profile_views` | **Present, MIS-SHAPEN** | `main_schema.sql` line 47965 | Local: `id, viewer_profile_id, viewed_profile_id, created_at, updated_at`. Canonical: `id, viewer_id, viewed_id, source, created_at`. Missing `source`; column names differ (`viewer_profile_id` vs `viewer_id`); extra `updated_at`. |
| `public.profile_approval_log` | **MISSING** | `main_schema.sql` line 47834 | A different table `profile_approval_workflow` exists locally (id, tenant_id, profile_id, requested_by, reviewed_by, status, change_summary, reviewed_at, created_at, updated_at). `main_schema.sql` also creates `profile_approval_audit` (line 2408) which is the actual audit target of `admin_update_profile_approval`. |
| `public.resume_profiles` | **Present, MIS-SHAPEN** | `main_schema.sql` line 48166 | Local: `id, user_id, resume_id, profile_summary, skills, experience, education, visibility, created_at, updated_at`. Canonical: `id, user_id, resume_url, cover_letter_url, portfolio_link, linkedin_profile, desired_job_titles[], desired_industries[], preferred_locations[], willing_to_relocate, job_alert_active, job_alert_frequency, job_alert_keywords[], created_at, updated_at`. Missing resume/job-alert columns; extra `resume_id`, `profile_summary`, `skills`, `experience`, `education`, `visibility`. |
| `public.mentor_profiles` | **MISSING** | `main_schema.sql` line 46738 | Renamed to `v2_mentor_profiles` by `local_fix_circle20_mentorship_schema.sql`. Schema differs (local `bio, expertise jsonb, max_mentees, is_active, rating, total_sessions, created_at, updated_at` vs. canonical `mentoring_capacity_hours, areas_of_expertise[], mentoring_preferences, mentoring_experience, mentoring_statement, max_mentees, is_accepting_mentees, default_meeting_link`). |
| `public.mentee_profiles` | **MISSING** | `main_schema.sql` line 46580 | Renamed to `v2_mentee_profiles` by `local_fix_circle20_mentorship_schema.sql`. Schema differs. |

**Other profile-related tables in local DB (not in manifest):** `alumni_profiles`, `profile_bookmarks`, `profile_connections`, `profile_field_templates`, `profile_approval_workflow`, `student_placement_profiles`, `v2_mentor_profiles`, `v2_mentee_profiles`.

### 2.3 Indexes

| Table | Key Indexes Present? | Notes |
|-------|----------------------|-------|
| `profiles` | Yes | `profiles_pkey`, `idx_profiles_email`, `idx_profiles_tenant_id`, `idx_profiles_default_tenant_id`. |
| `profile_achievements` | Yes | `profile_achievements_pkey`, `idx_profile_achievements_profile_id`. Missing canonical `idx_fk_profile_achievements_2` (also on `profile_id`). |
| `profile_degrees` | Partial | `profile_degrees_pkey`, `idx_profile_degrees_profile_id`. Missing canonical unique partial index `uq_profile_degrees_primary` (`profile_id` WHERE `is_primary = true`) — cannot add because local table lacks `is_primary`. |
| `profile_views` | Yes | `profile_views_pkey`, `idx_profile_views_viewer`, `idx_profile_views_viewed`, `idx_profile_views_viewer_id`, `idx_profile_views_viewed_id`. |
| `resume_profiles` | Yes | `resume_profiles_pkey`, `resume_profiles_user_id_key`, `idx_resume_profiles_user_id`, `idx_resume_profiles_resume_id`. Extra duplicate-ish `resume_profiles_user_idx`. |
| `mentor_profiles` / `mentee_profiles` | N/A | Tables missing; `v2_*` tables have tenant+user indexes. |

### 2.4 RLS Policies

All profile-related tables have RLS enabled and policies. However, the policy expressions reference helpers such as `is_tenant_admin`, `_profile_tenant_id`, `fc_tenant_visible`, `fc_tenant_module_enabled`, which exist locally and pass health checks. The policies are **functionally present** but not the canonical `main_schema.sql` set, and they use `auth.uid()` wrapped as `(SELECT auth.uid() AS uid)` (health-check safe).

### 2.5 Triggers

| Table | Triggers Present | Notes |
|-------|------------------|-------|
| `profiles` | **None** | Canonical has none explicitly listed for this table, but `is_profile_complete` is GENERATED ALWAYS locally. |
| `profile_achievements` | **None** | — |
| `profile_degrees` | **None** | Canonical expects `trg_sync_primary_degree` (requires `is_primary` column, missing locally). |
| `profile_views` | **None** | — |
| `resume_profiles` | **None** | Canonical expects `trg_sync_resume_profile_to_job_alert` (requires job-alert columns, missing locally). |
| `mentor_profiles` / `mentee_profiles` | **None** | `v2_mentor_profiles` has `update_mentor_profiles_updated_at`; `v2_mentee_profiles` has `on_mentee_profiles_updated`. |

### 2.6 RPCs

| RPC | Local DB Status | Canonical Source / Frontend Usage | Notes |
|-----|-----------------|-----------------------------------|-------|
| `admin_update_profile_approval(p_profile_id uuid, p_decision text, p_notes text)` | **MISSING** | `main_schema.sql` line 4202; `apps/web/src/api/admin.js:18`, `api/adminUsers.js:112` | Core admin action; blocking admin user approval. |
| `admin_list_profiles_for_approval(...)` | **MISSING** | `main_schema.sql` line 2826; `apps/web/src/api/admin.js:36`, `api/adminUsers.js:28` | Core admin grid source; blocking admin user grid. |
| `get_directory_profile(p_id uuid)` | **MISSING** | `main_schema.sql` line 16675 | Public/directory single profile view. |
| `get_directory_profiles_secure(...)` | **Present, MIS-SHAPEN** | `main_schema.sql` lines 16977 / 16989; `apps/web/src/services/directoryApi.js`, `hooks/useDirectorySecure.js`, `api/dm.js` | Two overloads exist locally, but return columns differ from canonical (`email, is_approved, is_public` instead of `first_name, last_name, graduation_year, degree_program, department, approval_status, is_active, is_deleted, show_in_directory, total_count`). Does not use `directory_profiles_base` / `directory_profiles_public` views (they do not exist locally). Uses direct `auth.uid()` in body. |
| `can_employer_view_profile(p_target_id uuid, p_user uuid DEFAULT auth.uid())` | **MISSING** | `main_schema.sql` line 6816 | Employer visibility check for candidate profiles. |
| **Related missing helpers** | `app_is_admin()` | `main_schema.sql` used by `admin_update_profile_approval` | Not present locally (`app_is_admin_of` exists, but no zero-arg `app_is_admin`). `is_admin_like(uuid)`, `is_platform_admin`, `is_tenant_admin` do exist. |
| **Related missing helpers** | `admin_count_profiles_for_approval(...)` | `apps/web/src/api/admin.js:55` | Used for pagination in admin users grid. |

### 2.7 Frontend / Routes

| Manifest Route | Where Found | Notes |
|----------------|-------------|-------|
| `/profile` | `apps/web/src/routes/ProfileRoutes.jsx:29` | Legacy route, guarded by `access:profile_settings`. |
| `/profile/security` | `ProfileRoutes.jsx:31` | Legacy route. |
| `/profile/resume` | `ProfileRoutes.jsx:32` | Legacy route. |
| `/profile/:userId` | `ProfileRoutes.jsx:44` | Legacy route. |
| `/complete-profile` | `ProfileRoutes.jsx:48` | Legacy route. |
| `/directory/:id` | `apps/web/src/routes/AlumniRoutes.jsx:45` | Directory-owned route; profile manifest lists it as a dependency/recommendation. |

No page/component/hook files exist under `apps/web/src/features/profile/` aside from `manifest.json`. Legacy profile code lives under `components/Profile/`, `pages/Profile/`, `hooks/use*Profile*.js`, `services/profile.js`, `routes/ProfileRoutes.jsx`.

### 2.8 Dependencies

| Dependency | Status | Notes |
|------------|--------|-------|
| `directory_enabled` | Enabled | `feature_flags.enabled = true`. |
| `mentorship_enabled` | Enabled | `feature_flags.enabled = true`. |

---

## 3. DB Health Check Result

Ran `supabase/scripts/db_health_check.sql` against `postgresql://postgres:postgres@127.0.0.1:54322/postgres`.

| check_name | expected | actual | status |
|------------|----------|--------|--------|
| anon_executable_non_sd | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| auth_rls_initplan | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| multiple_permissive | 73 | 8 | PASS |
| no_primary_key | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |

**Result: 10/10 PASS.**

> Note: The health check does **not** validate that canonical module tables/RPCs exist or that their shapes match `main_schema.sql`. It only checks invariant security/index/RLS patterns, which currently pass.

---

## 4. Missing / Broken / Mis-Shaped Objects (Severity)

| # | Object | Severity | Issue | Impact |
|---|--------|----------|-------|--------|
| 1 | `feature_flags.profiles_enabled` | **P0 / Blocker** | Missing flag | Module cannot be enabled/gated; readiness_status in manifest says "ready" but flag is absent. |
| 2 | `admin_update_profile_approval` RPC | **P0 / Blocker** | Missing | `api/admin.js` and `api/adminUsers.js` call it; admin approve/reject/block actions fail. |
| 3 | `admin_list_profiles_for_approval` RPC | **P0 / Blocker** | Missing | `api/admin.js` and `api/adminUsers.js` call it; admin user grid cannot load. |
| 4 | `admin_count_profiles_for_approval` RPC | **P1** | Missing | Admin user grid pagination broken. |
| 5 | `app_is_admin()` helper function | **P1** | Missing | Required by canonical `admin_update_profile_approval`; must be created or replaced if importing that RPC. |
| 6 | `mentor_profiles` table | **P1** | Missing (renamed `v2_mentor_profiles`) | Manifest expects it; legacy `MentorProfile.js` / mentorship flow may collide with `mentors` table. |
| 7 | `mentee_profiles` table | **P1** | Missing (renamed `v2_mentee_profiles`) | Manifest expects it; `components/Mentorship/MenteeRegistrationForm.js:58` does `.from('mentee_profiles')` — currently broken. |
| 8 | `profile_approval_log` table | **P1** | Missing (different `profile_approval_workflow` exists) | Manifest expects this audit table; canonical `admin_update_profile_approval` writes to `profile_approval_audit` instead. Ambiguous audit surface. |
| 9 | `get_directory_profile` RPC | **P1** | Missing | Public directory single-profile view. |
| 10 | `can_employer_view_profile` RPC | **P1** | Missing | Employer viewing of applicant profiles. |
| 11 | `get_directory_profiles_secure` RPC | **P1** | Mis-shaped | Return columns and signature differ from canonical; missing `total_count`, `first_name`, `last_name`, `graduation_year`, `degree_program`, `department`, `approval_status`, `is_active`, `is_deleted`, `show_in_directory`. Frontend `useDirectorySecure.js` has fallback logic, but admin/directory grid expects canonical shape. |
| 12 | `directory_profiles_base` / `directory_profiles_public` views | **P1** | Missing | Canonical `get_directory_profiles_secure` depends on them. |
| 13 | `profiles` table columns / constraints | **P2** | Mis-shaped | ~40+ canonical columns missing; `role`/`approval_status` not enum; only 3 CHECK constraints. Causes drift between local and `main_schema.sql`. |
| 14 | `profile_achievements` table columns | **P2** | Mis-shaped | Missing `category` (enum), `organization`, `year`; extra `issuer`, `date_achieved`, `visibility`. `hooks/useProfileAchievements.js` likely expects canonical shape. |
| 15 | `profile_degrees` table columns | **P2** | Mis-shaped | Missing `degree_code`, `is_primary`, `program_name`; `trg_sync_primary_degree` cannot be created without `is_primary`. |
| 16 | `resume_profiles` table columns | **P2** | Mis-shaped | Missing job-alert / resume URL columns; extra JSON blob columns. `pages/Profile/ResumeProfileSettings.jsx` may fail. |
| 17 | Triggers on `profile_degrees` / `resume_profiles` | **P2** | Missing | `trg_sync_primary_degree`, `trg_sync_resume_profile_to_job_alert` absent due to missing columns. |
| 18 | Frontend feature wiring | **P2** | Missing | `features/profile/manifest.json` exists but no `features/profile/` code; legacy routes/components are not integrated with the manifest gating system. |
| 19 | `profile_views` columns | **P3** | Mis-shaped | `viewer_profile_id`/`viewed_profile_id` vs canonical `viewer_id`/`viewed_id`; missing `source`. |

---

## 5. Recommended SQL Patch

**File path:** `supabase/scripts/local_fix_circle27_profile.sql`

**Scope:** Local-dev compatibility patch only (not a migration). Should follow the `BEGIN; ... COMMIT;` pattern used by `local_fix_circle17_directory.sql` and `local_fix_circle20_mentorship_schema.sql`.

**Outline:**

1. **Feature flag**
   - `INSERT INTO public.feature_flags (key, enabled, description) VALUES ('profiles_enabled', true, 'Profile module: settings, resume, security, directory viewing, onboarding completion.') ON CONFLICT (key) DO UPDATE SET enabled = true;`

2. **Profiles table shape reconciliation**
   - Add missing canonical columns with `ADD COLUMN IF NOT EXISTS` (e.g. `degree`, `major`, `is_verified`, `verified`, `verified_at`, `username`, `cover_image`, `version`, `is_hidden`, `digest_preference`, `profile_completion_percentage`, `ai_profile_generated`, `e2e_run_id`, `telegram_chat_id`, `telegram_connected_at`, `telegram_username`, `placement_profile_complete`, `onboarding_version`, `warning_count`, `mindset`, `mental_health`, `approach`, `thought_process`, `cognitive_skills`).
   - Change `role` to `public.app_role_enum` using `USING role::public.app_role_enum` (risk: verify existing values are valid enum members).
   - Change `approval_status` to `public.profile_approval_status` similarly.
   - Add canonical CHECK constraints (or drop and recreate, depending on existing data).

3. **Profile achievements / degrees / views / resume_profiles**
   - `profile_achievements`: add `category`, `organization`, `year`; consider co-existing with `issuer`/`date_achieved` to avoid breaking existing data.
   - `profile_degrees`: add `degree_code`, `is_primary`, `program_name`; create `uq_profile_degrees_primary` partial unique index; create `trg_sync_primary_degree`.
   - `profile_views`: rename `viewer_profile_id` → `viewer_id`, `viewed_profile_id` → `viewed_id`; add `source` with default `'directory'`; drop `updated_at` if unused.
   - `resume_profiles`: add `resume_url`, `cover_letter_url`, `portfolio_link`, `linkedin_profile`, `desired_job_titles`, `desired_industries`, `preferred_locations`, `willing_to_relocate`, `job_alert_active`, `job_alert_frequency`, `job_alert_keywords`; create `trg_sync_resume_profile_to_job_alert`.

4. **Profile approval audit/log**
   - Decide canonical table: `profile_approval_audit` (used by `admin_update_profile_approval`) or `profile_approval_log` (manifest expectation). Recommended: create `profile_approval_log` with the columns the manifest expects, and optionally write to it from `admin_update_profile_approval`.

5. **Mentor / mentee profiles**
   - **BLOCKER:** `local_fix_circle20_mentorship_schema.sql` renamed `mentor_profiles`/`mentee_profiles` → `v2_*` and created `mentors`/`mentees` tables. The Profile manifest expects the original names. Options:
     - (a) Rename `v2_*` back to `mentor_profiles`/`mentee_profiles` and reconcile mentorship code to use them, **or**
     - (b) Create views `CREATE VIEW public.mentor_profiles AS SELECT ... FROM v2_mentor_profiles` / `mentee_profiles` and update `MenteeRegistrationForm.js` / `MentorProfile.js` to point at the view/table.
   - **Recommendation:** Resolve with mentorship module owner before patching; do not rename without checking `mentors`/`mentees` usage.

6. **Missing RPCs**
   - Create `app_is_admin()` helper (or adapt canonical admin RPCs to use `is_admin_like(auth.uid())` / `is_platform_admin(auth.uid())`).
   - Create `admin_list_profiles_for_approval(p_status, p_role, p_search, p_limit, p_offset)` returning `SETOF public.profiles` (canonical line 2826).
   - Create `admin_update_profile_approval(p_profile_id, p_decision, p_notes)` returning `public.profiles` (canonical line 4202).
   - Create `admin_count_profiles_for_approval(...)` for pagination.
   - Create `get_directory_profile(p_id uuid)` (canonical line 16675) and `can_employer_view_profile(p_target_id, p_user)` (canonical line 6816).
   - Recreate `get_directory_profiles_secure` to match canonical return shape, or create a wrapper that adapts the existing local implementation. Requires `directory_profiles_base` and `directory_profiles_public` views.

7. **Views**
   - Create `directory_profiles_base` and `directory_profiles_public` views if the canonical `get_directory_profiles_secure` is adopted.

8. **Grants / RLS**
   - Revoke `anon`/`PUBLIC` EXECUTE on new RPCs; grant `authenticated` and `service_role` as appropriate.
   - Ensure new/altered tables have RLS enabled and policies.

---

## 6. Blockers

1. **Missing `profiles_enabled` feature flag.** The module is declared `ready` in the manifest but the flag does not exist in `public.feature_flags`.
2. **Admin approval RPCs missing.** `admin_update_profile_approval` and `admin_list_profiles_for_approval` are required by `api/admin.js` and `api/adminUsers.js`; the admin user grid is non-functional without them.
3. **Mentor/mentee table naming collision.** `local_fix_circle20_mentorship_schema.sql` renamed `mentor_profiles`/`mentee_profiles` to `v2_*`. Reverting or aliasing these affects the mentorship module; a cross-module decision is needed before writing the patch.
4. **Profile approval audit table ambiguity.** Manifest says `profile_approval_log`; canonical `admin_update_profile_approval` writes to `profile_approval_audit`; local has `profile_approval_workflow`. The audit/logging surface must be rationalized.
5. **Heavy schema drift on `profiles` and child tables.** Local columns differ significantly from `main_schema.sql`, so a simple `CREATE IF NOT EXISTS` patch is insufficient; column migrations and data backfills are required.
6. **Missing `app_is_admin()` helper.** Canonical `admin_update_profile_approval` depends on it; it is absent locally.
7. **Missing `directory_profiles_base` / `directory_profiles_public` views.** Required by canonical `get_directory_profiles_secure`.

---

## 7. Evidence / Commands Run

```bash
psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -c "SELECT * FROM public.feature_flags WHERE key IN ('profiles_enabled','directory_enabled','mentorship_enabled');"
psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -c "\dt public.*profile*"
psql postgresql://postgres:postgres@127.0.0.1:54322/postgres -f "supabase/scripts/db_health_check.sql"
```

All findings are sourced from:
- `apps/web/src/features/profile/manifest.json`
- `apps/web/src/features/directory/manifest.json`
- `apps/web/src/routes/ProfileRoutes.jsx`
- `apps/web/src/api/admin.js`, `api/adminUsers.js`, `services/directoryApi.js`, `hooks/useDirectorySecure.js`, `components/Mentorship/MenteeRegistrationForm.js`
- `supabase/main_schema.sql` (canonical table/RPC definitions)
- `supabase/scripts/local_fix_circle17_directory.sql` and `local_fix_circle20_mentorship_schema.sql` (patch patterns)
- Direct `pg_catalog` / `information_schema` queries against local Postgres.

---

## 8. Next Steps (for Fix Mode)

1. **Resolve cross-module dependency:** Decide `mentor_profiles`/`mentee_profiles` vs. `mentors`/`mentees` vs. `v2_*` with CIRCLE-20 mentorship owner.
2. **Create `local_fix_circle27_profile.sql`** using the outline above; keep changes reversible (`BEGIN`/`COMMIT`, `IF NOT EXISTS`, `DROP IF EXISTS`/`CREATE OR REPLACE`).
3. **Run the patch locally**, then re-run `supabase/scripts/db_health_check.sql`.
4. **Spot-test frontend paths:** `/profile`, `/profile/security`, `/profile/resume`, `/complete-profile`, `/directory/:id`, admin user grid approval actions.
5. **Update manifest wiring** if needed: move/alias legacy profile code under `features/profile/` or register legacy routes in the manifest system.
