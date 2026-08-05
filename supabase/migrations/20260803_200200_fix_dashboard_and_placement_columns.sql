-- ============================================================
-- Migration: Fix Dashboard Summary + Student Placement Profile Columns
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3)
-- Bugs fixed: dashboard field mismatch, onboarding upsert columns
-- ============================================================

-- ── Fix 11: get_dashboard_summary_for_user — add student-specific fields ──
-- Bug: Frontend reads total_alumni/active_mentors/active_jobs but RPC returns total_users/open_jobs/active_employers
-- Fix: Add the missing fields to the RPC return shape
CREATE OR REPLACE FUNCTION public.get_dashboard_summary_for_user(p_user_id uuid DEFAULT NULL::uuid)
 RETURNS jsonb
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_target uuid := COALESCE(p_user_id, auth.uid());
  v_role text;
  v_result jsonb;
BEGIN
  IF v_target IS NULL THEN
    RETURN jsonb_build_object('error', 'Authentication required');
  END IF;

  v_role := public.get_user_role(v_target);

  SELECT jsonb_build_object(
    -- Legacy fields (kept for backward compat)
    'total_users', (SELECT count(*)::int FROM public.profiles WHERE COALESCE(is_deleted, false) = false),
    'pending_approvals', (SELECT count(*)::int FROM public.profiles WHERE approval_status = 'pending' AND COALESCE(is_deleted, false) = false),
    'open_jobs', (SELECT count(*)::int FROM public.jobs WHERE is_active = true AND is_approved = true),
    'upcoming_events', (SELECT count(*)::int FROM public.events WHERE start_date >= CURRENT_DATE AND is_published = true AND approval_status = 'approved'),
    'active_employers', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'employer' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false AND COALESCE(p.is_active, true) = true),
    'my_connections', (SELECT count(*)::int FROM public.connections c WHERE (c.requester_id = v_target OR c.recipient_id = v_target) AND c.status = 'accepted'),
    'unread_messages', (
      SELECT count(*)::int
      FROM public.messages m
      JOIN public.conversation_participants cp ON cp.conversation_id = m.conversation_id
      WHERE cp.user_id = v_target
        AND m.sender_id <> v_target
        AND (cp.last_read_at IS NULL OR m.sent_at > cp.last_read_at)
    ),
    -- New fields matching frontend expectations
    'total_alumni', (SELECT count(*)::int FROM public.profiles p WHERE p.role = 'alumni' AND p.approval_status = 'approved' AND COALESCE(p.is_deleted, false) = false),
    'active_mentors', (SELECT count(*)::int FROM public.mentor_profiles mp JOIN public.profiles p ON p.id = mp.user_id WHERE mp.is_active = true AND p.is_available_for_mentorship = true AND COALESCE(p.is_deleted, false) = false),
    'active_jobs', (SELECT count(*)::int FROM public.jobs WHERE is_active = true AND is_approved = true AND coalesce(lower(status), 'active') = 'active'),
    'role_data',
      CASE
        WHEN v_role = 'employer' THEN jsonb_build_object(
          'my_active_jobs', (SELECT count(*)::int FROM public.jobs j WHERE j.created_by = v_target AND j.is_active = true),
          'my_total_applications', (SELECT count(*)::int FROM public.job_applications ja JOIN public.jobs j ON j.id = ja.job_id WHERE j.created_by = v_target)
        )
        WHEN v_role IN ('student', 'alumni') THEN jsonb_build_object(
          'my_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target),
          'my_pending_applications', (SELECT count(*)::int FROM public.job_applications ja WHERE ja.applicant_id = v_target AND ja.status = 'pending')
        )
        ELSE '{}'::jsonb
      END
  ) INTO v_result;

  RETURN v_result;
END;
$function$;

-- ── Fix 12: Add backlog_status + certifications to student_placement_profiles ──
-- Bug: Onboarding wizard upserts backlog_status/certifications but columns don't exist
ALTER TABLE public.student_placement_profiles
  ADD COLUMN IF NOT EXISTS backlog_status text DEFAULT 'none',
  ADD COLUMN IF NOT EXISTS certifications jsonb DEFAULT '[]'::jsonb;
