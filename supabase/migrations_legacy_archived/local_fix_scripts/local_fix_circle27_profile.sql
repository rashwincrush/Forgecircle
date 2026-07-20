-- Local compatibility patch for CIRCLE-27 Profile module
-- Closes P0/P1 blockers without dropping existing data.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- ============================================================================
-- 1. Feature flag
-- ============================================================================
INSERT INTO public.feature_flags (key, enabled)
VALUES ('profiles_enabled', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- ============================================================================
-- 2. Missing columns on profiles for admin approval workflow
-- ============================================================================
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS approval_reason text,
  ADD COLUMN IF NOT EXISTS rejection_reason text,
  ADD COLUMN IF NOT EXISTS rejected_by uuid,
  ADD COLUMN IF NOT EXISTS rejection_date timestamp with time zone,
  ADD COLUMN IF NOT EXISTS verification_notes text,
  ADD COLUMN IF NOT EXISTS verification_reviewed_by uuid,
  ADD COLUMN IF NOT EXISTS verification_reviewed_at timestamp with time zone;

-- ============================================================================
-- 3. profile_approval_audit (canonical) + profile_approval_log alias
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.profile_approval_audit (
    id uuid DEFAULT gen_random_uuid() NOT NULL PRIMARY KEY,
    profile_id uuid NOT NULL,
    admin_id uuid,
    old_approval_status public.profile_approval_status,
    new_approval_status public.profile_approval_status,
    old_is_approved boolean,
    new_is_approved boolean,
    old_alumni_verification_status text,
    new_alumni_verification_status text,
    decision text NOT NULL,
    notes text,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT profile_approval_audit_decision_ck
      CHECK (decision = ANY (ARRAY['approve', 'reject', 'block', 'unblock', 'deactivate', 'reactivate']))
);

CREATE INDEX IF NOT EXISTS idx_profile_approval_audit_profile_id
  ON public.profile_approval_audit(profile_id);
CREATE INDEX IF NOT EXISTS idx_profile_approval_audit_created_at
  ON public.profile_approval_audit(created_at DESC);

ALTER TABLE public.profile_approval_audit ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS profile_approval_audit_admin_select ON public.profile_approval_audit;
CREATE POLICY profile_approval_audit_admin_select ON public.profile_approval_audit
  FOR SELECT TO authenticated
  USING ((SELECT auth.uid() AS uid) IN (
    SELECT id FROM public.profiles WHERE role IN ('admin', 'super_admin')
  ));

DROP POLICY IF EXISTS profile_approval_audit_admin_insert ON public.profile_approval_audit;
CREATE POLICY profile_approval_audit_admin_insert ON public.profile_approval_audit
  FOR INSERT TO authenticated
  WITH CHECK ((SELECT auth.uid() AS uid) IN (
    SELECT id FROM public.profiles WHERE role IN ('admin', 'super_admin')
  ));

REVOKE ALL ON public.profile_approval_audit FROM PUBLIC, anon;
GRANT SELECT, INSERT ON public.profile_approval_audit TO authenticated;

CREATE OR REPLACE VIEW public.profile_approval_log AS
  SELECT * FROM public.profile_approval_audit;

REVOKE ALL ON public.profile_approval_log FROM PUBLIC, anon;
GRANT SELECT ON public.profile_approval_log TO authenticated;

-- ============================================================================
-- 4. Helper functions
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.get_user_role(auth.uid());
$$;

CREATE OR REPLACE FUNCTION public.app_is_admin_of(p_user uuid)
RETURNS boolean
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
DECLARE
  v_prev text;
  v_profile_role text;
  result boolean;
BEGIN
  v_prev := current_setting('row_security', true);
  PERFORM set_config('row_security', 'off', true);

  SELECT p.role INTO v_profile_role
  FROM public.profiles p
  WHERE p.id = p_user;

  result := coalesce(v_profile_role, '') IN ('admin', 'super_admin');

  PERFORM set_config('row_security', coalesce(v_prev, 'on'), true);
  RETURN coalesce(result, false);
EXCEPTION WHEN OTHERS THEN
  PERFORM set_config('row_security', coalesce(v_prev, 'on'), true);
  RETURN false;
END;
$$;

CREATE OR REPLACE FUNCTION public.app_is_admin()
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.app_is_admin_of(auth.uid());
$$;

CREATE OR REPLACE FUNCTION public.job_is_owned_by_user(p_job_id uuid, p_user uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    LEFT JOIN public.companies c ON c.id = j.company_id
    WHERE j.id = p_job_id
      AND (j.created_by = p_user OR c.created_by = p_user)
  );
$$;

REVOKE ALL ON FUNCTION public.get_user_role() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_role() TO authenticated;

REVOKE ALL ON FUNCTION public.app_is_admin() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_is_admin() TO authenticated;

REVOKE ALL ON FUNCTION public.app_is_admin_of(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.app_is_admin_of(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.job_is_owned_by_user(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.job_is_owned_by_user(uuid, uuid) TO authenticated;

-- ============================================================================
-- 5. can_employer_view_profile
-- ============================================================================
CREATE OR REPLACE FUNCTION public.can_employer_view_profile(
    p_target_id uuid,
    p_user uuid DEFAULT auth.uid()
)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.user_id = p_target_id
      AND public.job_is_owned_by_user(ja.job_id, p_user)
  );
$$;

REVOKE ALL ON FUNCTION public.can_employer_view_profile(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_employer_view_profile(uuid, uuid) TO authenticated;

-- ============================================================================
-- 6. directory_profiles_public view (used by fetchProfile / AlumniProfile)
-- ============================================================================
DROP VIEW IF EXISTS public.directory_profiles_public;

CREATE OR REPLACE VIEW public.directory_profiles_public AS
SELECT
    p.id,
    p.first_name,
    p.last_name,
    p.full_name,
    p.graduation_year,
    p.degree_program,
    NULL::text AS department,
    p.current_job_title,
    p.company_name,
    p.location,
    p.location AS location_city,
    NULL::text AS location_country,
    p.avatar_url,
    p.role::text AS role,
    NULL::public.profile_approval_status AS approval_status,
    NULL::boolean AS is_active,
    NULL::boolean AS is_deleted,
    NULL::boolean AS show_in_directory,
    COALESCE(p.graduation_year, p.expected_graduation_year) AS batch_year,
    p.about,
    NULL::jsonb AS education,
    NULL::jsonb AS work_experience,
    NULL::jsonb AS skills,
    p.achievements,
    NULL::jsonb AS interests,
    NULL::text[] AS languages,
    p.degree_code,
    p.department_id,
    NULL::text AS cover_image,
    NULL::boolean AS is_verified,
    p.created_at,
    p.updated_at
FROM public.profiles p
WHERE p.is_active = true
  AND p.is_deleted = false
  AND p.show_in_directory = true
  AND p.approval_status = 'approved'
  AND p.role::text <> 'employer';

REVOKE ALL ON public.directory_profiles_public FROM PUBLIC, anon;
GRANT SELECT ON public.directory_profiles_public TO authenticated;

-- ============================================================================
-- 7. get_directory_profile
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_directory_profile(p_id uuid)
RETURNS TABLE (
    id uuid,
    first_name text,
    last_name text,
    graduation_year integer,
    degree_program text,
    department text,
    current_job_title text,
    company_name text,
    location text,
    avatar_url text,
    is_employer boolean
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT
    p.id,
    p.first_name,
    p.last_name,
    p.graduation_year,
    p.degree_program,
    NULL::text AS department,
    p.current_job_title,
    p.company_name,
    p.location,
    p.avatar_url,
    (p.role::text = 'employer') AS is_employer
  FROM public.profiles p
  WHERE p.id = p_id
    AND COALESCE(p.is_deleted, false) = false
    AND COALESCE(p.show_in_directory, true) = true
    AND p.approval_status = 'approved'
    AND p.is_active = true;
$$;

REVOKE ALL ON FUNCTION public.get_directory_profile(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profile(uuid) TO authenticated;

-- ============================================================================
-- 8. get_directory_profiles_secure (drop mis-shaped local versions, recreate)
-- ============================================================================
DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer, text, text);
DROP FUNCTION IF EXISTS public.get_directory_profiles_secure(text, integer, integer);

CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
    p_search text,
    p_limit integer,
    p_offset integer,
    p_sort_field text,
    p_sort_dir text
)
RETURNS TABLE (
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
    role text,
    approval_status text,
    is_active boolean,
    is_deleted boolean,
    show_in_directory boolean,
    total_count bigint
)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_role       text := public.get_user_role();
  v_is_admin   boolean := public.app_is_admin();
  v_sort_field text := lower(coalesce(nullif(p_sort_field, ''), 'name'));
  v_sort_dir   text := case when lower(p_sort_dir) in ('asc', 'desc') then lower(p_sort_dir) else 'asc' end;
  v_search     text := nullif(trim(coalesce(p_search, '')), '');
BEGIN
  PERFORM public.require_feature_flag('directory_enabled');

  IF v_role = 'employer' THEN
    RETURN;
  END IF;

  IF v_is_admin THEN
    RETURN QUERY
    SELECT
      p.id,
      p.first_name,
      p.last_name,
      p.full_name,
      p.graduation_year,
      p.degree_program,
      NULL::text AS department,
      p.current_job_title,
      p.company_name,
      p.location,
      p.location AS location_city,
      NULL::text AS location_country,
      p.avatar_url,
      p.role::text,
      p.approval_status::text,
      p.is_active,
      p.is_deleted,
      p.show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.profiles p
    WHERE
      COALESCE(p.is_deleted, false) = false
      AND COALESCE(p.is_active, true) = true
      AND (
        v_search IS NULL
        OR p.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(p.first_name, '') || ' ' || COALESCE(p.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(p.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(p.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(p.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(p.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(p.location, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN p.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN p.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(p.first_name), ''), NULLIF(trim(p.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(p.first_name), ''), NULLIF(trim(p.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(p.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  ELSE
    RETURN QUERY
    SELECT
      d.id,
      d.first_name,
      d.last_name,
      d.full_name,
      d.graduation_year,
      d.degree_program,
      d.department,
      d.current_job_title,
      d.company_name,
      d.location,
      d.location_city,
      d.location_country,
      d.avatar_url,
      d.role::text,
      NULL::text AS approval_status,
      NULL::boolean AS is_active,
      NULL::boolean AS is_deleted,
      NULL::boolean AS show_in_directory,
      COUNT(*) OVER () AS total_count
    FROM public.directory_profiles_public d
    WHERE
      (
        v_search IS NULL
        OR d.full_name ILIKE '%' || v_search || '%'
        OR (COALESCE(d.first_name, '') || ' ' || COALESCE(d.last_name, '')) ILIKE '%' || v_search || '%'
        OR COALESCE(d.role::text, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.degree_program, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.department, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.current_job_title, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.company_name, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_city, '') ILIKE '%' || v_search || '%'
        OR COALESCE(d.location_country, '') ILIKE '%' || v_search || '%'
      )
    ORDER BY
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'asc' THEN d.graduation_year ELSE NULL END ASC,
      CASE WHEN v_sort_field = 'graduation_year' AND v_sort_dir = 'desc' THEN d.graduation_year ELSE NULL END DESC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'asc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END ASC,
      CASE WHEN v_sort_field <> 'graduation_year' AND v_sort_dir = 'desc' THEN COALESCE(NULLIF(trim(d.first_name), ''), NULLIF(trim(d.full_name), '')) ELSE NULL END DESC,
      COALESCE(NULLIF(trim(d.full_name), ''), '') ASC
    LIMIT COALESCE(p_limit, 50)
    OFFSET COALESCE(p_offset, 0);
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_profiles_secure(text, integer, integer, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer, text, text) TO authenticated;

-- 3-arg wrapper
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
    p_search text,
    p_limit integer,
    p_offset integer
)
RETURNS TABLE (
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
    role text,
    approval_status text,
    is_active boolean,
    is_deleted boolean,
    show_in_directory boolean,
    total_count bigint
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.require_feature_flag('directory_enabled');
  SELECT * FROM public.get_directory_profiles_secure(p_search, p_limit, p_offset, 'name', 'asc');
$$;

REVOKE ALL ON FUNCTION public.get_directory_profiles_secure(text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, integer, integer) TO authenticated;

-- ============================================================================
-- 9. Admin approval RPCs
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_count_profiles_for_approval(
    p_status text DEFAULT NULL,
    p_role text DEFAULT NULL,
    p_search text DEFAULT NULL
)
RETURNS integer
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT count(*)::integer
  FROM public.profiles p
  WHERE
    public.app_is_admin()
    AND (p_status IS NULL OR p.approval_status = p_status)
    AND (
      p_role IS NULL
      OR (p_role = 'admin' AND p.role IN ('admin', 'super_admin'))
      OR (p_role <> 'admin' AND p.role = p_role)
    )
    AND (
      p_search IS NULL
      OR p.first_name ILIKE '%' || p_search || '%'
      OR p.last_name  ILIKE '%' || p_search || '%'
      OR (p.first_name || ' ' || p.last_name) ILIKE '%' || p_search || '%'
      OR p.email      ILIKE '%' || p_search || '%'
    );
$$;

REVOKE ALL ON FUNCTION public.admin_count_profiles_for_approval(text, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_count_profiles_for_approval(text, text, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(
    p_status text DEFAULT NULL,
    p_role text DEFAULT NULL,
    p_search text DEFAULT NULL,
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0
)
RETURNS SETOF public.profiles
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT p.*
  FROM public.profiles p
  WHERE
    public.app_is_admin()
    AND (p_status IS NULL OR p.approval_status = p_status)
    AND (
      p_role IS NULL
      OR (p_role = 'admin' AND p.role IN ('admin', 'super_admin'))
      OR (p_role <> 'admin' AND p.role = p_role)
    )
    AND (
      p_search IS NULL
      OR p.first_name ILIKE '%' || p_search || '%'
      OR p.last_name  ILIKE '%' || p_search || '%'
      OR (p.first_name || ' ' || p.last_name) ILIKE '%' || p_search || '%'
      OR p.email      ILIKE '%' || p_search || '%'
    )
  ORDER BY p.created_at DESC
  LIMIT greatest(coalesce(p_limit, 50), 0)
  OFFSET greatest(coalesce(p_offset, 0), 0);
$$;

REVOKE ALL ON FUNCTION public.admin_list_profiles_for_approval(text, text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_list_profiles_for_approval(text, text, text, integer, integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_update_profile_approval(
    p_profile_id uuid,
    p_decision text,
    p_notes text DEFAULT NULL
)
RETURNS public.profiles
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid := auth.uid();
  v_old public.profiles;
  v_new public.profiles;
  v_new_approval_status text;
  v_new_alumni_status text;
BEGIN
  IF NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Only admins can update profile approval status' USING errcode = '42501';
  END IF;

  SELECT * INTO v_old FROM public.profiles WHERE id = p_profile_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile % not found', p_profile_id USING errcode = 'P0002';
  END IF;

  IF p_decision = 'approve' THEN
    v_new_approval_status := 'approved';
    v_new_alumni_status := 'approved';
  ELSIF p_decision = 'reject' THEN
    v_new_approval_status := 'rejected';
    v_new_alumni_status := 'rejected';
  ELSIF p_decision IN ('block','deactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSIF p_decision IN ('unblock','reactivate') THEN
    v_new_approval_status := v_old.approval_status;
    v_new_alumni_status := v_old.alumni_verification_status;
  ELSE
    RAISE EXCEPTION 'Invalid decision: %, expected approve/reject/block/unblock/reactivate', p_decision USING errcode = '22023';
  END IF;

  UPDATE public.profiles p SET
    approval_status = v_new_approval_status,
    is_approved = (v_new_approval_status = 'approved'),
    alumni_verification_status = COALESCE(v_new_alumni_status, p.alumni_verification_status),
    is_active = CASE
      WHEN p_decision IN ('block','deactivate') THEN false
      WHEN p_decision IN ('unblock','reactivate') THEN true
      ELSE p.is_active
    END,
    approval_reason = CASE WHEN p_decision = 'approve' THEN p_notes ELSE p.approval_reason END,
    rejection_reason = CASE WHEN p_decision = 'reject' THEN p_notes ELSE p.rejection_reason END,
    rejected_by = CASE WHEN p_decision = 'reject' THEN v_admin_id ELSE p.rejected_by END,
    rejection_date = CASE WHEN p_decision = 'reject' THEN now() ELSE p.rejection_date END,
    verification_notes = COALESCE(p_notes, p.verification_notes),
    verification_reviewed_by = v_admin_id,
    verification_reviewed_at = now()
  WHERE p.id = p_profile_id
  RETURNING * INTO v_new;

  INSERT INTO public.profile_approval_audit (
    profile_id, admin_id,
    old_approval_status, new_approval_status,
    old_is_approved, new_is_approved,
    old_alumni_verification_status, new_alumni_verification_status,
    decision, notes
  ) VALUES (
    p_profile_id, v_admin_id,
    CASE WHEN v_old.approval_status IN ('pending','approved','rejected') THEN v_old.approval_status::public.profile_approval_status ELSE NULL END,
    CASE WHEN v_new_approval_status IN ('pending','approved','rejected') THEN v_new_approval_status::public.profile_approval_status ELSE NULL END,
    v_old.is_approved,
    (v_new_approval_status = 'approved'),
    v_old.alumni_verification_status,
    v_new_alumni_status,
    p_decision, p_notes
  );

  RETURN v_new;
END;
$$;

REVOKE ALL ON FUNCTION public.admin_update_profile_approval(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_update_profile_approval(uuid, text, text) TO authenticated;

CREATE OR REPLACE FUNCTION public.admin_get_profile_approval_audit(
    p_profile_id uuid,
    p_limit integer DEFAULT 50,
    p_offset integer DEFAULT 0
)
RETURNS SETOF public.profile_approval_audit
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT *
  FROM public.profile_approval_audit a
  WHERE public.app_is_admin()
    AND a.profile_id = p_profile_id
  ORDER BY a.created_at DESC
  LIMIT p_limit
  OFFSET p_offset;
$$;

REVOKE ALL ON FUNCTION public.admin_get_profile_approval_audit(uuid, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.admin_get_profile_approval_audit(uuid, integer, integer) TO authenticated;

-- ============================================================================
-- 10. mentor_profiles / mentee_profiles compatibility views over v2_* tables
-- ============================================================================
CREATE OR REPLACE VIEW public.mentor_profiles AS
SELECT
  v.id,
  v.user_id,
  NULL::integer AS mentoring_capacity_hours,
  CASE WHEN jsonb_typeof(v.expertise) = 'array'
       THEN ARRAY(SELECT jsonb_array_elements_text(v.expertise))
       ELSE NULL::text[] END AS areas_of_expertise,
  NULL::text AS mentoring_preferences,
  NULL::text AS mentoring_experience,
  NULL::text AS mentoring_statement,
  v.max_mentees,
  v.is_active AS is_accepting_mentees,
  v.created_at,
  v.updated_at,
  NULL::text AS default_meeting_link
FROM public.v2_mentor_profiles v;

REVOKE ALL ON public.mentor_profiles FROM PUBLIC, anon;
GRANT SELECT ON public.mentor_profiles TO authenticated;

CREATE OR REPLACE VIEW public.mentee_profiles AS
SELECT
  v.id,
  v.user_id,
  COALESCE(v.goals->>'career_goals', v.bio) AS career_goals,
  CASE
    WHEN jsonb_typeof(v.goals) = 'object' AND jsonb_typeof(v.goals->'areas_seeking_mentorship') = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals->'areas_seeking_mentorship'))
    WHEN jsonb_typeof(v.goals) = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals))
    ELSE NULL::text[]
  END AS areas_seeking_mentorship,
  CASE
    WHEN jsonb_typeof(v.goals) = 'object' AND jsonb_typeof(v.goals->'specific_skills_to_develop') = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals->'specific_skills_to_develop'))
    ELSE NULL::text[]
  END AS specific_skills_to_develop,
  CASE
    WHEN jsonb_typeof(v.goals) = 'object' AND jsonb_typeof(v.goals->'preferred_mentor_characteristics') = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals->'preferred_mentor_characteristics'))
    ELSE NULL::text[]
  END AS preferred_mentor_characteristics,
  v.goals->>'time_commitment_available' AS time_commitment_available,
  CASE
    WHEN jsonb_typeof(v.goals) = 'object' AND jsonb_typeof(v.goals->'preferred_communication_method') = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals->'preferred_communication_method'))
    ELSE NULL::text[]
  END AS preferred_communication_method,
  COALESCE(v.goals->>'statement_of_expectations', v.bio) AS statement_of_expectations,
  v.created_at,
  v.updated_at,
  v.goals->>'career_direction' AS career_direction,
  CASE
    WHEN jsonb_typeof(v.goals) = 'object' AND jsonb_typeof(v.goals->'areas_to_excel_in') = 'array'
      THEN ARRAY(SELECT jsonb_array_elements_text(v.goals->'areas_to_excel_in'))
    ELSE NULL::text[]
  END AS areas_to_excel_in,
  v.goals->>'help_needed' AS help_needed,
  COALESCE((v.goals->>'mentor_visibility_consent')::boolean, false) AS mentor_visibility_consent
FROM public.v2_mentee_profiles v;

REVOKE ALL ON public.mentee_profiles FROM PUBLIC, anon;
GRANT SELECT ON public.mentee_profiles TO authenticated;

COMMIT;
