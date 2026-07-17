-- FC-OUTCOME-3B: Placement Outcome Cross-Drive Summary (P1)
-- Source of truth: reports/FC_OUTCOME_3A_PLACEMENT_OUTCOME_DEFINITION_FREEZE.md
--
-- Frozen denominator (Option A): approved, non-deleted students with
-- profiles.placement_profile_complete = true.
-- Frozen numerator: distinct applicant_id where job_applications.placement_status = 'hired'.
-- Canonical status column: job_applications.placement_status only.
-- placement_stage is intentionally NOT used for P1 reporting.

CREATE OR REPLACE FUNCTION public.get_placement_outcome_summary(
  p_academic_year TEXT DEFAULT NULL,
  p_department TEXT DEFAULT NULL,
  p_batch TEXT DEFAULT NULL
)
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_total_eligible BIGINT;
  v_applied BIGINT;
  v_shortlisted BIGINT;
  v_interviewed BIGINT;
  v_offered BIGINT;
  v_hired BIGINT;
  v_unplaced BIGINT;
  v_placement_percentage NUMERIC;
  v_department_wise JSON;
  v_batch_wise JSON;
  v_company_wise JSON;
  v_unplaced_students JSON;
  v_result JSON;
BEGIN
  -- Role body-check: admin, super_admin, or placement_officer only
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text, 'placement_officer'::text]::public.app_role_enum[])
      AND p.approval_status = 'approved'::public.profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin or placement officer access required';
  END IF;

  -- Clean up any leftover temp tables from a previous aborted run in this session
  DROP TABLE IF EXISTS _fc3b_eligible, _fc3b_scoped_apps, _fc3b_apps_with_profile;

  -- Eligible students (denominator) — approved, non-deleted, profile-complete
  CREATE TEMP TABLE _fc3b_eligible AS
  SELECT
    p.id,
    p.full_name,
    p.first_name,
    p.last_name,
    p.email,
    p.department,
    p.batch
  FROM public.profiles p
  WHERE p.role = 'student'
    AND p.approval_status = 'approved'::public.profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND p.placement_profile_complete = true
    AND (p_department IS NULL OR p.department = p_department)
    AND (p_batch IS NULL OR p.batch = p_batch);

  -- Applications scoped to non-deleted drives via jobs (the canonical join path)
  CREATE TEMP TABLE _fc3b_scoped_apps AS
  SELECT
    ja.applicant_id,
    ja.placement_status,
    j.company_name
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  JOIN public.placement_drives pd ON pd.id = j.placement_drive_id
  WHERE COALESCE(pd.is_deleted, false) = false
    AND (p_academic_year IS NULL OR pd.academic_year = p_academic_year)
    AND ja.placement_status IS NOT NULL;

  -- Applications with profile dimensions for group-by drill-downs
  CREATE TEMP TABLE _fc3b_apps_with_profile AS
  SELECT sa.*, p.department, p.batch
  FROM _fc3b_scoped_apps sa
  JOIN public.profiles p ON p.id = sa.applicant_id;

  -- Aggregate counts
  SELECT COUNT(*) FROM _fc3b_eligible INTO v_total_eligible;
  SELECT COUNT(DISTINCT applicant_id) FROM _fc3b_scoped_apps INTO v_applied;
  SELECT COUNT(DISTINCT applicant_id) FROM _fc3b_scoped_apps WHERE placement_status = 'shortlisted' INTO v_shortlisted;
  SELECT COUNT(DISTINCT applicant_id) FROM _fc3b_scoped_apps WHERE placement_status IN ('interview_scheduled', 'interview_completed') INTO v_interviewed;
  SELECT COUNT(DISTINCT applicant_id) FROM _fc3b_scoped_apps WHERE placement_status = 'offered' INTO v_offered;
  SELECT COUNT(DISTINCT applicant_id) FROM _fc3b_scoped_apps WHERE placement_status = 'hired' INTO v_hired;
  SELECT COUNT(DISTINCT e.id) FROM _fc3b_eligible e WHERE NOT EXISTS (
    SELECT 1 FROM _fc3b_scoped_apps a WHERE a.applicant_id = e.id AND a.placement_status = 'hired'
  ) INTO v_unplaced;

  -- Placement percentage: placed / eligible, rounded to 1 decimal, zero-safe
  v_placement_percentage := CASE
    WHEN v_total_eligible > 0 THEN ROUND((v_hired::NUMERIC / v_total_eligible::NUMERIC) * 100, 1)
    ELSE 0
  END;

  -- Department-wise drill-down
  SELECT COALESCE(json_agg(row_to_json(t) ORDER BY t.department), '[]'::json) INTO v_department_wise
  FROM (
    SELECT
      COALESCE(d.department, 'Unknown') AS department,
      COUNT(DISTINCT e.id) AS eligible,
      COUNT(DISTINCT a.applicant_id) AS applied,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'shortlisted') AS shortlisted,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status IN ('interview_scheduled', 'interview_completed')) AS interviewed,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'offered') AS offered,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'hired') AS hired,
      GREATEST(COUNT(DISTINCT e.id) - COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'hired'), 0) AS unplaced
    FROM (
      SELECT DISTINCT department FROM _fc3b_eligible
      UNION
      SELECT DISTINCT department FROM _fc3b_apps_with_profile
    ) d
    LEFT JOIN _fc3b_eligible e ON e.department = d.department
    LEFT JOIN _fc3b_apps_with_profile a ON a.department = d.department
    GROUP BY d.department
  ) t;

  -- Batch-wise drill-down
  SELECT COALESCE(json_agg(row_to_json(t) ORDER BY t.batch), '[]'::json) INTO v_batch_wise
  FROM (
    SELECT
      COALESCE(b.batch, 'Unknown') AS batch,
      COUNT(DISTINCT e.id) AS eligible,
      COUNT(DISTINCT a.applicant_id) AS applied,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'shortlisted') AS shortlisted,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status IN ('interview_scheduled', 'interview_completed')) AS interviewed,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'offered') AS offered,
      COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'hired') AS hired,
      GREATEST(COUNT(DISTINCT e.id) - COUNT(DISTINCT a.applicant_id) FILTER (WHERE a.placement_status = 'hired'), 0) AS unplaced
    FROM (
      SELECT DISTINCT batch FROM _fc3b_eligible
      UNION
      SELECT DISTINCT batch FROM _fc3b_apps_with_profile
    ) b
    LEFT JOIN _fc3b_eligible e ON e.batch = b.batch
    LEFT JOIN _fc3b_apps_with_profile a ON a.batch = b.batch
    GROUP BY b.batch
  ) t;

  -- Company-wise drill-down (offers and hires only)
  SELECT COALESCE(json_agg(row_to_json(t) ORDER BY t.company_name), '[]'::json) INTO v_company_wise
  FROM (
    SELECT
      COALESCE(company_name, 'Unknown') AS company_name,
      COUNT(DISTINCT applicant_id) FILTER (WHERE placement_status = 'offered') AS offered,
      COUNT(DISTINCT applicant_id) FILTER (WHERE placement_status = 'hired') AS hired
    FROM _fc3b_scoped_apps
    GROUP BY company_name
  ) t;

  -- Unplaced eligible students list
  SELECT COALESCE(json_agg(row_to_json(t) ORDER BY t.department, t.batch, t.full_name), '[]'::json) INTO v_unplaced_students
  FROM (
    SELECT
      e.id AS profile_id,
      COALESCE(e.full_name, TRIM(e.first_name || ' ' || e.last_name), e.email) AS full_name,
      e.email,
      COALESCE(e.department, 'Unknown') AS department,
      COALESCE(e.batch, 'Unknown') AS batch
    FROM _fc3b_eligible e
    WHERE NOT EXISTS (
      SELECT 1 FROM _fc3b_scoped_apps a WHERE a.applicant_id = e.id AND a.placement_status = 'hired'
    )
  ) t;

  -- Drop temp tables so the session is clean
  DROP TABLE IF EXISTS _fc3b_eligible, _fc3b_scoped_apps, _fc3b_apps_with_profile;

  v_result := json_build_object(
    'total_eligible_students', v_total_eligible,
    'applied_students', v_applied,
    'shortlisted_students', v_shortlisted,
    'interviewed_students', v_interviewed,
    'offers_received', v_offered,
    'final_placed_students', v_hired,
    'placement_percentage', v_placement_percentage,
    'department_wise', v_department_wise,
    'batch_wise', v_batch_wise,
    'company_wise', v_company_wise,
    'unplaced_students', v_unplaced_students
  );

  RETURN v_result;
END;
$$;

-- Permissions: revoke from anonymous and public, grant to authenticated
-- (body-check above enforces the actual role gate).
REVOKE EXECUTE ON FUNCTION public.get_placement_outcome_summary(TEXT, TEXT, TEXT) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_placement_outcome_summary(TEXT, TEXT, TEXT) TO authenticated;
