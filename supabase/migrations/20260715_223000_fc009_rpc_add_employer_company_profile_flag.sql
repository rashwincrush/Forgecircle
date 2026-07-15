-- FC-009 Fix: Add has_company_profile flag to employer role_data
-- Date: 2026-07-15
--
-- The EmployerDashboard "Company Profile" stat was hardcoded to 'Live' regardless
-- of whether the employer had actually set up their company profile. This migration
-- adds a 'has_company_profile' boolean to the employer's role_data in the RPC,
-- enabling the frontend to show 'Live' or 'Not Set Up' truthfully.
--
-- Applied via Supabase MCP on 2026-07-15. This file is the local tracking copy.

CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(
  p_user_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_role       text;
  v_is_deleted boolean;
  v_viewer     uuid := auth.uid();
  v_target     uuid := COALESCE(p_user_id, v_viewer);
  v_result     jsonb;
BEGIN
  IF v_viewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  IF v_target <> v_viewer THEN
    RAISE EXCEPTION 'Access denied: cannot view other users'' dashboard summary';
  END IF;

  SELECT role, COALESCE(is_deleted, false)
  INTO v_role, v_is_deleted
  FROM public.profiles
  WHERE id = v_target;

  IF v_is_deleted OR v_role IS NULL THEN
    RAISE EXCEPTION 'User not found or deleted';
  END IF;

  v_result := jsonb_build_object(
    'user_id', v_target,
    'role', v_role,
    'counts', jsonb_build_object(
      'total_alumni', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'alumni' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
      'total_students', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'student' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
      'total_employers', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
      'total_users', (SELECT count(*)::int FROM public.profiles p WHERE COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true AND p.approval_status = 'approved'),
      'pending_approvals', (SELECT count(*)::int FROM public.profiles p WHERE p.approval_status = 'pending' AND COALESCE(p.is_deleted, false) = false),
      'security_alerts', (SELECT count(*)::int FROM public.system_alerts sa WHERE COALESCE(sa.is_resolved, false) = false),
      'active_mentors', (SELECT count(*)::int FROM public.mentor_profiles mp WHERE mp.is_accepting_mentees = true),
      'total_companies', (SELECT count(*)::int FROM public.companies c WHERE COALESCE(c.is_deleted, false) = false),
      'active_drives', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'open' AND COALESCE(pd.is_deleted, false) = false),
      'placement_outcomes', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'closed' AND COALESCE(pd.is_deleted, false) = false),
      'job_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
      'my_connections', (SELECT count(*)::int FROM public.connections c WHERE (c.requester_id = v_target OR c.recipient_id = v_target) AND c.status = 'accepted'),
      'upcoming_events', (SELECT count(*)::int FROM public.events e WHERE e.start_date >= CURRENT_DATE AND e.is_published = true AND e.approval_status = 'approved'),
      'active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.is_active = true AND j.is_approved = true),
      'unread_messages', (SELECT count(*)::int FROM public.messages m WHERE m.recipient_id = v_target AND m.read_at IS NULL)
    ),
    'upcoming_events_list', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'start_date', e.start_date, 'start_time', e.start_time, 'location', e.location, 'event_type', e.event_type) ORDER BY e.start_date ASC, e.start_time ASC)
      FROM (SELECT id, title, start_date, start_at AS start_time, location, event_type FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved' ORDER BY start_date ASC, start_at ASC LIMIT 3) e
    ), '[]'::jsonb),
    'recommended_jobs_list', COALESCE((
      SELECT jsonb_agg(jsonb_build_object('id', j.id, 'title', j.title, 'company_name', COALESCE(c.name, j.company_name), 'location', j.location, 'salary_range', CASE WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN j.salary_min::text || ' - ' || j.salary_max::text WHEN j.salary_min IS NOT NULL THEN 'From ' || j.salary_min::text ELSE 'Not specified' END, 'created_at', j.created_at) ORDER BY j.created_at DESC)
      FROM (SELECT id, title, company_id, company_name, location, salary_min, salary_max, created_at FROM public.jobs WHERE is_active = true AND is_approved = true ORDER BY created_at DESC LIMIT 3) j
      LEFT JOIN public.companies c ON c.id = j.company_id
    ), '[]'::jsonb),
    'role_data', CASE
      WHEN v_role = 'employer' THEN jsonb_build_object(
        'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
        'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
        'has_company_profile', EXISTS(SELECT 1 FROM public.companies c WHERE c.created_by = v_target AND COALESCE(c.is_deleted, false) = false)
      )
      WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
        'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
        'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
      )
      ELSE '{}'::jsonb
    END
  );

  RETURN v_result;
END;
$function$;
