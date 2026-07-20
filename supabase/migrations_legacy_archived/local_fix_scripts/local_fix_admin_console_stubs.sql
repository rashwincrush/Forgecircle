-- Local compatibility stubs for Admin Console / Dashboard RPCs.
-- These are minimal implementations to prevent 400 errors while full module patches are built.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- ============================================================================
-- 1. Dashboard summary (used by all V3 dashboards)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_viewer uuid := auth.uid();
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  RETURN jsonb_build_object(
    'user_id', COALESCE(p_user_id, v_viewer),
    'role', (SELECT role FROM public.profiles WHERE id = COALESCE(p_user_id, v_viewer)),
    'counts', jsonb_build_object(
      'total_alumni', 0,
      'total_students', 0,
      'total_employers', 0,
      'total_users', 0,
      'pending_approvals', 0,
      'security_alerts', 0,
      'active_mentors', 0,
      'total_companies', 0,
      'active_drives', 0,
      'placement_outcomes', 0,
      'job_applications', 0,
      'my_connections', 0,
      'upcoming_events', 0,
      'active_jobs', 0,
      'unread_messages', 0
    ),
    'upcoming_events_list', '[]'::jsonb,
    'recommended_jobs_list', '[]'::jsonb,
    'role_data', '{}'::jsonb
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_dashboard_summary_for_user(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_dashboard_summary_for_user(uuid) TO authenticated;

-- ============================================================================
-- 2. Admin dashboard metrics (used by useAnalytics hook)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_admin_dashboard_metrics()
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid() AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can access dashboard metrics' USING ERRCODE = '42501';
  END IF;

  RETURN json_build_object(
    'total_alumni', 0,
    'pending_user_approvals', 0,
    'active_mentorships', 0,
    'jobs_posted_this_month', 0,
    'pending_job_approvals', 0,
    'new_alumni_this_week', 0,
    'active_users', 0,
    'jobs_posted', 0,
    'applications_30d', 0,
    'events_published', 0,
    'groups_public', 0,
    'mentorships_active', 0,
    'user_approvals_pending', 0,
    'fetched_at', now()
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_admin_dashboard_metrics() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;

-- ============================================================================
-- 3. User analytics overview (used by Admin Analytics page)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_user_analytics()
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN json_build_object(
    'total_alumni', 0,
    'pending_user_approvals', 0,
    'active_mentorships', 0,
    'jobs_this_month', 0,
    'events_this_month', 0
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_user_analytics() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_user_analytics() TO authenticated;

-- ============================================================================
-- 4. Recent activity feed (used by Admin Analytics and RecentActivity)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_recent_activity(p_limit integer DEFAULT 5)
RETURNS TABLE(activity_type text, title text, ref_id uuid, url text, created_at timestamp with time zone, meta jsonb)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT
    NULL::text AS activity_type,
    NULL::text AS title,
    NULL::uuid AS ref_id,
    NULL::text AS url,
    NULL::timestamp with time zone AS created_at,
    NULL::jsonb AS meta
  WHERE false;
$$;

REVOKE ALL ON FUNCTION public.get_recent_activity(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_recent_activity(integer) TO authenticated;

-- ============================================================================
-- 5. Job / placement analytics stubs
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_job_success_rate(p_days integer DEFAULT 90)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN json_build_object('success_rate', 0);
END;
$$;

REVOKE ALL ON FUNCTION public.get_job_success_rate(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_job_success_rate(integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.get_avg_time_to_fill(p_days integer DEFAULT 90)
RETURNS numeric
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN 0::numeric;
END;
$$;

REVOKE ALL ON FUNCTION public.get_avg_time_to_fill(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_avg_time_to_fill(integer) TO authenticated;

-- ============================================================================
-- 6. Mentorship analytics stubs used by admin dashboards
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_mentorship_effectiveness_report()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN jsonb_build_object(
    'mentors', '[]'::jsonb,
    'program_summary', jsonb_build_object(
      'total_mentors', 0,
      'total_mentees', 0,
      'active_relationships', 0,
      'completed_relationships', 0,
      'average_rating', 0
    )
  );
END;
$$;

REVOKE ALL ON FUNCTION public.get_mentorship_effectiveness_report() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_effectiveness_report() TO authenticated;

CREATE OR REPLACE FUNCTION public.get_mentorship_requests_this_month()
RETURNS integer
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT 0;
$$;

REVOKE ALL ON FUNCTION public.get_mentorship_requests_this_month() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_requests_this_month() TO authenticated;

CREATE OR REPLACE FUNCTION public.get_mentorship_success_rate(p_days integer DEFAULT 90)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN 0;
END;
$$;

REVOKE ALL ON FUNCTION public.get_mentorship_success_rate(integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_mentorship_success_rate(integer) TO authenticated;

CREATE OR REPLACE FUNCTION public.get_avg_session_rating()
RETURNS numeric
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
BEGIN
  RETURN 0::numeric;
END;
$$;

REVOKE ALL ON FUNCTION public.get_avg_session_rating() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_avg_session_rating() TO authenticated;

COMMIT;
