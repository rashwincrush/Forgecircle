-- ============================================================
-- Feature G2: Drives Matching Your Profile (Scored Eligibility)
-- Wave 2, Feature 10 of the SQL Features Playbook
-- ============================================================
-- Returns placement drives with eligibility scoring based on:
-- - Department match (from eligibility rules)
-- - Batch match (from eligibility rules)
-- - CGPA requirement (from eligibility rules)
-- - Backlog status (from eligibility rules)
-- ============================================================

CREATE OR REPLACE FUNCTION public.get_drives_matching_profile(
  p_user_id uuid DEFAULT NULL,
  p_limit   integer DEFAULT 10
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_department text;
  v_graduation_year integer;
  v_cgpa numeric;
  v_backlog_status text;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get student profile data
  SELECT p.department, p.graduation_year, spp.cgpa, spp.backlog_status
  INTO v_department, v_graduation_year, v_cgpa, v_backlog_status
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  WHERE p.id = v_profile_id;

  WITH scored_drives AS (
    SELECT
      pd.id, pd.title, pd.description, pd.academic_year, pd.season,
      pd.drive_type, pd.status, pd.open_at, pd.close_at,
      pd.company_id, c.name AS company_name, c.logo_url AS company_logo,
      -- Count of jobs in this drive
      (SELECT count(*) FROM public.jobs j WHERE j.placement_drive_id = pd.id AND j.is_active = true) AS job_count,
      -- Eligibility scoring
      (
        CASE
          WHEN er.eligible_departments IS NULL OR array_length(er.eligible_departments, 1) IS NULL THEN 1
          WHEN v_department IS NOT NULL AND EXISTS (
            SELECT 1 FROM unnest(er.eligible_departments) d
            WHERE lower(trim(d)) = lower(trim(v_department))
          ) THEN 1
          ELSE 0
        END
      ) AS dept_eligible,
      (
        CASE
          WHEN er.eligible_batches IS NULL OR array_length(er.eligible_batches, 1) IS NULL THEN 1
          WHEN v_graduation_year IS NOT NULL AND v_graduation_year::text = ANY(er.eligible_batches) THEN 1
          ELSE 0
        END
      ) AS batch_eligible,
      (
        CASE
          WHEN er.min_cgpa IS NULL THEN 1
          WHEN v_cgpa IS NOT NULL AND v_cgpa >= er.min_cgpa THEN 1
          ELSE 0
        END
      ) AS cgpa_eligible,
      (
        CASE
          WHEN er.max_backlogs IS NULL OR er.max_backlogs = 0 THEN
            CASE WHEN v_backlog_status IS NULL OR v_backlog_status = 'none' OR v_backlog_status = 'cleared' THEN 1 ELSE 0 END
          ELSE
            CASE WHEN v_backlog_status IS NULL OR v_backlog_status != 'active' THEN 1 ELSE 0 END
          END
      ) AS backlog_eligible,
      -- Match reasons
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN er.eligible_departments IS NOT NULL AND array_length(er.eligible_departments, 1) > 0
               AND v_department IS NOT NULL AND EXISTS (
                 SELECT 1 FROM unnest(er.eligible_departments) d
                 WHERE lower(trim(d)) = lower(trim(v_department))
               )
               THEN jsonb_build_object('field', 'department', 'label', 'Your dept is eligible') END,
          CASE WHEN er.eligible_batches IS NOT NULL AND array_length(er.eligible_batches, 1) > 0
               AND v_graduation_year IS NOT NULL AND v_graduation_year::text = ANY(er.eligible_batches)
               THEN jsonb_build_object('field', 'batch', 'label', v_graduation_year || ' batch eligible') END,
          CASE WHEN er.min_cgpa IS NOT NULL AND v_cgpa IS NOT NULL AND v_cgpa >= er.min_cgpa
               THEN jsonb_build_object('field', 'cgpa', 'label', 'CGPA ' || v_cgpa || ' >= ' || er.min_cgpa) END,
          CASE WHEN er.max_backlogs IS NOT NULL AND er.max_backlogs = 0
               AND (v_backlog_status IS NULL OR v_backlog_status IN ('none', 'cleared'))
               THEN jsonb_build_object('field', 'backlog', 'label', 'No active backlogs') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons,
      -- Eligibility issues (what's blocking)
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN er.eligible_departments IS NOT NULL AND array_length(er.eligible_departments, 1) > 0
               AND (v_department IS NULL OR NOT EXISTS (
                 SELECT 1 FROM unnest(er.eligible_departments) d
                 WHERE lower(trim(d)) = lower(trim(v_department))
               ))
               THEN jsonb_build_object('field', 'department', 'label', 'Your department is not in the eligible list') END,
          CASE WHEN er.eligible_batches IS NOT NULL AND array_length(er.eligible_batches, 1) > 0
               AND (v_graduation_year IS NULL OR NOT v_graduation_year::text = ANY(er.eligible_batches))
               THEN jsonb_build_object('field', 'batch', 'label', 'Your batch is not eligible') END,
          CASE WHEN er.min_cgpa IS NOT NULL AND (v_cgpa IS NULL OR v_cgpa < er.min_cgpa)
               THEN jsonb_build_object('field', 'cgpa', 'label', 'Need CGPA >= ' || er.min_cgpa || 
                    CASE WHEN v_cgpa IS NOT NULL THEN ' (you have ' || v_cgpa || ')' ELSE '' END) END,
          CASE WHEN er.max_backlogs IS NOT NULL AND er.max_backlogs = 0 AND v_backlog_status = 'active'
               THEN jsonb_build_object('field', 'backlog', 'label', 'Active backlogs not allowed') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS eligibility_issues
    FROM public.placement_drives pd
    LEFT JOIN public.companies c ON c.id = pd.company_id
    LEFT JOIN public.placement_eligibility_rules er ON er.placement_drive_id = pd.id AND er.is_active = true
    WHERE pd.status IN ('open', 'draft')
      AND COALESCE(pd.is_deleted, false) = false
      AND (pd.close_at IS NULL OR pd.close_at >= now())
  ),
  ranked AS (
    SELECT s.*,
      (s.dept_eligible + s.batch_eligible + s.cgpa_eligible + s.backlog_eligible) AS eligibility_score,
      count(*) OVER () AS total_count
    FROM scored_drives s
    ORDER BY
      (s.dept_eligible + s.batch_eligible + s.cgpa_eligible + s.backlog_eligible) DESC,
      s.job_count DESC,
      s.title
    LIMIT greatest(1, least(p_limit, 50))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'description', r.description,
      'academic_year', r.academic_year, 'season', r.season,
      'drive_type', r.drive_type, 'status', r.status,
      'open_at', r.open_at, 'close_at', r.close_at,
      'company_name', r.company_name, 'company_logo', r.company_logo,
      'job_count', r.job_count,
      'eligibility_score', r.eligibility_score,
      'is_eligible', r.eligibility_score = 4,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'eligibility_issues', COALESCE(r.eligibility_issues, '[]'::jsonb)
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.get_drives_matching_profile(uuid, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_drives_matching_profile(uuid, integer) TO authenticated, service_role;

COMMENT ON FUNCTION public.get_drives_matching_profile(uuid, integer) IS
  'Feature G2: Returns placement drives with eligibility scoring based on department, batch, CGPA, and backlog rules.';
