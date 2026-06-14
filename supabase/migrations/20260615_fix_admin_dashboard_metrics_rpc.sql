-- Migration: fix_admin_dashboard_metrics_rpc
-- Purpose: Align get_admin_dashboard_metrics return keys with AdminDashboard.js expectations
-- Safety: CREATE OR REPLACE preserves existing grants. SECURITY DEFINER + internal admin check.
-- Date: 2026-06-15

CREATE OR REPLACE FUNCTION public.get_admin_dashboard_metrics()
RETURNS JSON
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_total_alumni bigint;
  v_pending_user_approvals bigint;
  v_active_mentorships bigint;
  v_jobs_posted_this_month bigint;
  v_pending_job_approvals bigint;
  v_new_alumni_this_week bigint;
  -- Backward-compatible keys for useAnalytics.js
  v_active_users bigint;
  v_jobs_posted bigint;
  v_applications_30d bigint;
  v_events_published bigint;
  v_groups_public bigint;
  v_result json;
BEGIN
  -- Admin role check
  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = auth.uid()
    AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Only admins can access dashboard metrics'
    USING ERRCODE = '42501';
  END IF;

  -- 1. Total Alumni (approved, not deleted)
  SELECT COUNT(*) INTO v_total_alumni
  FROM public.profiles
  WHERE role = 'alumni'
    AND approval_status = 'approved'
    AND is_deleted = false;

  -- 2. Pending User Approvals (not deleted)
  SELECT COUNT(*) INTO v_pending_user_approvals
  FROM public.profiles
  WHERE approval_status = 'pending'
    AND is_deleted = false;

  -- 3. Active Mentorships
  SELECT COUNT(*) INTO v_active_mentorships
  FROM public.mentorship_relationships
  WHERE status = 'active';

  -- 4. Jobs Posted This Month (all jobs created in the last 30 days, any status)
  SELECT COUNT(*) INTO v_jobs_posted_this_month
  FROM public.jobs
  WHERE created_at > now() - interval '1 month';

  -- 5. Pending Job Approvals
  -- Aligns with ContentApproval.js applyPendingFilters:
  -- not approved (null or false) AND not rejected (null or false)
  SELECT COUNT(*) INTO v_pending_job_approvals
  FROM public.jobs
  WHERE coalesce(is_approved, false) = false
    AND coalesce(is_rejected, false) = false;

  -- 6. New Alumni This Week
  SELECT COUNT(*) INTO v_new_alumni_this_week
  FROM public.profiles
  WHERE role = 'alumni'
    AND created_at > now() - interval '7 days'
    AND is_deleted = false;

  -- 7. Backward-compatible: Active Users (online or seen in last 30 min)
  SELECT COUNT(DISTINCT id) INTO v_active_users
  FROM public.profiles
  WHERE is_online = true
  OR last_seen > now() - interval '30 minutes';

  -- 8. Backward-compatible: Jobs Posted (active + approved)
  SELECT COUNT(*) INTO v_jobs_posted
  FROM public.jobs
  WHERE status = 'active'
    AND approval_status = 'approved';

  -- 9. Backward-compatible: Applications (last 30 days)
  SELECT COUNT(*) INTO v_applications_30d
  FROM public.job_applications
  WHERE created_at > now() - interval '30 days';

  -- 10. Backward-compatible: Events Published (approved)
  SELECT COUNT(*) INTO v_events_published
  FROM public.events
  WHERE status = 'published'
    AND approval_status = 'approved';

  -- 11. Backward-compatible: Public Groups (approved)
  SELECT COUNT(*) INTO v_groups_public
  FROM public.groups
  WHERE visibility = 'public'
    AND approval_status = 'approved';

  -- Build result JSON with keys matching AdminDashboard.js exactly
  -- PLUS backward-compatible keys for useAnalytics.js
  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'pending_user_approvals', v_pending_user_approvals,
    'active_mentorships', v_active_mentorships,
    'jobs_posted_this_month', v_jobs_posted_this_month,
    'pending_job_approvals', v_pending_job_approvals,
    'new_alumni_this_week', v_new_alumni_this_week,
    -- Backward-compatible keys
    'active_users', v_active_users,
    'jobs_posted', v_jobs_posted,
    'applications_30d', v_applications_30d,
    'events_published', v_events_published,
    'groups_public', v_groups_public,
    'mentorships_active', v_active_mentorships,
    'user_approvals_pending', v_pending_user_approvals,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$$;

-- Grant execute to authenticated users (function has internal admin check)
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;

-- Update comment
COMMENT ON FUNCTION public.get_admin_dashboard_metrics() IS 'Returns admin dashboard metrics with keys matching AdminDashboard.js: total_alumni, pending_user_approvals, active_mentorships, jobs_posted_this_month, pending_job_approvals, new_alumni_this_week. Requires admin role.';
