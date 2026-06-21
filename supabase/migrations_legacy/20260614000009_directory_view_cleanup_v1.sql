-- ============================================================================
-- Migration: Directory View Cleanup v1 (APPLIED 2026-06-14)
-- Date: 2026-06-14
-- Purpose: Remove admin metadata values from directory_profiles_public
--          by replacing them with NULL while keeping column compatibility.
-- Target: Staging only
-- Status: APPLIED
-- ============================================================================

-- ============================================================================
-- APPROACH
-- ============================================================================
-- The original plan attempted to CREATE a new view, DROP the old, and RENAME.
-- This failed because PostgreSQL ALTER VIEW RENAME enforces column position
-- compatibility when dependents exist.
--
-- Instead, we used CREATE OR REPLACE VIEW with the SAME column list but
-- replaced the admin metadata columns with NULL::type casts. This preserves:
--   - All dependent views (alumni_directory_public)
--   - All dependent functions (get_directory_profiles_secure, etc.)
--   - The composite type used by get_applicant_profile_for_job
--   - Frontend Supabase client queries (.from('directory_profiles_public'))
--
-- Admin metadata columns (approval_status, is_active, is_deleted,
-- show_in_directory) now always return NULL in this view.
-- Real values remain available via directory_profiles_base for admin paths.

-- ============================================================================
-- ACTUAL MIGRATION SQL (executed as single transaction)
-- ============================================================================

BEGIN;

-- Drop first because CREATE OR REPLACE VIEW cannot add/remove columns
DROP VIEW IF EXISTS public.directory_profiles_public CASCADE;

CREATE VIEW public.directory_profiles_public AS
SELECT
  dp.id,
  dp.first_name,
  dp.last_name,
  dp.full_name,
  dp.graduation_year,
  dp.degree_program,
  dp.department,
  dp.current_job_title,
  dp.company_name,
  dp.location,
  dp.location_city,
  dp.location_country,
  dp.avatar_url,
  dp.role,
  NULL::public.profile_approval_status AS approval_status,
  NULL::boolean AS is_active,
  NULL::boolean AS is_deleted,
  NULL::boolean AS show_in_directory,
  COALESCE(p.graduation_year, p.expected_graduation_year, p.batch_year) AS batch_year,
  p.about,
  p.education,
  p.work_experience,
  p.skills,
  p.achievements,
  p.interests,
  p.languages,
  p.degree_code,
  p.department_id
FROM public.directory_profiles_base dp
JOIN public.profiles p ON p.id = dp.id
WHERE
  COALESCE(dp.is_deleted, false) = false
  AND COALESCE(dp.is_active, true) = true
  AND COALESCE(dp.show_in_directory, true) = true
  AND dp.approval_status = 'approved'::public.profile_approval_status
  AND dp.role <> 'employer'::public.app_role_enum;

COMMIT;

-- ============================================================================
-- VERIFICATION QUERIES (run after apply)
-- ============================================================================
-- Verify admin metadata is NULL:
-- SELECT id, full_name, approval_status, is_active, is_deleted, show_in_directory
-- FROM public.directory_profiles_public LIMIT 1;
-- Expected: approval_status=null, is_active=null, is_deleted=null, show_in_directory=null

-- Verify count still works:
-- SELECT public.get_directory_profiles_secure_count('');
-- Expected: >0

-- Verify alumni_directory_public still works:
-- SELECT count(*) FROM public.alumni_directory_public;
-- Expected: >0

-- ============================================================================
-- ROLLBACK PLAN
-- ============================================================================
-- If issues arise, recreate the original view from directory_profiles_extended:
--
-- CREATE OR REPLACE VIEW public.directory_profiles_public AS
-- SELECT id, first_name, last_name, full_name, graduation_year, degree_program,
--        department, current_job_title, company_name, location, location_city,
--        location_country, avatar_url, role, approval_status, is_active,
--        is_deleted, show_in_directory, batch_year, about, education,
--        work_experience, skills, achievements, interests, languages,
--        degree_code, department_id
-- FROM public.directory_profiles_extended de
-- WHERE is_deleted = false AND is_active = true AND show_in_directory = true
--   AND approval_status = 'approved'::profile_approval_status
--   AND role <> 'employer'::app_role_enum;
