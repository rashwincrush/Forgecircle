-- =============================================================================
-- P1-2: Add placement_officer branch to get_dashboard_summary_for_user RPC
-- =============================================================================
-- PURPOSE:
--   The role_data CASE in get_dashboard_summary_for_user only had branches for
--   employer and student/alumni. placement_officer fell through to empty jsonb.
--   This adds a PO-specific branch with placement-relevant counts.
--
-- Run ID: 2026-08-04-placement-officer
-- =============================================================================

CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_role   text;
  v_is_deleted boolean;
  v_summary jsonb;
BEGIN
  IF v_target IS NULL THEN
    RETURN jsonb_build_object('error', 'Not authenticated');
  END IF;

  SELECT primary_role::text, COALESCE(is_deleted, false)
  INTO v_role, v_is_deleted
  FROM public.profiles
  WHERE id = v_target;

  IF v_is_deleted OR v_role IS NULL THEN
    RETURN jsonb_build_object('error', 'User not found or deleted');
  END IF;

  v_summary := jsonb_build_object(
    'role', v_role,
    'total_alumni', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'alumni' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_students', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'student' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'total_employers', (SELECT count(*)::int FROM public.profiles p WHERE p.primary_role = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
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
  );

  -- Add role-specific data
  v_summary := v_summary || jsonb_build_object(
    'role_data', CASE
      WHEN v_role = 'employer' THEN jsonb_build_object(
        'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
        'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target),
        'has_company_profile', EXISTS(SELECT 1 FROM public.companies c WHERE c.created_by = v_target AND COALESCE(c.is_deleted, false) = false)
      )
      WHEN v_role = 'placement_officer' THEN jsonb_build_object(
        'total_companies', (SELECT count(*)::int FROM public.companies c WHERE COALESCE(c.is_deleted, false) = false),
        'active_drives', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'open' AND COALESCE(pd.is_deleted, false) = false),
        'closed_drives', (SELECT count(*)::int FROM public.placement_drives pd WHERE pd.status = 'closed' AND COALESCE(pd.is_deleted, false) = false),
        'total_applications', (SELECT count(*)::int FROM public.job_applications ja),
        'total_offers', (SELECT count(*)::int FROM public.offer_letters ol),
        'pending_approvals', (SELECT count(*)::int FROM public.profiles p WHERE p.approval_status = 'pending' AND COALESCE(p.is_deleted, false) = false)
      )
      WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
        'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
        'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
      )
      ELSE jsonb_build_object()
    END
  );

  -- Add upcoming events list
  v_summary := v_summary || jsonb_build_object(
    'upcoming_events_list',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', e.id, 'title', e.title, 'start_date', e.start_date, 'start_time', e.start_at, 'location', e.location, 'event_type', e.event_type) ORDER BY e.start_date ASC, e.start_at ASC)
       FROM (SELECT id, title, start_date, start_at, location, event_type FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved' ORDER BY start_date ASC, start_at ASC LIMIT 3) e),
      '[]'::jsonb
    )
  );

  -- Add recent jobs list
  v_summary := v_summary || jsonb_build_object(
    'recent_jobs',
    COALESCE(
      (SELECT jsonb_agg(jsonb_build_object('id', j.id, 'title', j.title, 'company_name', COALESCE(c.name, j.company_name), 'location', j.location, 'salary_range', CASE WHEN j.salary_min IS NOT NULL AND j.salary_max IS NOT NULL THEN j.salary_min::text || ' - ' || j.salary_max::text WHEN j.salary_min IS NOT NULL THEN 'From ' || j.salary_min::text ELSE 'Not specified' END, 'created_at', j.created_at) ORDER BY j.created_at DESC)
       FROM (SELECT id, title, company_id, company_name, location, salary_min, salary_max, created_at FROM public.jobs WHERE is_active = true AND is_approved = true ORDER BY created_at DESC LIMIT 3) j
       LEFT JOIN public.companies c ON c.id = j.company_id),
      '[]'::jsonb
    )
  );

  RETURN v_summary;
END;
$function$;
