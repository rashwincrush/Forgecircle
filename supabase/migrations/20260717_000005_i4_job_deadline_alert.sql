-- ============================================================
-- Feature I4: Job Deadline Alert
-- Wave 2, Feature 11 of the SQL Features Playbook
-- ============================================================
-- Creates:
-- 1. A function that checks for jobs closing within 48 hours
-- 2. A pg_cron schedule to run daily
-- 3. Inserts notifications into the notifications table
-- 4. An RPC to fetch deadline alerts for the current user
-- ============================================================

-- ============================================================
-- 1. Function: check_job_deadlines
-- Runs daily via pg_cron, checks for jobs closing within 48h
-- and creates notifications for students who haven't applied yet
-- ============================================================
CREATE OR REPLACE FUNCTION public.check_job_deadlines()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_alert_count integer := 0;
BEGIN
  -- Insert notifications for jobs closing within 48 hours
  -- Only for students who haven't applied yet and match the job's department
  INSERT INTO public.notifications (user_id, type, title, body, metadata, created_at)
  SELECT
    p.id AS user_id,
    'job_deadline_alert' AS type,
    'Job deadline approaching: ' || j.title AS title,
    j.title || ' at ' || COALESCE(j.company_name, 'a company') ||
    ' closes in less than 48 hours. Apply now!' AS body,
    jsonb_build_object(
      'job_id', j.id,
      'job_title', j.title,
      'company_name', j.company_name,
      'deadline', j.application_deadline,
      'hours_remaining', EXTRACT(HOURS FROM (j.application_deadline - now()))
    ) AS metadata,
    now()
  FROM public.jobs j
  CROSS JOIN public.profiles p
  WHERE j.is_active = true
    AND j.approval_status = 'approved'
    AND coalesce(lower(j.status), 'active') = 'active'
    AND j.application_deadline IS NOT NULL
    AND j.application_deadline > now()
    AND j.application_deadline <= now() + interval '48 hours'
    -- Student hasn't applied yet
    AND NOT EXISTS (
      SELECT 1 FROM public.job_applications ja
      WHERE ja.job_id = j.id AND ja.applicant_id = p.id
    )
    -- Department match (if job has department specified)
    AND (
      j.department IS NULL OR p.department IS NULL OR
      lower(trim(j.department)) = lower(trim(p.department)) OR
      lower(trim(j.department)) ILIKE '%' || lower(trim(p.department)) || '%'
    )
    -- Only students
    AND p.role = 'student'
    AND p.approval_status = 'approved'
    AND COALESCE(p.is_deleted, false) = false
    -- Don't create duplicate notifications (check last 7 days)
    AND NOT EXISTS (
      SELECT 1 FROM public.notifications n
      WHERE n.user_id = p.id
        AND n.type = 'job_deadline_alert'
        AND (n.metadata->>'job_id') = j.id::text
        AND n.created_at > now() - interval '7 days'
    );

  GET DIAGNOSTICS v_alert_count = ROW_COUNT;

  -- Log the alert count (optional, for monitoring)
  INSERT INTO public.activity_events (event_type, event_data, created_at)
  VALUES (
    'job_deadline_check',
    jsonb_build_object('alerts_created', v_alert_count, 'checked_at', now()),
    now()
  )
  ON CONFLICT DO NOTHING;

END;
$$;

REVOKE ALL ON FUNCTION public.check_job_deadlines() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_job_deadlines() TO service_role;

-- ============================================================
-- 2. Schedule with pg_cron (if extension is available)
-- Runs daily at 9 AM IST (3:30 AM UTC)
-- ============================================================
DO $$
BEGIN
  -- Try to schedule with pg_cron if available
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    -- Drop existing schedule if any
    PERFORM cron.unschedule('job-deadline-check') WHERE EXISTS (
      SELECT 1 FROM cron.job WHERE jobname = 'job-deadline-check'
    );
    -- Schedule daily at 3:30 AM UTC (9 AM IST)
    PERFORM cron.schedule(
      'job-deadline-check',
      '30 3 * * *',
      $$SELECT public.check_job_deadlines();$$
    );
    RAISE NOTICE 'pg_cron scheduled for job deadline alerts';
  ELSE
    RAISE NOTICE 'pg_cron extension not available. Run check_job_deadlines() manually or set up external scheduler.';
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not schedule pg_cron: %', SQLERRM;
END $$;

-- ============================================================
-- 3. RPC: get_job_deadline_alerts
-- Returns active deadline alerts for the current user
-- ============================================================
CREATE OR REPLACE FUNCTION public.get_job_deadline_alerts(
  p_user_id uuid DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := COALESCE(p_user_id, auth.uid());
  v_result jsonb;
BEGIN
  IF v_profile_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  WITH alerts AS (
    SELECT
      j.id, j.title, j.company_name, j.location, j.application_deadline,
      j.salary_min, j.salary_max, j.job_type, j.department,
      EXTRACT(HOURS FROM (j.application_deadline - now())) AS hours_remaining,
      CASE
        WHEN j.application_deadline - now() <= interval '12 hours' THEN 'critical'
        WHEN j.application_deadline - now() <= interval '24 hours' THEN 'urgent'
        ELSE 'warning'
      END AS urgency_level,
      -- Check if user has started an application
      EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.job_id = j.id AND ja.applicant_id = v_profile_id
      ) AS has_applied
    FROM public.jobs j
    WHERE j.is_active = true
      AND j.approval_status = 'approved'
      AND coalesce(lower(j.status), 'active') = 'active'
      AND j.application_deadline IS NOT NULL
      AND j.application_deadline > now()
      AND j.application_deadline <= now() + interval '48 hours'
      -- Department match
      AND (
        j.department IS NULL OR
        EXISTS (
          SELECT 1 FROM public.profiles p
          WHERE p.id = v_profile_id
            AND p.department IS NOT NULL
            AND (lower(trim(j.department)) = lower(trim(p.department))
                 OR lower(trim(j.department)) ILIKE '%' || lower(trim(p.department)) || '%')
        )
      )
      -- User hasn't applied
      AND NOT EXISTS (
        SELECT 1 FROM public.job_applications ja
        WHERE ja.job_id = j.id AND ja.applicant_id = v_profile_id
      )
    ORDER BY j.application_deadline ASC
    LIMIT 10
  )
  SELECT jsonb_build_object(
    'items', COALESCE(jsonb_agg(jsonb_build_object(
      'id', a.id, 'title', a.title, 'company_name', a.company_name,
      'location', a.location, 'application_deadline', a.application_deadline,
      'salary_min', a.salary_min, 'salary_max', a.salary_max,
      'job_type', a.job_type, 'department', a.department,
      'hours_remaining', round(a.hours_remaining, 0),
      'urgency_level', a.urgency_level,
      'has_applied', a.has_applied
    )), '[]'::jsonb),
    'total_count', count(*)
  ) INTO v_result FROM alerts a;

  RETURN COALESCE(v_result, jsonb_build_object('items', '[]'::jsonb, 'total_count', 0));
END;
$$;

REVOKE ALL ON FUNCTION public.get_job_deadline_alerts(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_job_deadline_alerts(uuid) TO authenticated, service_role;

COMMENT ON FUNCTION public.check_job_deadlines() IS
  'Feature I4: Scheduled function that checks for jobs closing within 48h and creates notifications for eligible students.';
COMMENT ON FUNCTION public.get_job_deadline_alerts(uuid) IS
  'Feature I4: Returns active job deadline alerts for the current user, sorted by urgency.';
