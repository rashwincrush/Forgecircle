-- ============================================================
-- Migration: Fix Eagle 8 Reverse Audit Findings
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) — Reverse Audit Fixes
-- ============================================================

-- ── P0-01: Fix recommend_jobs_for_user status filter ──
-- Bug: Function filters status='active' but all jobs have status='published'
-- Fix: Accept both 'active' and 'published' (and NULL)
CREATE OR REPLACE FUNCTION public.recommend_jobs_for_user(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_location text;
  v_skills jsonb;
  v_experience_level text;
  v_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;
  IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = v_profile_id LIMIT 1;
  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT p.department, p.industry, p.location, rp.skills,
    CASE
      WHEN p.graduation_year IS NULL THEN NULL
      WHEN p.graduation_year >= extract(year from now()) - 1 THEN 'entry'
      WHEN p.graduation_year >= extract(year from now()) - 4 THEN 'mid'
      ELSE 'senior'
    END
  INTO v_department, v_industry, v_location, v_skills, v_experience_level
  FROM public.profiles p
  LEFT JOIN public.resume_profiles rp ON rp.user_id = p.id
  WHERE p.id = v_profile_id;

  IF v_industry IS NULL OR v_location IS NULL THEN
    SELECT
      CASE WHEN v_industry IS NULL AND array_length(rp.desired_industries, 1) > 0
           THEN array_to_string(rp.desired_industries, ',') END,
      CASE WHEN v_location IS NULL AND array_length(rp.preferred_locations, 1) > 0
           THEN array_to_string(rp.preferred_locations, ',') END
    INTO v_industry, v_location
    FROM public.resume_profiles rp WHERE rp.user_id = v_profile_id LIMIT 1;
  END IF;

  WITH scored AS (
    SELECT j.id, j.title, j.company_name, j.company_id, j.location, j.job_type,
      j.experience_required AS experience_level,
      j.salary_min, j.salary_max, j.application_deadline, j.created_at,
      j.job_origin, j.placement_drive_id, j.skills AS job_skills,
      (
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (SELECT count(*) FROM (SELECT jsonb_array_elements_text(v_skills) AS user_skill INTERSECT SELECT unnest(j.skills) AS job_skill) overlap)) ELSE 0 END
        + CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN 1 ELSE 0 END
        + CASE WHEN v_experience_level IS NOT NULL AND j.experience_required IS NOT NULL AND lower(trim(j.experience_required)) = lower(trim(v_experience_level)) THEN 1 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND j.company_name IS NOT NULL AND lower(trim(j.company_name)) ILIKE '%' || lower(trim(v_industry)) || '%' THEN 1 ELSE 0 END
      ) AS match_score,
      (SELECT count(*) FROM public.profiles ap
        WHERE ap.role = 'alumni' AND ap.approval_status = 'approved'
          AND COALESCE(ap.is_deleted, false) = false
          AND j.company_name IS NOT NULL
          AND (lower(trim(ap.company_name)) = lower(trim(j.company_name)))
      ) AS alumni_colleague_count,
      (SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
        CASE WHEN v_location IS NOT NULL AND j.location IS NOT NULL AND (lower(trim(j.location)) ILIKE '%' || lower(trim(v_location)) || '%' OR lower(trim(v_location)) ILIKE '%' || lower(trim(j.location)) || '%') THEN jsonb_build_object('field', 'location', 'label', 'Location match: ' || j.location) END,
        CASE WHEN v_experience_level IS NOT NULL AND j.experience_required IS NOT NULL AND lower(trim(j.experience_required)) = lower(trim(v_experience_level)) THEN jsonb_build_object('field', 'experience', 'label', 'Experience level match') END,
        CASE WHEN v_industry IS NOT NULL AND j.company_name IS NOT NULL AND lower(trim(j.company_name)) ILIKE '%' || lower(trim(v_industry)) || '%' THEN jsonb_build_object('field', 'industry', 'label', 'Company match: ' || j.company_name) END
      )) elem WHERE elem IS NOT NULL AND elem::text <> 'null') AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true AND j.approval_status = 'approved'
      AND coalesce(lower(j.status), 'active') IN ('active', 'published', 'open')
      AND (j.application_deadline IS NULL OR j.application_deadline >= now())
      AND j.tenant_id = v_tenant_id
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s WHERE s.match_score > 0
    ORDER BY s.match_score DESC, s.created_at DESC OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', r.id, 'title', r.title, 'company_name', r.company_name, 'company_id', r.company_id,
      'location', r.location, 'job_type', r.job_type, 'experience_level', r.experience_level,
      'salary_min', r.salary_min, 'salary_max', r.salary_max,
      'application_deadline', r.application_deadline, 'created_at', r.created_at,
      'job_origin', r.job_origin, 'placement_drive_id', r.placement_drive_id,
      'match_score', r.match_score,
      'match_reasons', COALESCE(r.match_reasons, '[]'::jsonb),
      'alumni_colleague_count', r.alumni_colleague_count
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- ── P3-01: Normalize existing event_rsvps data ──
-- Convert 'registered' to 'going' to match frontend expectations
UPDATE public.event_rsvps SET attendance_status = 'going' WHERE attendance_status = 'registered';
UPDATE public.event_attendees SET status = 'going' WHERE status = 'registered';

-- ── P2-01: Fix privacy_preferences RLS to use wrapped auth.uid() ──
-- Wrap auth.uid() in subquery to avoid init plan per-row evaluation
DROP POLICY IF EXISTS "privacy_prefs_read_own" ON public.privacy_preferences;
DROP POLICY IF EXISTS "privacy_prefs_insert_own" ON public.privacy_preferences;
DROP POLICY IF EXISTS "privacy_prefs_update_own" ON public.privacy_preferences;
DROP POLICY IF EXISTS "privacy_prefs_delete_own" ON public.privacy_preferences;

CREATE POLICY "privacy_prefs_read_own"
  ON public.privacy_preferences FOR SELECT
  TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY "privacy_prefs_insert_own"
  ON public.privacy_preferences FOR INSERT
  TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY "privacy_prefs_update_own"
  ON public.privacy_preferences FOR UPDATE
  TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid))
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY "privacy_prefs_delete_own"
  ON public.privacy_preferences FOR DELETE
  TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid));

-- ── Fix: recommend_mentors_for_user match_score always 0 ──
-- Add basic matching: department + industry + expertise overlap
CREATE OR REPLACE FUNCTION public.recommend_mentors_for_user(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 10, p_offset integer DEFAULT 0)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := COALESCE(p_user_id, auth.uid());
  v_limit int := greatest(1, least(coalesce(p_limit, 10), 50));
  v_offset int := greatest(0, coalesce(p_offset, 0));
  v_department text;
  v_industry text;
  v_career_interests text[];
  v_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;
  IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id, department, industry, career_interests
  INTO v_tenant_id, v_department, v_industry, v_career_interests
  FROM public.profiles WHERE id = v_user_id;
  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  WITH scored AS (
    SELECT mp.user_id, p.full_name, p.avatar_url, p.company_name, p.current_job_title,
      p.industry AS mentor_industry, p.department AS mentor_department,
      mp.expertise, mp.rating, mp.total_sessions, mp.max_mentees, mp.bio,
      (
        CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL AND lower(trim(p.department)) = lower(trim(v_department)) THEN 3 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL AND lower(trim(p.industry)) = lower(trim(v_industry)) THEN 2 ELSE 0 END
        + CASE WHEN v_career_interests IS NOT NULL AND array_length(v_career_interests, 1) > 0 AND mp.expertise IS NOT NULL AND jsonb_typeof(mp.expertise) = 'array'
               THEN least(2, (SELECT count(*) FROM (SELECT unnest(v_career_interests) AS ci INTERSECT SELECT jsonb_array_elements_text(mp.expertise) AS ei) overlap)) ELSE 0 END
        + 1  -- Base score so all available mentors show up
      ) AS match_score,
      (SELECT count(*) FROM public.mentorship_requests mr WHERE mr.mentor_id = mp.user_id AND mr.status = 'active') AS active_mentees
    FROM public.mentor_profiles mp
    JOIN public.profiles p ON p.id = mp.user_id
    WHERE mp.is_active = true AND p.is_available_for_mentorship = true
      AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = v_tenant_id
  ),
  ranked AS (
    SELECT s.*, count(*) OVER () AS total_count FROM scored s
    ORDER BY s.match_score DESC, s.rating DESC NULLS LAST, s.total_sessions DESC NULLS LAST
    OFFSET v_offset LIMIT v_limit
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'user_id', r.user_id, 'full_name', r.full_name, 'avatar_url', r.avatar_url,
      'company_name', r.company_name, 'current_job_title', r.current_job_title,
      'industry', r.mentor_industry, 'department', r.mentor_department,
      'expertise', r.expertise, 'rating', r.rating, 'total_sessions', r.total_sessions,
      'max_mentees', r.max_mentees, 'bio', r.bio, 'match_score', r.match_score,
      'active_mentees', r.active_mentees
    )), '[]'::jsonb),
    'total_count', COALESCE(max(r.total_count), 0)
  ) INTO v_result FROM ranked r;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$function$;

-- ── Fix: my_pending_applications status mismatch ──
-- The dashboard function uses 'submitted','under_review' but actual data has 'new'
-- Update get_dashboard_summary_for_user to include 'new' status
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_target IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;
  IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = v_target LIMIT 1;
  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT jsonb_build_object(
    'total_alumni', (SELECT count(*) FROM public.profiles WHERE role = 'alumni' AND approval_status = 'approved' AND COALESCE(is_deleted, false) = false AND tenant_id = v_tenant_id),
    'active_mentors', (SELECT count(*) FROM public.mentor_profiles mp JOIN public.profiles p ON p.id = mp.user_id WHERE mp.is_active = true AND p.is_available_for_mentorship = true AND p.tenant_id = v_tenant_id),
    'active_jobs', (SELECT count(*) FROM public.jobs WHERE is_active = true AND approval_status = 'approved' AND tenant_id = v_tenant_id),
    'upcoming_events', (SELECT count(*) FROM public.events WHERE is_published = true AND start_date >= now() AND tenant_id = v_tenant_id),
    'my_connections', (SELECT count(*) FROM public.connections WHERE (requester_id = v_target OR recipient_id = v_target OR addressee_id = v_target) AND status = 'accepted' AND tenant_id = v_tenant_id),
    'unread_messages', (SELECT count(*) FROM public.messages m JOIN conversation_participants cp ON cp.conversation_id = m.conversation_id WHERE cp.user_id = v_target AND (cp.last_read_at IS NULL OR m.sent_at > cp.last_read_at)),
    'my_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target),
    'my_pending_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target AND status IN ('submitted', 'under_review', 'new', 'pending')),
    'my_bookmarks', (SELECT count(*) FROM public.job_bookmarks WHERE user_id = v_target),
    'my_rsvps', (SELECT count(*) FROM public.event_rsvps WHERE user_id = v_target),
    'my_groups', (SELECT count(*) FROM public.group_members WHERE user_id = v_target AND status = 'active'),
    'my_mentorship_requests', (SELECT count(*) FROM public.mentorship_requests WHERE mentee_id = v_target),
    'profile_completeness', COALESCE((SELECT (public.calculate_profile_completeness_score(v_target)->>'score')::integer), 0),
    'placement_prediction', COALESCE((SELECT (public.predict_placement_outcome(v_target)->>'prediction_score')::numeric), 0),
    'role_data', jsonb_build_object(
      'my_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target),
      'my_pending_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target AND status IN ('submitted', 'under_review', 'new', 'pending'))
    )
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

NOTIFY pgrst, 'reload schema';
