-- ============================================================
-- Migration: Fix P0/P1 Security Issues from Eagle 9 Audit
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) — Security Hardening
-- ============================================================

-- ── P0 S1: Add auth check to get_user_conversations_v2 ──
CREATE OR REPLACE FUNCTION public.get_user_conversations_v2(p_user_id uuid)
 RETURNS TABLE(conversation_id uuid, last_message_at timestamp with time zone, created_at timestamp with time zone, participant_id uuid, participant_name text, participant_avatar text, is_online boolean, unread_count bigint)
 LANGUAGE plpgsql
 SECURITY DEFINER
 STABLE
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  -- P0 fix: verify caller identity
  IF p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH user_conversations AS (
    SELECT cp.conversation_id, cp.last_read_at
    FROM conversation_participants cp
    WHERE cp.user_id = p_user_id
  ),
  conversation_last_messages AS (
    SELECT conversation_id, max(sent_at) AS last_msg_at
    FROM public.messages
    GROUP BY conversation_id
  )
  SELECT
    c.id,
    clm.last_msg_at AS last_message_at,
    c.created_at,
    other_participant.user_id,
    p.full_name,
    p.avatar_url,
    FALSE AS is_online,
    (
      SELECT COUNT(*)
      FROM public.messages m
      WHERE m.conversation_id = c.id
        AND m.sender_id != p_user_id
        AND (uc.last_read_at IS NULL OR m.sent_at > uc.last_read_at)
    ) AS unread_count
  FROM conversations c
  JOIN user_conversations uc ON c.id = uc.conversation_id
  JOIN conversation_last_messages clm ON c.id = clm.conversation_id
  JOIN conversation_participants other_participant ON c.id = other_participant.conversation_id AND other_participant.user_id != p_user_id
  JOIN profiles p ON other_participant.user_id = p.id
  ORDER BY clm.last_msg_at DESC NULLS LAST;
END;
$function$;

-- ── P1 S2: Add auth check to get_dashboard_summary_for_user ──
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
  -- P1 fix: verify caller identity
  IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
  END IF;

  -- Get tenant_id for filtering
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
    'my_pending_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target AND status IN ('submitted', 'under_review')),
    'my_bookmarks', (SELECT count(*) FROM public.job_bookmarks WHERE user_id = v_target),
    'my_rsvps', (SELECT count(*) FROM public.event_rsvps WHERE user_id = v_target),
    'my_groups', (SELECT count(*) FROM public.group_members WHERE user_id = v_target AND status = 'active'),
    'my_mentorship_requests', (SELECT count(*) FROM public.mentorship_requests WHERE mentee_id = v_target),
    'profile_completeness', COALESCE((SELECT (public.calculate_profile_completeness_score(v_target)->>'score')::integer), 0),
    'placement_prediction', COALESCE((SELECT (public.predict_placement_outcome(v_target)->>'prediction_score')::numeric), 0),
    'role_data', jsonb_build_object(
      'my_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target),
      'my_pending_applications', (SELECT count(*) FROM public.job_applications WHERE applicant_id = v_target AND status IN ('submitted', 'under_review'))
    )
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

-- ── P1 S3: Add auth check to recommend_jobs_for_user ──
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
    WHERE j.is_active = true AND j.approval_status = 'approved' AND coalesce(lower(j.status), 'active') = 'active'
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

-- ── P1 S5: Add auth check to calculate_profile_completeness_score ──
CREATE OR REPLACE FUNCTION public.calculate_profile_completeness_score(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_profile record;
    v_score integer := 0;
    v_filled text[] := ARRAY[]::text[];
    v_missing text[] := ARRAY[]::text[];
    v_suggestions jsonb := '[]'::jsonb;
    v_skills_count integer := 0;
    v_skills jsonb;
    v_profile_id uuid := COALESCE(p_user_id, auth.uid());
    v_first_name text; v_last_name text; v_avatar_url text; v_graduation_year integer;
    v_department text; v_degree_program text; v_headline text; v_bio text;
    v_current_job_title text; v_company_name text; v_industry text; v_location text;
    v_phone text; v_linkedin_url text;
BEGIN
    IF v_profile_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
    END IF;
    IF p_user_id IS NOT NULL AND p_user_id IS DISTINCT FROM auth.uid() AND NOT public.is_admin_like(auth.uid()) THEN
        RAISE EXCEPTION 'Access denied' USING ERRCODE = '42501';
    END IF;

    -- Use named columns (not SELECT *) to avoid schema drift
    SELECT p.first_name, p.last_name, p.avatar_url, p.graduation_year,
           p.department, p.degree_program, p.headline, p.bio,
           p.current_job_title, p.company_name, p.industry, p.location,
           p.phone, p.linkedin_url
    INTO v_first_name, v_last_name, v_avatar_url, v_graduation_year,
         v_department, v_degree_program, v_headline, v_bio,
         v_current_job_title, v_company_name, v_industry, v_location,
         v_phone, v_linkedin_url
    FROM public.profiles p
    WHERE p.id = v_profile_id;

    IF NOT FOUND THEN
        RAISE EXCEPTION 'Profile not found' USING ERRCODE = 'P0001';
    END IF;

    SELECT rp.skills INTO v_skills
    FROM public.resume_profiles rp
    WHERE rp.user_id = v_profile_id
    LIMIT 1;

    -- Name (10 points)
    IF v_first_name IS NOT NULL AND v_first_name != '' AND v_last_name IS NOT NULL AND v_last_name != '' THEN
        v_score := v_score + 10; v_filled := array_append(v_filled, 'name');
    ELSE
        v_missing := array_append(v_missing, 'name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'name', 'label', 'Add your first and last name', 'points', 10, 'action', 'profile');
    END IF;

    -- Avatar (5 points)
    IF v_avatar_url IS NOT NULL AND v_avatar_url != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'avatar');
    ELSE
        v_missing := array_append(v_missing, 'avatar');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'avatar', 'label', 'Upload a profile photo', 'points', 5, 'action', 'profile');
    END IF;

    -- Graduation year (5 points)
    IF v_graduation_year IS NOT NULL THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'graduation_year');
    ELSE
        v_missing := array_append(v_missing, 'graduation_year');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'graduation_year', 'label', 'Add your graduation year', 'points', 5, 'action', 'profile');
    END IF;

    -- Department (5 points)
    IF v_department IS NOT NULL AND v_department != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'department');
    ELSE
        v_missing := array_append(v_missing, 'department');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'department', 'label', 'Add your department', 'points', 5, 'action', 'profile');
    END IF;

    -- Degree program (5 points)
    IF v_degree_program IS NOT NULL AND v_degree_program != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'degree_program');
    ELSE
        v_missing := array_append(v_missing, 'degree_program');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'degree_program', 'label', 'Add your degree program', 'points', 5, 'action', 'profile');
    END IF;

    -- Headline (10 points)
    IF v_headline IS NOT NULL AND v_headline != '' THEN
        v_score := v_score + 10; v_filled := array_append(v_filled, 'headline');
    ELSE
        v_missing := array_append(v_missing, 'headline');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'headline', 'label', 'Add a professional headline', 'points', 10, 'action', 'profile');
    END IF;

    -- Bio (10 points)
    IF v_bio IS NOT NULL AND v_bio != '' THEN
        v_score := v_score + 10; v_filled := array_append(v_filled, 'bio');
    ELSE
        v_missing := array_append(v_missing, 'bio');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'bio', 'label', 'Write a short bio', 'points', 10, 'action', 'profile');
    END IF;

    -- Current job title (5 points)
    IF v_current_job_title IS NOT NULL AND v_current_job_title != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'current_job_title');
    ELSE
        v_missing := array_append(v_missing, 'current_job_title');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'current_job_title', 'label', 'Add your current job title', 'points', 5, 'action', 'profile');
    END IF;

    -- Company name (5 points)
    IF v_company_name IS NOT NULL AND v_company_name != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'company_name');
    ELSE
        v_missing := array_append(v_missing, 'company_name');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'company_name', 'label', 'Add your company name', 'points', 5, 'action', 'profile');
    END IF;

    -- Industry (5 points)
    IF v_industry IS NOT NULL AND v_industry != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'industry');
    ELSE
        v_missing := array_append(v_missing, 'industry');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'industry', 'label', 'Add your industry', 'points', 5, 'action', 'profile');
    END IF;

    -- Location (5 points)
    IF v_location IS NOT NULL AND v_location != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'location');
    ELSE
        v_missing := array_append(v_missing, 'location');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'location', 'label', 'Add your location', 'points', 5, 'action', 'profile');
    END IF;

    -- Skills (15 points) — from resume_profiles
    v_skills_count := COALESCE(
        CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array' THEN jsonb_array_length(v_skills) ELSE 0 END, 0);

    IF v_skills_count >= 3 THEN
        v_score := v_score + 15; v_filled := array_append(v_filled, 'skills');
    ELSIF v_skills_count >= 1 THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'skills_partial');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add ' || (3 - v_skills_count) || ' more skills to reach 15 points', 'points', 10, 'action', 'skills');
    ELSE
        v_missing := array_append(v_missing, 'skills');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'skills', 'label', 'Add at least 3 skills', 'points', 15, 'action', 'skills');
    END IF;

    -- Phone (5 points)
    IF v_phone IS NOT NULL AND v_phone != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'phone');
    ELSE
        v_missing := array_append(v_missing, 'phone');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'phone', 'label', 'Add your phone number', 'points', 5, 'action', 'profile');
    END IF;

    -- LinkedIn (5 points)
    IF v_linkedin_url IS NOT NULL AND v_linkedin_url != '' THEN
        v_score := v_score + 5; v_filled := array_append(v_filled, 'linkedin');
    ELSE
        v_missing := array_append(v_missing, 'linkedin');
        v_suggestions := v_suggestions || jsonb_build_object('field', 'linkedin', 'label', 'Connect your LinkedIn profile', 'points', 5, 'action', 'profile');
    END IF;

    v_score := least(100, v_score);

    RETURN jsonb_build_object(
        'score', v_score,
        'filled', to_jsonb(v_filled),
        'missing', to_jsonb(v_missing),
        'suggestions', v_suggestions
    );
END;
$function$;

-- ── P1 S4: Add auth check to recommend_mentors_for_user ──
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

  SELECT tenant_id INTO v_tenant_id FROM public.profiles WHERE id = v_user_id LIMIT 1;
  v_tenant_id := COALESCE(v_tenant_id, '00000000-0000-0000-0000-000000000001');

  SELECT p.department, p.industry, p.career_interests
  INTO v_department, v_industry, v_career_interests
  FROM public.profiles p
  WHERE p.id = v_user_id;

  WITH scored AS (
    SELECT mp.user_id, p.full_name, p.avatar_url, p.company_name, p.current_job_title,
      p.industry AS mentor_industry, p.department AS mentor_department,
      mp.expertise, mp.rating, mp.total_sessions, mp.max_mentees, mp.bio,
      (
        CASE WHEN v_department IS NOT NULL AND p.department IS NOT NULL AND lower(trim(p.department)) = lower(trim(v_department)) THEN 3 ELSE 0 END
        + CASE WHEN v_industry IS NOT NULL AND p.industry IS NOT NULL AND lower(trim(p.industry)) = lower(trim(v_industry)) THEN 2 ELSE 0 END
        + CASE WHEN v_career_interests IS NOT NULL AND array_length(v_career_interests, 1) > 0 AND mp.expertise IS NOT NULL
               THEN (SELECT count(*) FROM (SELECT unnest(v_career_interests) AS ci INTERSECT SELECT jsonb_array_elements_text(mp.expertise)) overlap) ELSE 0 END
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

-- ── P2: Add missing indexes for performance ──
CREATE INDEX IF NOT EXISTS idx_group_rate_limits_user_action ON public.group_rate_limits(user_id, action_type, window_start DESC);
CREATE INDEX IF NOT EXISTS idx_jobs_active_approved ON public.jobs(is_active, approval_status) WHERE is_active = true;

-- ── P2 B3: Add updated_at trigger for privacy_preferences ──
CREATE OR REPLACE FUNCTION public.trg_privacy_preferences_set_updated_at()
 RETURNS trigger
 LANGUAGE plpgsql
AS $function$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$function$;

DROP TRIGGER IF EXISTS trg_privacy_preferences_updated_at ON public.privacy_preferences;
CREATE TRIGGER trg_privacy_preferences_updated_at
  BEFORE UPDATE ON public.privacy_preferences
  FOR EACH ROW EXECUTE FUNCTION public.trg_privacy_preferences_set_updated_at();

-- ── P2 S10: Add WITH CHECK to resumes_update_own policy ──
DROP POLICY IF EXISTS resumes_update_own ON storage.objects;
CREATE POLICY resumes_update_own ON storage.objects
  FOR UPDATE TO authenticated
  USING (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid())
    AND (storage.foldername(name))[2] = auth.uid()::text
  )
  WITH CHECK (
    bucket_id = 'resumes'
    AND (storage.foldername(name))[1] = (SELECT tenant_id::text FROM public.profiles WHERE id = auth.uid())
    AND (storage.foldername(name))[2] = auth.uid()::text
  );

NOTIFY pgrst, 'reload schema';
