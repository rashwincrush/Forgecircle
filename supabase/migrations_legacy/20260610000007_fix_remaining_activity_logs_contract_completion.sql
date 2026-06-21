-- Gate: JOB_LEAD_APPROVAL_MESSAGE_ALUMNI_AND_REMAINING_ACTIVITY_LOGS_COMPLETION_GATE
-- Purpose: close remaining activity_logs contract mismatches and employer-only application RPC gaps.

begin;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_type WHERE typname = 'notification_type_enum') THEN
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'new_message';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'job_posted';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'job_approved';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'job_rejected';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'job_approval';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'job_application_status_change';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'offer_letter_received';
    ALTER TYPE public.notification_type_enum ADD VALUE IF NOT EXISTS 'offer_withdrawn';
  END IF;
END $$;

DROP POLICY IF EXISTS jobs_insert_alumni_job_leads ON public.jobs;
CREATE POLICY jobs_insert_alumni_job_leads ON public.jobs
FOR INSERT TO authenticated
WITH CHECK (
  auth.uid() IS NOT NULL
  AND shared_by_profile_id = auth.uid()
  AND created_by = auth.uid()
  AND job_origin IN ('alumni_shared','admin_shared')
  AND approval_status = 'pending'
  AND COALESCE(is_approved, false) = false
  AND COALESCE(is_active, false) = false
  AND COALESCE(application_management_enabled, false) = false
  AND EXISTS (
    SELECT 1
    FROM public.profiles p
    WHERE p.id = auth.uid()
      AND p.role IN ('alumni','admin','super_admin')
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
      AND COALESCE(p.is_active, true) = true
  )
);

-- start_impersonation: remove email/name PII from metadata and use activity_logs.profile_id/entity_id.
CREATE OR REPLACE FUNCTION public.start_impersonation(p_target_user_id uuid, p_ip_address text DEFAULT NULL::text, p_user_agent text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid := auth.uid();
  v_is_admin boolean;
  v_session_token text;
  v_session_id uuid;
  v_target_exists boolean;
BEGIN
  SELECT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_admin_id AND p.role IN ('admin','super_admin')) INTO v_is_admin;
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Only admins can impersonate users');
  END IF;
  IF v_admin_id = p_target_user_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot impersonate yourself');
  END IF;
  SELECT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = p_target_user_id) INTO v_target_exists;
  IF NOT v_target_exists THEN
    RETURN jsonb_build_object('success', false, 'error', 'Target user not found');
  END IF;

  UPDATE public.admin_impersonation_sessions SET ended_at = now() WHERE admin_id = v_admin_id AND ended_at IS NULL;

  INSERT INTO public.admin_impersonation_sessions (admin_id, target_user_id, ip_address, user_agent, metadata)
  VALUES (v_admin_id, p_target_user_id, p_ip_address, p_user_agent, jsonb_build_object('started_by', 'admin_interface'))
  RETURNING id, session_token INTO v_session_id, v_session_token;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_admin_id, 'impersonation_started', 'admin_impersonation_session', v_session_id::text, jsonb_build_object('target_user_id', p_target_user_id), now());

  RETURN jsonb_build_object('success', true, 'session_id', v_session_id, 'session_token', v_session_token, 'expires_at', now() + interval '2 hours', 'target_user', jsonb_build_object('id', p_target_user_id));
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_mentorship_goals(p_relationship_id uuid, p_goals jsonb)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_new_goals jsonb;
  v_progress integer;
  v_total integer;
  v_achieved integer;
BEGIN
  SELECT (mentor_id = v_user_id), (mentee_id = v_user_id) INTO v_is_mentor, v_is_mentee
  FROM public.mentorship_relationships WHERE id = p_relationship_id;
  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can update goals');
    END IF;
  END IF;

  v_new_goals := COALESCE(p_goals, '[]'::jsonb);
  v_total := jsonb_array_length(v_new_goals);
  IF v_total = 0 THEN
    v_progress := 0; v_achieved := 0;
  ELSE
    v_achieved := (SELECT COUNT(*)::int FROM jsonb_array_elements(v_new_goals) AS goal WHERE (goal->>'achieved')::boolean = true);
    v_progress := LEAST(100, (v_achieved * 100 / v_total));
  END IF;

  UPDATE public.mentorship_relationships SET goals = v_new_goals, progress_percentage = v_progress, updated_at = now() WHERE id = p_relationship_id;
  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'mentorship_goals_updated', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('total_goals', v_total, 'achieved_goals', v_achieved, 'progress', v_progress), now());

  RETURN jsonb_build_object('success', true, 'progress_percentage', v_progress, 'total_goals', v_total, 'achieved_goals', v_achieved, 'message', 'Goals updated successfully');
END;
$function$;

CREATE OR REPLACE FUNCTION public.submit_mentorship_feedback(p_relationship_id uuid, p_feedback text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_mentor boolean;
  v_is_mentee boolean;
  v_relationship record;
  v_other_feedback_exists boolean;
  v_all_goals_achieved boolean;
  v_auto_completed boolean := false;
  v_action text;
BEGIN
  SELECT mentor_id, mentee_id, mentor_feedback, mentee_feedback, goals, status
  INTO v_relationship
  FROM public.mentorship_relationships
  WHERE id = p_relationship_id;

  IF v_relationship IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Relationship not found');
  END IF;

  v_is_mentor := (v_relationship.mentor_id = v_user_id);
  v_is_mentee := (v_relationship.mentee_id = v_user_id);

  IF NOT v_is_mentor AND NOT v_is_mentee THEN
    IF NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
      RETURN jsonb_build_object('success', false, 'error', 'Only mentor, mentee, or admin can submit feedback');
    END IF;
  END IF;

  IF v_is_mentor OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = v_user_id AND p.role IN ('admin', 'super_admin')) THEN
    UPDATE public.mentorship_relationships SET mentor_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentee_feedback IS NOT NULL);
    v_action := 'mentor_feedback_submitted';
  ELSE
    UPDATE public.mentorship_relationships SET mentee_feedback = p_feedback, updated_at = now() WHERE id = p_relationship_id;
    v_other_feedback_exists := (v_relationship.mentor_feedback IS NOT NULL);
    v_action := 'mentee_feedback_submitted';
  END IF;

  v_all_goals_achieved := NOT EXISTS (
    SELECT 1 FROM jsonb_array_elements(COALESCE(v_relationship.goals, '[]'::jsonb)) AS goal WHERE (goal->>'achieved')::boolean = false
  );

  IF v_other_feedback_exists AND v_all_goals_achieved AND v_relationship.status = 'active' THEN
    UPDATE public.mentorship_relationships SET status = 'completed', end_date = now(), completion_date = now(), updated_at = now() WHERE id = p_relationship_id;
    v_auto_completed := true;
    INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
    VALUES (v_user_id, 'mentorship_auto_completed', 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('reason', 'both_feedback_and_all_goals_achieved'), now());
  END IF;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, v_action, 'mentorship_relationship', p_relationship_id::text, jsonb_build_object('feedback_length', length(p_feedback)), now());

  RETURN jsonb_build_object('success', true, 'message', 'Feedback submitted successfully', 'auto_completed', v_auto_completed);
END;
$function$;

CREATE OR REPLACE FUNCTION public.update_job_application_status(
  p_application_id uuid,
  p_new_status text,
  p_rejection_reason text DEFAULT NULL::text,
  p_internal_notes text DEFAULT NULL::text,
  p_interview_scheduled_at timestamp with time zone DEFAULT NULL::timestamp with time zone,
  p_interview_notes text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_job_id uuid;
  v_old_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT ja.job_id, ja.status INTO v_job_id, v_old_status FROM public.job_applications ja WHERE ja.id = p_application_id;
  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;
  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
  END IF;
  IF p_new_status NOT IN ('submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid status value');
  END IF;

  UPDATE public.job_applications
  SET status = p_new_status,
      rejection_reason = CASE WHEN p_new_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
      internal_notes = COALESCE(p_internal_notes, internal_notes),
      interview_scheduled_at = COALESCE(p_interview_scheduled_at, interview_scheduled_at),
      interview_notes = COALESCE(p_interview_notes, interview_notes),
      last_status_changed_at = now(),
      status_changed_by = v_user_id,
      updated_at = now()
  WHERE id = p_application_id;

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'update_application_status', 'job_application', p_application_id::text, jsonb_build_object('old_status', v_old_status, 'new_status', p_new_status), now());

  RETURN jsonb_build_object('success', true, 'message', 'Application status updated', 'application_id', p_application_id, 'status', p_new_status);
END;
$function$;

CREATE OR REPLACE FUNCTION public.send_offer_letter(p_application_id uuid, p_file_path text, p_file_name text, p_notes text DEFAULT NULL::text, p_expires_at timestamp with time zone DEFAULT NULL::timestamp with time zone)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_applicant_id uuid;
  v_job_id uuid;
  v_offer_id uuid;
BEGIN
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  SELECT ja.applicant_id, ja.job_id INTO v_applicant_id, v_job_id FROM public.job_applications ja WHERE ja.id = p_application_id;
  IF v_job_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Application not found'); END IF;
  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Not authorized'); END IF;
  IF p_expires_at IS NOT NULL AND p_expires_at <= now() THEN RETURN jsonb_build_object('success', false, 'error', 'Expiration time must be in the future'); END IF;

  UPDATE public.job_applications
  SET offer_letter_url = p_file_path, status = 'offered', internal_notes = COALESCE(p_notes, internal_notes),
      last_status_changed_at = now(), status_changed_by = v_user_id, updated_at = now()
  WHERE id = p_application_id;

  INSERT INTO public.offer_letters (application_id, job_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at)
  VALUES (p_application_id, v_job_id, v_user_id, v_applicant_id, p_file_path, p_file_name, p_notes, 'sent', now(), p_expires_at)
  RETURNING id INTO v_offer_id;

  INSERT INTO public.notifications (user_id, type, title, message, link, metadata, created_at)
  VALUES (v_applicant_id, 'offer_letter_received', 'Offer Letter Available!', 'An employer has sent you an offer letter.', '/my-applications',
          jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'send_offer_letter', 'job_application', p_application_id::text,
          jsonb_build_object('job_id', v_job_id, 'applicant_id', v_applicant_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  RETURN jsonb_build_object('success', true, 'message', 'Offer letter sent successfully', 'application_id', p_application_id, 'offer_id', v_offer_id);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

CREATE OR REPLACE FUNCTION public.withdraw_offer(p_offer_id uuid, p_reason text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_application_id uuid;
  v_job_id uuid;
  v_applicant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  SELECT ol.application_id, ol.job_id, ol.applicant_id INTO v_application_id, v_job_id, v_applicant_id FROM public.offer_letters ol WHERE ol.id = p_offer_id;
  IF v_job_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Offer not found'); END IF;
  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Not authorized'); END IF;

  UPDATE public.offer_letters SET status = 'withdrawn', withdrawn_at = now(), withdrawal_reason = p_reason, updated_at = now() WHERE id = p_offer_id;
  UPDATE public.job_applications SET status = 'under_review', offer_letter_url = NULL, withdrawal_reason = p_reason, withdrawn_at = now(), updated_at = now() WHERE id = v_application_id;

  INSERT INTO public.notifications (user_id, type, title, message, link, metadata, created_at)
  VALUES (v_applicant_id, 'offer_withdrawn', 'Offer withdrawn', 'An employer has withdrawn an offer letter.', '/my-applications',
          jsonb_build_object('offer_id', p_offer_id, 'application_id', v_application_id, 'job_id', v_job_id), now());

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'withdraw_offer', 'offer_letter', p_offer_id::text,
          jsonb_build_object('application_id', v_application_id, 'job_id', v_job_id, 'has_reason', p_reason IS NOT NULL), now());

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn successfully');
END;
$function$;

commit;
