-- Migration Plan: Directory View Cleanup
-- Date: 2026-06-14
-- Status: PLANNED — Do NOT apply until all prerequisites are met.
-- Purpose: Remove admin metadata columns from directory_profiles_public
--          by recreating dependent objects in a safe order.
-- Risk: HIGH — Requires maintenance window and full dependency chain handling.

-- ============================================================================
-- PREREQUISITES (must all be true before applying)
-- ============================================================================
-- 1. Frontend deployed with explicit column selection (no select('*')) — DONE
-- 2. All non-admin RPCs return NULL for admin metadata — DONE
-- 3. Staging backup created — PENDING
-- 4. E2E tests pass against staging — DONE (8/10, pending/rejected require seeding)
-- 5. No active queries against directory_profiles_public during window — MANUAL
-- 6. get_applicant_profile_for_job return type impact assessed — DONE

-- ============================================================================
-- DEPENDENCY MAP
-- ============================================================================
-- directory_profiles_public
--   └── alumni_directory_public (view)
--   └── get_directory_profiles_secure (function) — non-admin path
--   └── get_directory_profiles_secure_count (function)
--   └── get_applicant_profile_for_job (function) — uses %rowtype
--   └── can_view_profile_avatar (function) — comment reference only, not query

-- ============================================================================
-- ROLLBACK PLAN
-- ============================================================================
-- 1. Safety tag: safety-directory-fix-20260614-053411
-- 2. If migration fails, restore from tag or recreate original view manually
-- 3. Original view definition preserved in migration history

-- ============================================================================
-- STEP-BY-STEP MIGRATION (apply during maintenance window)
-- ============================================================================

-- STEP 0: Verify no active queries (run manually before proceeding)
-- SELECT * FROM pg_stat_activity WHERE query LIKE '%directory_profiles_public%';

-- STEP 1: Create new safe view with explicit safe columns only
CREATE OR REPLACE VIEW public.directory_profiles_safe AS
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
  dp.is_employer,
  dp.role
FROM public.directory_profiles_base dp
WHERE
  COALESCE(dp.is_deleted, false) = false
  AND COALESCE(dp.is_active, true) = true
  AND COALESCE(dp.show_in_directory, true) = true
  AND dp.approval_status = 'approved'::public.profile_approval_status
  AND dp.role <> 'employer'::public.app_role_enum;

-- STEP 2: Update alumni_directory_public to use new safe view
CREATE OR REPLACE VIEW public.alumni_directory_public AS
SELECT
  id,
  full_name,
  avatar_url,
  degree_program,
  graduation_year,
  current_job_title,
  company_name,
  location_city,
  location_country,
  achievements
FROM public.directory_profiles_safe d
WHERE role = 'alumni'::public.app_role_enum;

-- STEP 3: Update get_directory_profiles_secure_count
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure_count(p_search text)
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT COUNT(*)
  FROM public.directory_profiles_safe AS d
  WHERE
    p_search IS NULL
    OR trim(p_search) = ''
    OR lower(d.full_name) LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.company_name, ''))      LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.degree_program, ''))    LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.department, ''))        LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.current_job_title, '')) LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.location, ''))          LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.location_city, ''))     LIKE '%' || lower(p_search) || '%'
    OR lower(coalesce(d.location_country, ''))  LIKE '%' || lower(p_search) || '%';
$$;

-- STEP 4: Update get_applicant_profile_for_job
-- NOTE: This function uses directory_profiles_public%rowtype.
-- We must change it to use a custom composite type or select explicit columns.
-- Recommended: change to select explicit columns into a custom type.
CREATE OR REPLACE FUNCTION public.get_applicant_profile_for_job(
  p_job_id uuid,
  p_applicant_id uuid
)
RETURNS TABLE(
  id uuid,
  first_name text,
  last_name text,
  full_name text,
  graduation_year integer,
  degree_program text,
  department text,
  current_job_title text,
  company_name text,
  location text,
  location_city text,
  location_country text,
  avatar_url text,
  role text
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_uid      uuid := auth.uid();
  v_role     text := public.get_user_role(v_uid);
  v_is_owner boolean;
BEGIN
  IF v_uid IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT (v_uid IN (j.created_by, j.posted_by, j.user_id))
  INTO v_is_owner
  FROM public.jobs j
  WHERE j.id = p_job_id;

  IF NOT COALESCE(v_is_owner, false) AND v_role NOT IN ('admin','super_admin') THEN
    RAISE EXCEPTION 'Not authorized to view this applicant profile' USING ERRCODE = '42501';
  END IF;

  PERFORM 1
  FROM public.job_applications ja
  WHERE ja.job_id = p_job_id AND ja.applicant_id = p_applicant_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'No application found for this job and user' USING ERRCODE = 'P0001';
  END IF;

  RETURN QUERY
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
    dp.role::text
  FROM public.directory_profiles_safe dp
  WHERE dp.id = p_applicant_id;
END;
$$;

-- STEP 5: Update get_directory_profiles_secure non-admin path
-- Already updated in v4 migration; verify it uses directory_profiles_safe
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(...)
-- (same definition as v4, but change FROM public.directory_profiles_public to FROM public.directory_profiles_safe in non-admin path)

-- STEP 6: Drop old view and rename new view
-- Only after all dependents are migrated
-- DROP VIEW IF EXISTS public.directory_profiles_public;
-- ALTER VIEW public.directory_profiles_safe RENAME TO directory_profiles_public;

-- STEP 7: Verify no broken references
-- SELECT proname, prosrc FROM pg_proc WHERE prosrc LIKE '%directory_profiles_public%'
-- Expected: only references in comments or in admin-only paths that intentionally use the old name
