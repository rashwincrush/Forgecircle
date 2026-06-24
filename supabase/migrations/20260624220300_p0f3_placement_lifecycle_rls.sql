-- ----------------------------------------------------------------------------
-- P0 Placement Lifecycle RLS
-- Allow placement_officer to insert companies and jobs so the full
-- placement lifecycle can be exercised through the UI.
-- ----------------------------------------------------------------------------

-- Companies: placement staff can insert
DROP POLICY IF EXISTS "companies_insert_admin" ON public.companies;
CREATE POLICY "companies_insert_admin" ON public.companies
  FOR INSERT TO authenticated
  WITH CHECK (public.app_is_admin() OR public.fc_is_placement_officer());

-- Jobs: placement staff can insert placement-related jobs
DROP POLICY IF EXISTS "jobs_insert_placement_staff" ON public.jobs;
CREATE POLICY "jobs_insert_placement_staff" ON public.jobs
  FOR INSERT TO authenticated
  WITH CHECK (public.app_is_admin() OR public.fc_is_placement_officer());

-- Summary RPC: placement staff can view drive summaries
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(p_placement_drive_id uuid)
  RETURNS TABLE(total_jobs bigint, total_applications bigint, total_shortlisted bigint, total_offers bigint, total_hired bigint)
  LANGUAGE plpgsql
  SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    IF NOT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text, 'placement_officer'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;
    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'shortlisted'::text)::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'offer'::text)::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'hired'::text)::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $$;
