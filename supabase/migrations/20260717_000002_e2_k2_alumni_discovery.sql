-- ============================================================
-- Features E2 + K2: Alumni at This Company + People You May Know
-- Wave 1, Features 5-6 of the SQL Features Playbook
-- ============================================================
-- E2: Find alumni who work at the same company as the current user
-- K2: Suggest alumni the user may know based on department, batch,
--     skills, company, and location overlap (weighted scoring)
-- ============================================================

-- ============================================================
-- E2: Alumni at This Company
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_alumni_at_company(
  p_user_id uuid DEFAULT NULL,
  p_limit   integer DEFAULT 5
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_company text;
  v_department text;
  v_batch integer;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get the current user's company
  SELECT COALESCE(p.current_company, p.company_name), p.department, p.graduation_year
  INTO v_company, v_department, v_batch
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  IF v_company IS NULL OR trim(v_company) = '' THEN
    RETURN jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', null);
  END IF;

  WITH alumni AS (
    SELECT
      p.id, p.full_name, p.headline, p.current_position, p.current_company,
      p.company_name, p.department, p.graduation_year, p.avatar_url,
      p.location, p.skills, p.linkedin_url,
      CASE
        WHEN p.department IS NOT NULL AND v_department IS NOT NULL
             AND lower(trim(p.department)) = lower(trim(v_department)) THEN 1
        ELSE 0
      END AS same_department,
      CASE
        WHEN p.graduation_year IS NOT NULL AND v_batch IS NOT NULL
             AND p.graduation_year = v_batch THEN 1
        ELSE 0
      END AS same_batch,
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'accepted'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_connected
    FROM public.profiles p
    WHERE p.id != v_profile_id
      AND p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (
        lower(trim(COALESCE(p.current_company, ''))) = lower(trim(v_company))
        OR lower(trim(COALESCE(p.company_name, ''))) = lower(trim(v_company))
      )
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id, 'full_name', a.full_name, 'headline', a.headline,
      'current_position', a.current_position, 'company', COALESCE(a.current_company, a.company_name),
      'department', a.department, 'graduation_year', a.graduation_year,
      'avatar_url', a.avatar_url, 'location', a.location,
      'same_department', a.same_department, 'same_batch', a.same_batch,
      'is_connected', a.is_connected > 0
    ) ORDER BY (a.same_department + a.same_batch) DESC, a.full_name), '[]'::jsonb),
    'total_count', count(*),
    'company', v_company
  ) INTO v_result FROM alumni a;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0, 'company', v_company));
END;
$$;

REVOKE ALL ON FUNCTION public.get_alumni_at_company(uuid, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_alumni_at_company(uuid, integer) TO authenticated, service_role;

-- ============================================================
-- K2: People You May Know
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_people_you_may_know(
  p_user_id uuid DEFAULT NULL,
  p_limit   integer DEFAULT 5
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_department text;
  v_batch integer;
  v_location text;
  v_skills jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Get the current user's profile
  SELECT p.department, p.graduation_year, COALESCE(p.current_location, p.location), p.skills
  INTO v_department, v_batch, v_location, v_skills
  FROM public.profiles p
  WHERE p.id = v_profile_id;

  WITH scored AS (
    SELECT
      p.id, p.full_name, p.headline, p.current_position, p.current_company,
      p.company_name, p.department, p.graduation_year, p.avatar_url,
      p.location, p.skills, p.linkedin_url, p.role,
      -- Weighted scoring (same as job matching but for people):
      -- department ×3, batch ×3, skills ×2, location ×1
      (
        CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL
             AND lower(trim(p.department)) = lower(trim(v_department)) THEN 3 ELSE 0 END
        + CASE WHEN v_batch IS NOT NULL AND p.graduation_year IS NOT NULL
             AND p.graduation_year = v_batch THEN 3 ELSE 0 END
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array'
               THEN least(2, (
                 SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) AS user_skill
                   INTERSECT
                   SELECT jsonb_array_elements_text(p.skills) AS peer_skill
                 ) overlap
               )) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND p.location IS NOT NULL
             AND (lower(trim(p.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                  OR lower(trim(v_location)) ILIKE '%' || lower(trim(p.location)) || '%')
             THEN 1 ELSE 0 END
      ) AS connection_score,
      -- Build match reasons
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL
               AND lower(trim(p.department)) = lower(trim(v_department))
               THEN jsonb_build_object('field', 'department', 'label', 'Same dept: ' || p.department) END,
          CASE WHEN v_batch IS NOT NULL AND p.graduation_year IS NOT NULL
               AND p.graduation_year = v_batch
               THEN jsonb_build_object('field', 'batch', 'label', p.graduation_year || ' batch') END,
          CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND p.skills IS NOT NULL AND jsonb_typeof(p.skills) = 'array'
               AND (SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) INTERSECT
                   SELECT jsonb_array_elements_text(p.skills)
                 ) overlap) > 0
               THEN jsonb_build_object('field', 'skills', 'label',
                 (SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) INTERSECT
                   SELECT jsonb_array_elements_text(p.skills)
                 ) overlap) || ' shared skills') END,
          CASE WHEN v_location IS NOT NULL AND p.location IS NOT NULL
               AND (lower(trim(p.location)) ILIKE '%' || lower(trim(v_location)) || '%'
                    OR lower(trim(v_location)) ILIKE '%' || lower(trim(p.location)) || '%')
               THEN jsonb_build_object('field', 'location', 'label', p.location) END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons,
      -- Check if already connected
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'accepted'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_connected,
      -- Check if connection request already pending
      (
        SELECT count(*) FROM public.connections c
        WHERE c.status = 'pending'
          AND ((c.requester_id = v_profile_id AND c.addressee_id = p.id)
            OR (c.requester_id = p.id AND c.addressee_id = v_profile_id))
      ) AS is_pending
    FROM public.profiles p
    WHERE p.id != v_profile_id
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.role IN ('alumni', 'student')
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count
    FROM scored s
    WHERE s.connection_score >= 2  -- Minimum 2 connection signals
      AND s.is_connected = 0       -- Not already connected
    ORDER BY s.connection_score DESC, s.full_name
    LIMIT greatest(1, least(p_limit, 20))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'full_name', r.full_name, 'headline', r.headline,
      'current_position', r.current_position, 'company', COALESCE(r.current_company, r.company_name),
      'department', r.department, 'graduation_year', r.graduation_year,
      'avatar_url', r.avatar_url, 'location', r.location, 'role', r.role,
      'connection_score', r.connection_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'is_connected', r.is_connected > 0,
      'is_pending', r.is_pending > 0
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.get_people_you_may_know(uuid, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_people_you_may_know(uuid, integer) TO authenticated, service_role;

COMMENT ON FUNCTION public.get_alumni_at_company(uuid, integer) IS
  'Feature E2: Returns alumni who work at the same company as the user, with same_dept/batch flags.';
COMMENT ON FUNCTION public.get_people_you_may_know(uuid, integer) IS
  'Feature K2: Suggests alumni the user may know based on department, batch, skills, location (min 2 signals).';
