-- Migration: get_admin_dashboard_metrics RPC
-- Purpose: Fetch all key dashboard metrics in a single RPC call for admin analytics
-- Security: SECURITY DEFINER with admin role check to prevent unauthorized access

-- Create or replace the RPC function
CREATE OR REPLACE FUNCTION public.get_admin_dashboard_metrics()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_active_users bigint;
  v_jobs_posted bigint;
  v_applications_30d bigint;
  v_events_published bigint;
  v_groups_public bigint;
  v_mentorships_active bigint;
  v_user_approvals_pending bigint;
  v_result json;
BEGIN
  -- Check if user is admin or super_admin
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles 
    WHERE id = auth.uid() 
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can access dashboard metrics'
    USING ERRCODE = '42501';
  END IF;

  -- 1. Active Users Count (users with is_online = true or recent activity)
  SELECT COUNT(DISTINCT id) INTO v_active_users
  FROM public.profiles
  WHERE is_online = true
  OR last_seen > now() - interval '30 minutes';

  -- 2. Jobs Posted (active jobs)
  SELECT COUNT(*) INTO v_jobs_posted
  FROM public.jobs
  WHERE status = 'active'
  AND approval_status = 'approved';

  -- 3. Applications (last 30 days)
  SELECT COUNT(*) INTO v_applications_30d
  FROM public.job_applications
  WHERE created_at > now() - interval '30 days';

  -- 4. Events (published)
  SELECT COUNT(*) INTO v_events_published
  FROM public.events
  WHERE status = 'published'
  AND approval_status = 'approved';

  -- 5. Groups (public visibility)
  SELECT COUNT(*) INTO v_groups_public
  FROM public.groups
  WHERE visibility = 'public'
  AND approval_status = 'approved';

  -- 6. Mentorships Active
  SELECT COUNT(*) INTO v_mentorships_active
  FROM public.mentorship_relationships
  WHERE status = 'active';

  -- 7. User Approvals (pending)
  SELECT COUNT(*) INTO v_user_approvals_pending
  FROM public.profiles
  WHERE approval_status = 'pending';

  -- Build result JSON
  v_result := json_build_object(
    'active_users', v_active_users,
    'jobs_posted', v_jobs_posted,
    'applications_30d', v_applications_30d,
    'events_published', v_events_published,
    'groups_public', v_groups_public,
    'mentorships_active', v_mentorships_active,
    'user_approvals_pending', v_user_approvals_pending,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$$;

-- Grant execute to authenticated users (function has internal admin check)
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;

-- Add comment
COMMENT ON FUNCTION public.get_admin_dashboard_metrics() IS 'Returns all key dashboard metrics for admin analytics in a single call. Requires admin role.';
