-- 021e_recommend_mentors_for_user.sql
-- Canonical mentor recommendation for the forge schema.
-- Returns { items: [...], total_count: N } with the fields the
-- find-mentor-match Edge Function expects.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.recommend_mentors_for_user(
  p_user_id uuid DEFAULT auth.uid(),
  p_limit integer DEFAULT 10,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := GREATEST(1, LEAST(COALESCE(p_limit, 10), 50));
  v_offset int := GREATEST(0, COALESCE(p_offset, 0));
  v_items jsonb;
  v_total bigint;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_agg(row_to_json(r) ORDER BY r.score DESC, r.rating DESC)
  INTO v_items
  FROM (
    SELECT
      p.id AS user_id,
      p.full_name,
      p.avatar_url,
      p.headline,
      p.current_position,
      p.current_company,
      p.company_name,
      p.industry,
      d.name AS department,
      p.location,
      p.graduation_year,
      mp.expertise AS areas_of_expertise,
      mp.bio AS mentoring_statement,
      p.is_available_for_mentorship AS is_accepting_mentees,
      mp.max_mentees,
      NULL::integer AS mentoring_capacity_hours,
      mp.rating,
      mp.total_sessions,
      0::int AS score
    FROM forge.mentor_profiles mp
    JOIN forge.profiles p ON p.id = mp.user_id
    LEFT JOIN forge.departments d ON d.id = p.department_id
    WHERE mp.is_active = true
      AND p.is_deleted = false
      AND p.id <> v_user_id
    LIMIT v_limit OFFSET v_offset
  ) r;

  SELECT COUNT(*)
  INTO v_total
  FROM forge.mentor_profiles mp
  JOIN forge.profiles p ON p.id = mp.user_id
  WHERE mp.is_active = true
    AND p.is_deleted = false
    AND p.id <> v_user_id;

  RETURN jsonb_build_object(
    'items', COALESCE(v_items, '[]'::jsonb),
    'total_count', v_total
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.recommend_mentors_for_user(uuid, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.recommend_mentors_for_user(uuid, integer, integer) TO authenticated, service_role;
