-- ============================================================================
-- BUG FIX: Replace non-existent notifications.user_id with recipient_id
-- ============================================================================
--
-- Problem:
--   Multiple RPC functions insert into public.notifications using column
--   "user_id", but the notifications table uses "recipient_id" (not user_id).
--   This causes hard failures on any status change or offer letter action.
--
-- Affected functions:
--   1. public.set_application_status
--   2. public.send_offer_letter (jsonb return)
--   3. public.withdraw_offer_letter (jsonb return)
--
-- Fix:
--   Replace "user_id" with "recipient_id" in all notification INSERTs.

-- 1. Fix set_application_status (20260610_fix_remaining_activity_logs_contract.sql)
CREATE OR REPLACE FUNCTION public.set_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL::text,
  p_rejection_reason text DEFAULT NULL::text,
  p_internal_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_applicant_id uuid;
  v_job_id uuid;
  v_old_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated';
  END IF;

  SELECT ja.applicant_id, ja.job_id, ja.status
    INTO v_applicant_id, v_job_id, v_old_status
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RAISE EXCEPTION 'Application not found';
  END IF;

  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
    RAISE EXCEPTION 'Not authorized';
  END IF;

  IF p_status NOT IN ('submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn') THEN
    RAISE EXCEPTION 'Invalid status value';
  END IF;

  UPDATE public.job_applications
     SET status = p_status,
         rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
         internal_notes = COALESCE(p_internal_notes, internal_notes),
         last_status_changed_at = now(),
         status_changed_by = v_user_id,
         updated_at = now()
   WHERE id = p_application_id;

  IF p_status NOT IN ('submitted', 'applied') THEN
    INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, created_at)
    VALUES (
      v_applicant_id,
      'job_application_status_change',
      'Application Status Updated',
      format('Status: %s', p_status),
      '/my-applications',
      jsonb_build_object('application_id', p_application_id, 'new_status', p_status, 'has_rejection_reason', p_rejection_reason IS NOT NULL),
      now()
    );
  END IF;

  INSERT INTO public.activity_logs (
    profile_id, action, entity_type, entity_id, details, created_at
  ) VALUES (
    v_user_id,
    'update_application_status',
    'job_application',
    p_application_id::text,
    jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
    now()
  );
END;
$function$;

-- 2. Fix send_offer_letter (20260610_fix_remaining_activity_logs_contract_completion.sql)
CREATE OR REPLACE FUNCTION public.send_offer_letter(
  p_application_id uuid,
  p_file_path text,
  p_file_name text,
  p_notes text DEFAULT NULL,
  p_expires_at timestamptz DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

  INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, created_at)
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

-- 3. Fix withdraw_offer_letter (20260610_fix_remaining_activity_logs_contract_completion.sql)
CREATE OR REPLACE FUNCTION public.withdraw_offer_letter(
  p_offer_id uuid,
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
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

  INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, created_at)
  VALUES (v_applicant_id, 'offer_withdrawn', 'Offer withdrawn', 'An employer has withdrawn an offer letter.', '/my-applications',
          jsonb_build_object('offer_id', p_offer_id, 'application_id', v_application_id, 'job_id', v_job_id), now());

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'withdraw_offer', 'offer_letter', p_offer_id::text,
          jsonb_build_object('application_id', v_application_id, 'job_id', v_job_id, 'has_reason', p_reason IS NOT NULL), now());

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn successfully');
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;
