-- ============================================================
-- Feature H1: Placement Dashboard Analytics
-- Wave 2, Feature 7 of the SQL Features Playbook
-- ============================================================
-- Creates:
-- 1. A materialized view for placement funnel analytics
-- 2. An RPC to fetch funnel data for the placement dashboard
-- 3. An RPC for department-wise placement summary (H2)
-- 4. An RPC for job posting funnel (H4)
-- ============================================================

-- ============================================================
-- 1. Materialized View: placement_funnel_mv
-- Aggregates job_applications by placement_stage for funnel viz
-- ============================================================
CREATE MATERIALIZED VIEW IF NOT EXISTS public.placement_funnel_mv AS
SELECT
  pd.id AS drive_id,
  pd.title AS drive_title,
  pd.company_id,
  c.name AS company_name,
  pd.academic_year,
  pd.season,
  pd.status AS drive_status,
  j.id AS job_id,
  j.title AS job_title,
  j.department AS job_department,
  -- Funnel counts by stage
  COUNT(*) FILTER (WHERE ja.placement_stage IS NOT NULL OR ja.id IS NOT NULL) AS total_applied,
  COUNT(*) FILTER (WHERE ja.placement_stage IN ('screening', 'shortlisted', 'interview', 'offer', 'hired')) AS in_screening_or_beyond,
  COUNT(*) FILTER (WHERE ja.placement_stage IN ('shortlisted', 'interview', 'offer', 'hired')) AS shortlisted,
  COUNT(*) FILTER (WHERE ja.placement_stage IN ('interview', 'offer', 'hired')) AS interviewed,
  COUNT(*) FILTER (WHERE ja.placement_stage IN ('offer', 'hired')) AS offered,
  COUNT(*) FILTER (WHERE ja.placement_stage = 'hired') AS hired,
  COUNT(*) FILTER (WHERE ja.placement_stage = 'rejected') AS rejected,
  COUNT(*) FILTER (WHERE ja.placement_stage = 'withdrawn') AS withdrawn,
  -- Conversion rates (computed at query time for freshness)
  MAX(ja.updated_at) AS last_activity_at
FROM public.placement_drives pd
LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
LEFT JOIN public.companies c ON c.id = pd.company_id
LEFT JOIN public.job_applications ja ON ja.placement_drive_id = pd.id
WHERE COALESCE(pd.is_deleted, false) = false
GROUP BY pd.id, pd.title, pd.company_id, c.name, pd.academic_year, pd.season, pd.status, j.id, j.title, j.department
WITH DATA;

-- Unique index for refresh
CREATE UNIQUE INDEX IF NOT EXISTS idx_placement_funnel_mv_drive_job
  ON public.placement_funnel_mv (drive_id, job_id);

-- Grant access
GRANT SELECT ON public.placement_funnel_mv TO authenticated, service_role;

-- ============================================================
-- 2. RPC: get_placement_funnel
-- Returns funnel data for the placement dashboard
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_placement_funnel(
  p_academic_year text DEFAULT NULL,
  p_drive_id      uuid  DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH funnel AS (
    SELECT
      drive_id, drive_title, company_name, academic_year, season, drive_status,
      job_id, job_title, job_department,
      total_applied, in_screening_or_beyond, shortlisted, interviewed, offered, hired,
      rejected, withdrawn,
      -- Conversion rates
      CASE WHEN total_applied > 0 THEN round((shortlisted::numeric / total_applied) * 100, 1) ELSE 0 END AS screening_to_shortlist_pct,
      CASE WHEN shortlisted > 0 THEN round((interviewed::numeric / shortlisted) * 100, 1) ELSE 0 END AS shortlist_to_interview_pct,
      CASE WHEN interviewed > 0 THEN round((offered::numeric / interviewed) * 100, 1) ELSE 0 END AS interview_to_offer_pct,
      CASE WHEN offered > 0 THEN round((hired::numeric / offered) * 100, 1) ELSE 0 END AS offer_to_hire_pct,
      CASE WHEN total_applied > 0 THEN round((hired::numeric / total_applied) * 100, 1) ELSE 0 END AS overall_conversion_pct
    FROM public.placement_funnel_mv
    WHERE (p_academic_year IS NULL OR academic_year = p_academic_year)
      AND (p_drive_id IS NULL OR drive_id = p_drive_id)
      AND total_applied > 0
  ),
  -- Aggregate funnel totals across all drives
  totals AS (
    SELECT
      SUM(total_applied) AS sum_applied,
      SUM(in_screening_or_beyond) AS sum_screening,
      SUM(shortlisted) AS sum_shortlisted,
      SUM(interviewed) AS sum_interviewed,
      SUM(offered) AS sum_offered,
      SUM(hired) AS sum_hired,
      SUM(rejected) AS sum_rejected,
      SUM(withdrawn) AS sum_withdrawn,
      COUNT(DISTINCT drive_id) AS drive_count,
      COUNT(DISTINCT job_id) AS job_count
    FROM funnel
  )
  SELECT jsonb_build_object(
    'funnel_stages', jsonb_build_array(
      jsonb_build_object('stage', 'Applied', 'count', COALESCE(t.sum_applied, 0), 'label', 'Total applications'),
      jsonb_build_object('stage', 'Screening', 'count', COALESCE(t.sum_screening, 0), 'label', 'Passed initial screening'),
      jsonb_build_object('stage', 'Shortlisted', 'count', COALESCE(t.sum_shortlisted, 0), 'label', 'Shortlisted'),
      jsonb_build_object('stage', 'Interviewed', 'count', COALESCE(t.sum_interviewed, 0), 'label', 'Interviewed'),
      jsonb_build_object('stage', 'Offered', 'count', COALESCE(t.sum_offered, 0), 'label', 'Offered'),
      jsonb_build_object('stage', 'Hired', 'count', COALESCE(t.sum_hired, 0), 'label', 'Hired')
    ),
    'totals', jsonb_build_object(
      'total_applied', COALESCE(t.sum_applied, 0),
      'total_screening', COALESCE(t.sum_screening, 0),
      'total_shortlisted', COALESCE(t.sum_shortlisted, 0),
      'total_interviewed', COALESCE(t.sum_interviewed, 0),
      'total_offered', COALESCE(t.sum_offered, 0),
      'total_hired', COALESCE(t.sum_hired, 0),
      'total_rejected', COALESCE(t.sum_rejected, 0),
      'total_withdrawn', COALESCE(t.sum_withdrawn, 0),
      'drive_count', COALESCE(t.drive_count, 0),
      'job_count', COALESCE(t.job_count, 0),
      'overall_conversion_pct', CASE WHEN COALESCE(t.sum_applied, 0) > 0
        THEN round((COALESCE(t.sum_hired, 0)::numeric / t.sum_applied) * 100, 1) ELSE 0 END,
      'offer_acceptance_pct', CASE WHEN COALESCE(t.sum_offered, 0) > 0
        THEN round((COALESCE(t.sum_hired, 0)::numeric / t.sum_offered) * 100, 1) ELSE 0 END
    ),
    'by_drive', COALESCE(jsonb_agg(jsonb_build_object(
      'drive_id', f.drive_id, 'drive_title', f.drive_title, 'company_name', f.company_name,
      'academic_year', f.academic_year, 'season', f.season, 'drive_status', f.drive_status,
      'job_title', f.job_title, 'job_department', f.job_department,
      'total_applied', f.total_applied, 'shortlisted', f.shortlisted,
      'interviewed', f.interviewed, 'offered', f.offered, 'hired', f.hired,
      'rejected', f.rejected, 'withdrawn', f.withdrawn,
      'overall_conversion_pct', f.overall_conversion_pct
    ) ORDER BY f.total_applied DESC), '[]'::jsonb)
  ) INTO v_result
  FROM funnel f, totals t;

  RETURN COALESCE(v_result, jsonb_build_object(
    'funnel_stages', '[]'::jsonb,
    'totals', jsonb_build_object(),
    'by_drive', '[]'::jsonb
  ));
END;
$$;

REVOKE ALL ON FUNCTION public.get_placement_funnel(text, uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_placement_funnel(text, uuid) TO authenticated, service_role;

-- ============================================================
-- 3. RPC: get_department_placement_summary (Feature H2)
-- Returns placement stats grouped by department
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_department_placement_summary(
  p_academic_year text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH dept_stats AS (
    SELECT
      COALESCE(j.department, p.department, 'Unspecified') AS department,
      COUNT(DISTINCT ja.id) AS total_applications,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage IN ('shortlisted', 'interview', 'offer', 'hired')) AS shortlisted,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage IN ('interview', 'offer', 'hired')) AS interviewed,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage IN ('offer', 'hired')) AS offered,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'hired') AS hired,
      COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'rejected') AS rejected,
      COUNT(DISTINCT j.id) AS unique_jobs,
      COUNT(DISTINCT pd.id) AS unique_drives
    FROM public.job_applications ja
    LEFT JOIN public.jobs j ON j.id = ja.job_id
    LEFT JOIN public.profiles p ON p.id = ja.applicant_id
    LEFT JOIN public.placement_drives pd ON pd.id = ja.placement_drive_id
    WHERE (p_academic_year IS NULL OR pd.academic_year = p_academic_year)
      AND ja.placement_drive_id IS NOT NULL
    GROUP BY COALESCE(j.department, p.department, 'Unspecified')
  )
  SELECT jsonb_build_object(
    'departments', COALESCE(jsonb_agg(jsonb_build_object(
      'department', d.department,
      'total_applications', d.total_applications,
      'shortlisted', d.shortlisted,
      'interviewed', d.interviewed,
      'offered', d.offered,
      'hired', d.hired,
      'rejected', d.rejected,
      'unique_jobs', d.unique_jobs,
      'unique_drives', d.unique_drives,
      'placement_rate_pct', CASE WHEN d.total_applications > 0
        THEN round((d.hired::numeric / d.total_applications) * 100, 1) ELSE 0 END,
      'shortlist_rate_pct', CASE WHEN d.total_applications > 0
        THEN round((d.shortlisted::numeric / d.total_applications) * 100, 1) ELSE 0 END
    ) ORDER BY d.total_applications DESC), '[]'::jsonb)
  ) INTO v_result FROM dept_stats d;

  RETURN COALESCE(v_result, jsonb_build_object('departments', '[]'::jsonb));
END;
$$;

REVOKE ALL ON FUNCTION public.get_department_placement_summary(text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_department_placement_summary(text) TO authenticated, service_role;

-- ============================================================
-- 4. RPC: get_job_posting_funnel (Feature H4)
-- Returns funnel data for a specific job posting
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_job_posting_funnel(
  p_job_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH job_stats AS (
    SELECT
      j.id, j.title, j.company_name, j.department, j.location,
      j.created_at, j.deadline, j.application_deadline,
      COUNT(ja.id) AS total_applications,
      COUNT(ja.id) FILTER (WHERE ja.status = 'submitted' OR ja.placement_stage = 'applied') AS submitted,
      COUNT(ja.id) FILTER (WHERE ja.status = 'under_review' OR ja.placement_stage = 'screening') AS under_review,
      COUNT(ja.id) FILTER (WHERE ja.status = 'shortlisted' OR ja.placement_stage = 'shortlisted') AS shortlisted,
      COUNT(ja.id) FILTER (WHERE ja.status = 'interviewing' OR ja.placement_stage = 'interview') AS interviewing,
      COUNT(ja.id) FILTER (WHERE ja.status = 'offered' OR ja.placement_stage = 'offer') AS offered,
      COUNT(ja.id) FILTER (WHERE ja.status = 'hired' OR ja.placement_stage = 'hired') AS hired,
      COUNT(ja.id) FILTER (WHERE ja.status = 'rejected' OR ja.placement_stage = 'rejected') AS rejected,
      COUNT(ja.id) FILTER (WHERE ja.status = 'withdrawn' OR ja.placement_stage = 'withdrawn') AS withdrawn,
      -- Time metrics
      AVG(EXTRACT(EPOCH FROM (ja.updated_at - ja.submitted_at)) / 86400) FILTER (WHERE ja.placement_stage IN ('offer', 'hired')) AS avg_days_to_offer
    FROM public.jobs j
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE (p_job_id IS NULL OR j.id = p_job_id)
      AND j.is_active = true
    GROUP BY j.id, j.title, j.company_name, j.department, j.location, j.created_at, j.deadline, j.application_deadline
  )
  SELECT jsonb_build_object(
    'jobs', COALESCE(jsonb_agg(jsonb_build_object(
      'job_id', s.id, 'title', s.title, 'company_name', s.company_name,
      'department', s.department, 'location', s.location,
      'created_at', s.created_at, 'deadline', s.deadline,
      'application_deadline', s.application_deadline,
      'funnel', jsonb_build_array(
        jsonb_build_object('stage', 'Submitted', 'count', s.submitted),
        jsonb_build_object('stage', 'Under Review', 'count', s.under_review),
        jsonb_build_object('stage', 'Shortlisted', 'count', s.shortlisted),
        jsonb_build_object('stage', 'Interviewing', 'count', s.interviewing),
        jsonb_build_object('stage', 'Offered', 'count', s.offered),
        jsonb_build_object('stage', 'Hired', 'count', s.hired)
      ),
      'total_applications', s.total_applications,
      'submitted', s.submitted, 'under_review', s.under_review,
      'shortlisted', s.shortlisted, 'interviewing', s.interviewing,
      'offered', s.offered, 'hired', s.hired,
      'rejected', s.rejected, 'withdrawn', s.withdrawn,
      'avg_days_to_offer', CASE WHEN s.avg_days_to_offer IS NOT NULL
        THEN round(s.avg_days_to_offer, 1) ELSE null END,
      'conversion_rate_pct', CASE WHEN s.total_applications > 0
        THEN round((s.hired::numeric / s.total_applications) * 100, 1) ELSE 0 END
    ) ORDER BY s.total_applications DESC), '[]'::jsonb)
  ) INTO v_result FROM job_stats s;

  RETURN COALESCE(v_result, jsonb_build_object('jobs', '[]'::jsonb));
END;
$$;

REVOKE ALL ON FUNCTION public.get_job_posting_funnel(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_job_posting_funnel(uuid) TO authenticated, service_role;

COMMENT ON MATERIALIZED VIEW public.placement_funnel_mv IS
  'Feature H1: Materialized view for placement funnel analytics. Refresh with REFRESH MATERIALIZED VIEW CONCURRENTLY.';
COMMENT ON FUNCTION public.get_placement_funnel(text, uuid) IS
  'Feature H1: Returns placement funnel data (applied → screening → shortlisted → interviewed → offered → hired) with conversion rates.';
COMMENT ON FUNCTION public.get_department_placement_summary(text) IS
  'Feature H2: Returns placement stats grouped by department with placement rates.';
COMMENT ON FUNCTION public.get_job_posting_funnel(uuid) IS
  'Feature H4: Returns funnel data for job postings (submitted → reviewed → shortlisted → interviewing → offered → hired).';
