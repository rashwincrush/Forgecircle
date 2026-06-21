-- ============================================================================
-- Phase 5A.2: Create missing placement report RPCs
-- ============================================================================
-- Purpose: The 4 report RPCs referenced by the frontend (AdminPlacementReportsPage)
--          were present in the local Phase 3B migration file but not created
--          in the live database. This migration creates them idempotently with
--          admin body checks and revokes anon/PUBLIC EXECUTE.
--
-- Functions created:
--   - get_department_placement_report(p_drive_id UUID)
--   - get_batch_placement_report(p_drive_id UUID)
--   - get_company_hiring_report(p_drive_id UUID)
--   - get_unplaced_students(p_drive_id UUID)
--
-- All use SECURITY INVOKER and require admin/super_admin role.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. get_department_placement_report
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_department_placement_report(
  p_drive_id UUID
)
RETURNS TABLE (
  department TEXT,
  total_applications BIGINT,
  total_shortlisted BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.department, 'Unknown') AS department,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.department
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- 2. get_batch_placement_report
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_batch_placement_report(
  p_drive_id UUID
)
RETURNS TABLE (
  batch TEXT,
  total_applications BIGINT,
  total_shortlisted BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.batch, 'Unknown') AS batch,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.batch
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- 3. get_company_hiring_report
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_company_hiring_report(
  p_drive_id UUID
)
RETURNS TABLE (
  company_name TEXT,
  total_jobs BIGINT,
  total_applications BIGINT,
  total_offered BIGINT,
  total_hired BIGINT
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(j.company_name, 'Unknown') AS company_name,
    COUNT(DISTINCT j.id) AS total_jobs,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.jobs j
  LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    AND ja.placement_drive_id = p_drive_id
  WHERE j.placement_drive_id = p_drive_id
  GROUP BY j.company_name
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- ---------------------------------------------------------------------------
-- 4. get_unplaced_students
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_unplaced_students(
  p_drive_id UUID
)
RETURNS TABLE (
  profile_id UUID,
  full_name TEXT,
  email TEXT,
  department TEXT,
  batch TEXT,
  cgpa NUMERIC
)
LANGUAGE plpgsql
SECURITY INVOKER
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
    p.email,
    p.department,
    p.batch,
    spp.cgpa
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND ja.id IS NULL
  ORDER BY p.department, p.batch, p.full_name;
END;
$$;

-- ---------------------------------------------------------------------------
-- 5. Grants: authenticated only, no anon/PUBLIC
-- ---------------------------------------------------------------------------
GRANT EXECUTE ON FUNCTION public.get_department_placement_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_unplaced_students(UUID) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.get_department_placement_report(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_unplaced_students(UUID) FROM anon;

REVOKE EXECUTE ON FUNCTION public.get_department_placement_report(UUID) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_unplaced_students(UUID) FROM PUBLIC;

-- ---------------------------------------------------------------------------
-- 6. Rollback notes
-- ---------------------------------------------------------------------------
-- To rollback this migration:
--   DROP FUNCTION IF EXISTS public.get_department_placement_report(UUID);
--   DROP FUNCTION IF EXISTS public.get_batch_placement_report(UUID);
--   DROP FUNCTION IF EXISTS public.get_company_hiring_report(UUID);
--   DROP FUNCTION IF EXISTS public.get_unplaced_students(UUID);
-- ============================================================================
