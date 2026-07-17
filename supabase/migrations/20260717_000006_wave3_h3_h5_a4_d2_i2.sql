-- ============================================================
-- Wave 3 SQL Migrations: H3, H5, A4, D2, I2
-- Features 12-16 of the SQL Features Playbook
-- ============================================================

-- ============================================================
-- H3: Alumni Engagement Score
-- Returns engagement metrics for alumni (admin analytics)
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_alumni_engagement_scores(
  p_academic_year text DEFAULT NULL,
  p_limit         integer DEFAULT 50
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH engagement AS (
    SELECT
      p.id, p.full_name, p.graduation_year, p.department,
      p.current_company, p.location, p.avatar_url, p.headline,
      -- Engagement signals (last 90 days)
      (SELECT count(*) FROM public.connections c
        WHERE (c.requester_id = p.id OR c.addressee_id = p.id)
          AND c.status = 'accepted'
          AND c.created_at > now() - interval '90 days') AS new_connections_90d,
      (SELECT count(*) FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active') AS active_mentees,
      (SELECT count(*) FROM public.jobs j
        WHERE j.shared_by_profile_id = p.id
          AND j.created_at > now() - interval '90 days') AS jobs_shared_90d,
      (SELECT count(*) FROM public.event_registrations er
        WHERE er.user_id = p.id
          AND er.registered_at > now() - interval '90 days') AS events_attended_90d,
      (SELECT count(*) FROM public.job_applications ja
        WHERE ja.applicant_id = p.id
          AND ja.created_at > now() - interval '90 days') AS applications_90d,
      -- Profile completeness (reuse the score function)
      public.calculate_profile_completeness_score(p.id)->>'score' AS profile_score,
      -- Last active
      (SELECT max(n.created_at) FROM public.notifications n
        WHERE n.user_id = p.id) AS last_notification_at
    FROM public.profiles p
    WHERE p.role = 'alumni'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND (p_academic_year IS NULL OR p.graduation_year::text = p_academic_year)
  ),
  scored AS (
    SELECT e.*,
      (
        COALESCE(e.new_connections_90d, 0) * 5 +
        COALESCE(e.active_mentees, 0) * 10 +
        COALESCE(e.jobs_shared_90d, 0) * 15 +
        COALESCE(e.events_attended_90d, 0) * 5 +
        COALESCE(e.applications_90d, 0) * 3 +
        COALESCE((e.profile_score)::integer, 0) / 5
      ) AS engagement_score
    FROM engagement e
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', s.id, 'full_name', s.full_name, 'graduation_year', s.graduation_year,
      'department', s.department, 'current_company', s.current_company,
      'location', s.location, 'avatar_url', s.avatar_url, 'headline', s.headline,
      'engagement_score', s.engagement_score,
      'new_connections_90d', s.new_connections_90d,
      'active_mentees', s.active_mentees,
      'jobs_shared_90d', s.jobs_shared_90d,
      'events_attended_90d', s.events_attended_90d,
      'applications_90d', s.applications_90d,
      'profile_score', s.profile_score,
      'last_active', s.last_notification_at
    ) ORDER BY s.engagement_score DESC NULLS LAST
    LIMIT greatest(1, least(p_limit, 200)), '[]'::jsonb),
    'summary', jsonb_build_object(
      'total_alumni', count(*),
      'avg_engagement', round(avg(s.engagement_score), 1),
      'highly_engaged', count(*) FILTER (WHERE s.engagement_score >= 50),
      'moderately_engaged', count(*) FILTER (WHERE s.engagement_score >= 20 AND s.engagement_score < 50),
      'low_engagement', count(*) FILTER (WHERE s.engagement_score < 20)
    )
  ) INTO v_result FROM scored s;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'summary', jsonb_build_object()));
END;
$$;

REVOKE ALL ON FUNCTION public.get_alumni_engagement_scores(text, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_alumni_engagement_scores(text, integer) TO authenticated, service_role;

-- ============================================================
-- H5: Cohort Tracking Dashboard
-- Returns cohort tracking data by graduation year
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_cohort_tracking(
  p_graduation_year integer DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  WITH cohorts AS (
    SELECT
      p.graduation_year,
      p.department,
      count(*) AS total_students,
      count(*) FILTER (WHERE p.role = 'alumni') AS alumni_count,
      count(*) FILTER (WHERE p.current_company IS NOT NULL AND p.current_company != '') AS employed_count,
      count(*) FILTER (WHERE p.linkedin_url IS NOT NULL AND p.linkedin_url != '') AS linkedin_connected,
      count(*) FILTER (WHERE p.avatar_url IS NOT NULL AND p.avatar_url != '') AS has_avatar,
      count(*) FILTER (WHERE p.headline IS NOT NULL AND p.headline != '') AS has_headline,
      -- Mentorship
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentor_id = p.id AND mr.status = 'active'
      )) AS active_mentors,
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.mentorship_relationships mr
        WHERE mr.mentee_id = p.id AND mr.status = 'active'
      )) AS active_mentees,
      -- Placement
      count(*) FILTER (EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.applicant_id = p.id AND ja.placement_stage = 'hired'
      )) AS placed_count
    FROM public.profiles p
    WHERE p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND p.graduation_year IS NOT NULL
      AND (p_graduation_year IS NULL OR p.graduation_year = p_graduation_year)
    GROUP BY p.graduation_year, p.department
  )
  SELECT jsonb_build_object(
    'cohorts', COALESCE(jsonb_agg(jsonb_build_object(
      'graduation_year', c.graduation_year,
      'department', c.department,
      'total_students', c.total_students,
      'alumni_count', c.alumni_count,
      'employed_count', c.employed_count,
      'employment_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.employed_count::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'linkedin_connected', c.linkedin_connected,
      'linkedin_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.linkedin_connected::numeric / c.total_students) * 100, 1) ELSE 0 END,
      'has_avatar', c.has_avatar,
      'has_headline', c.has_headline,
      'active_mentors', c.active_mentors,
      'active_mentees', c.active_mentees,
      'placed_count', c.placed_count,
      'placement_rate_pct', CASE WHEN c.total_students > 0
        THEN round((c.placed_count::numeric / c.total_students) * 100, 1) ELSE 0 END
    ) ORDER BY c.graduation_year DESC, c.total_students DESC), '[]'::jsonb)
  ) INTO v_result FROM cohorts c;

  RETURN COALESCE(v_result, jsonb_build_object('cohorts', '[]'::jsonb));
END;
$$;

REVOKE ALL ON FUNCTION public.get_cohort_tracking(integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_cohort_tracking(integer) TO authenticated, service_role;

-- ============================================================
-- A4: Career Trajectory Jobs
-- Returns jobs that represent the next step in an alumni career path
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_career_trajectory_jobs(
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
  v_current_title text;
  v_current_company text;
  v_industry text;
  v_years_experience integer;
  v_department text;
  v_skills jsonb;
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT p.current_job_title, p.current_company, p.industry, p.years_experience,
         p.department, p.skills
  INTO v_current_title, v_current_company, v_industry, v_years_experience,
       v_department, v_skills
  FROM public.profiles p WHERE p.id = v_profile_id;

  -- Determine target experience level (next step up)
  -- If current is entry/mid, target mid/senior
  -- Score jobs that are senior to current role

  WITH trajectory AS (
    SELECT j.id, j.title, j.company_name, j.location, j.experience_level,
      j.salary_min, j.salary_max, j.industry, j.department, j.skills AS job_skills,
      j.application_deadline, j.created_at,
      (
        -- Industry match: 3 pts
        CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL
             AND lower(trim(j.industry)) = lower(trim(v_industry)) THEN 3 ELSE 0 END
        -- Department match: 2 pts
        + CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL
             AND lower(trim(j.department)) = lower(trim(v_department)) THEN 2 ELSE 0 END
        -- Skills overlap: 2 pts
        + CASE WHEN v_skills IS NOT NULL AND jsonb_typeof(v_skills) = 'array'
                    AND j.skills IS NOT NULL AND array_length(j.skills, 1) > 0
               THEN least(2, (
                 SELECT count(*) FROM (
                   SELECT jsonb_array_elements_text(v_skills) AS user_skill
                   INTERSECT
                   SELECT unnest(j.skills) AS job_skill
                 ) overlap
               )) ELSE 0 END
        -- Experience level progression: 3 pts for next level up
        + CASE
            WHEN v_years_experience IS NULL THEN 0
            WHEN v_years_experience < 3 AND j.experience_level IN ('mid', 'senior') THEN 3
            WHEN v_years_experience >= 3 AND v_years_experience < 7 AND j.experience_level = 'senior' THEN 3
            WHEN v_years_experience >= 7 AND j.experience_level = 'senior' THEN 1
            ELSE 0
          END
      ) AS trajectory_score,
      (
        SELECT jsonb_agg(elem) FROM jsonb_array_elements(jsonb_build_array(
          CASE WHEN v_industry IS NOT NULL AND j.industry IS NOT NULL
               AND lower(trim(j.industry)) = lower(trim(v_industry))
               THEN jsonb_build_object('field', 'industry', 'label', 'Same industry') END,
          CASE WHEN v_department IS NOT NULL AND j.department IS NOT NULL
               AND lower(trim(j.department)) = lower(trim(v_department))
               THEN jsonb_build_object('field', 'department', 'label', 'Your department') END,
          CASE WHEN v_years_experience IS NOT NULL AND v_years_experience < 3
               AND j.experience_level IN ('mid', 'senior')
               THEN jsonb_build_object('field', 'level', 'label', 'Step up from entry-level') END,
          CASE WHEN v_years_experience IS NOT NULL AND v_years_experience >= 3 AND v_years_experience < 7
               AND j.experience_level = 'senior'
               THEN jsonb_build_object('field', 'level', 'label', 'Senior-level progression') END
        )) elem WHERE elem IS NOT NULL AND elem::text <> 'null'
      ) AS match_reasons
    FROM public.jobs j
    WHERE j.is_active = true
      AND j.approval_status = 'approved'
      AND coalesce(lower(j.status), 'active') = 'active'
      AND (j.application_deadline IS NULL OR j.application_deadline >= now())
      -- Exclude current company
      AND (v_current_company IS NULL OR
           lower(trim(COALESCE(j.company_name, ''))) != lower(trim(v_current_company)))
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', t.id, 'title', t.title, 'company_name', t.company_name,
      'location', t.location, 'experience_level', t.experience_level,
      'salary_min', t.salary_min, 'salary_max', t.salary_max,
      'industry', t.industry, 'department', t.department,
      'application_deadline', t.application_deadline,
      'trajectory_score', t.trajectory_score,
      'match_reasons', COALESCE(t.match_reasons, '[]'::jsonb)
    ) ORDER BY t.trajectory_score DESC, t.created_at DESC
    LIMIT greatest(1, least(p_limit, 20))), '[]'::jsonb),
    'total_count', count(*) FILTER (WHERE t.trajectory_score > 0)
  ) INTO v_result FROM trajectory t;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.get_career_trajectory_jobs(uuid, integer) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_career_trajectory_jobs(uuid, integer) TO authenticated, service_role;

-- ============================================================
-- D2: Batch Chapter Auto-Suggest
-- Trigger that auto-suggests batch chapter membership based on
-- graduation year when a profile is created/updated
-- ============================================================
CREATE OR REPLACE FUNCTION public.auto_suggest_batch_chapter()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_chapter_id uuid;
  v_chapter_name text;
BEGIN
  -- Only process alumni with graduation year
  IF NEW.role != 'alumni' OR NEW.graduation_year IS NULL THEN
    RETURN NEW;
  END IF;

  -- Check if a batch chapter exists for this graduation year
  -- Batch chapters are stored in a generic groups/chapters table
  -- If no chapter exists, create a suggestion notification for admin
  
  -- Try to find existing chapter for this batch
  SELECT id, name INTO v_chapter_id, v_chapter_name
  FROM public.groups
  WHERE group_type = 'batch_chapter'
    AND metadata->>'graduation_year' = NEW.graduation_year::text
    AND COALESCE(is_deleted, false) = false
  LIMIT 1;

  IF v_chapter_id IS NOT NULL THEN
    -- Chapter exists, check if member
    IF NOT EXISTS (
      SELECT 1 FROM public.group_members
      WHERE group_id = v_chapter_id AND user_id = NEW.id
    ) THEN
      -- Auto-add to chapter
      INSERT INTO public.group_members (group_id, user_id, role, joined_at)
      VALUES (v_chapter_id, NEW.id, 'member', now())
      ON CONFLICT DO NOTHING;
      
      -- Notify the user
      INSERT INTO public.notifications (user_id, type, title, body, metadata, created_at)
      VALUES (
        NEW.id,
        'batch_chapter_auto_add',
        'Added to ' || v_chapter_name,
        'You have been automatically added to your batch chapter based on your graduation year.',
        jsonb_build_object('chapter_id', v_chapter_id, 'chapter_name', v_chapter_name),
        now()
      )
      ON CONFLICT DO NOTHING;
    END IF;
  ELSE
    -- No chapter exists, notify admins to create one
    INSERT INTO public.notifications (user_id, type, title, body, metadata, created_at)
    SELECT
      a.id,
      'batch_chapter_suggestion',
      'Create batch chapter for ' || NEW.graduation_year,
      'A new alumni (' || COALESCE(NEW.full_name, 'Unknown') || ') from batch ' || NEW.graduation_year || ' has joined. Consider creating a batch chapter.',
      jsonb_build_object('graduation_year', NEW.graduation_year, 'alumni_id', NEW.id, 'alumni_name', NEW.full_name),
      now()
    FROM public.profiles a
    WHERE a.role IN ('admin', 'placement_officer')
      AND a.approval_status = 'approved'
      AND COALESCE(a.is_deleted, false) = false
    ON CONFLICT DO NOTHING;
  END IF;

  RETURN NEW;
END;
$$;

-- Drop existing trigger if any
DROP TRIGGER IF EXISTS trigger_auto_suggest_batch_chapter ON public.profiles;

-- Create trigger
CREATE TRIGGER trigger_auto_suggest_batch_chapter
  AFTER INSERT OR UPDATE OF graduation_year, role
  ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.auto_suggest_batch_chapter();

-- ============================================================
-- I2: Reunion Reminder
-- pg_cron job that checks for upcoming reunions and notifies
-- ============================================================
CREATE OR REPLACE FUNCTION public.check_reunion_reminders()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_alert_count integer := 0;
BEGIN
  -- Find events tagged as 'reunion' happening within 30 days
  -- and notify alumni from that batch
  INSERT INTO public.notifications (user_id, type, title, body, metadata, created_at)
  SELECT
    p.id AS user_id,
    'reunion_reminder' AS type,
    'Reunion coming up: ' || e.title AS title,
    'Your batch reunion "' || e.title || '" is happening on ' ||
    to_char(e.start_date, 'DD Mon YYYY') || '. Don''t miss it!' AS body,
    jsonb_build_object(
      'event_id', e.id,
      'event_title', e.title,
      'start_date', e.start_date,
      'days_until', EXTRACT(DAYS FROM (e.start_date - now()))
    ) AS metadata,
    now()
  FROM public.events e
  CROSS JOIN public.profiles p
  WHERE e.start_date > now()
    AND e.start_date <= now() + interval '30 days'
    AND (e.tags @> ARRAY['reunion'] OR e.title ILIKE '%reunion%')
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false
    -- Match batch if event metadata has graduation_year
    AND (
      (e.metadata->>'graduation_year') IS NULL OR
      p.graduation_year::text = (e.metadata->>'graduation_year')
    )
    -- Don't duplicate notifications (30-day window)
    AND NOT EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.user_id = p.id
        AND n.type = 'reunion_reminder'
        AND (n.metadata->>'event_id') = e.id::text
        AND n.created_at > now() - interval '30 days'
    );

  GET DIAGNOSTICS v_alert_count = ROW_COUNT;

  -- Log
  INSERT INTO public.activity_events (event_type, event_data, created_at)
  VALUES (
    'reunion_reminder_check',
    jsonb_build_object('alerts_created', v_alert_count, 'checked_at', now()),
    now()
  )
  ON CONFLICT DO NOTHING;
END;
$$;

REVOKE ALL ON FUNCTION public.check_reunion_reminders() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_reunion_reminders() TO service_role;

-- Schedule reunion reminder check weekly
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.unschedule('reunion-reminder-check') WHERE EXISTS (
      SELECT 1 FROM cron.job WHERE jobname = 'reunion-reminder-check'
    );
    -- Run weekly on Mondays at 4 AM UTC (9:30 AM IST)
    PERFORM cron.schedule(
      'reunion-reminder-check',
      '0 4 * * 1',
      $$SELECT public.check_reunion_reminders();$$
    );
    RAISE NOTICE 'pg_cron scheduled for reunion reminders';
  ELSE
    RAISE NOTICE 'pg_cron extension not available. Run check_reunion_reminders() manually.';
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not schedule pg_cron: %', SQLERRM;
END $$;

COMMENT ON FUNCTION public.get_alumni_engagement_scores(text, integer) IS
  'Feature H3: Returns alumni engagement scores based on connections, mentorship, job sharing, events, and profile completeness.';
COMMENT ON FUNCTION public.get_cohort_tracking(integer) IS
  'Feature H5: Returns cohort tracking data by graduation year and department with employment and placement rates.';
COMMENT ON FUNCTION public.get_career_trajectory_jobs(uuid, integer) IS
  'Feature A4: Returns jobs that represent the next step in an alumni career path, scored by industry/department/skills/experience progression.';
COMMENT ON FUNCTION public.auto_suggest_batch_chapter() IS
  'Feature D2: Trigger that auto-suggests batch chapter membership based on graduation year.';
COMMENT ON FUNCTION public.check_reunion_reminders() IS
  'Feature I2: Scheduled function that checks for upcoming reunions and notifies alumni.';
