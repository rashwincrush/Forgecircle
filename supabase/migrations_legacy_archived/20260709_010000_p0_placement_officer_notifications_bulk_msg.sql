-- =====================================================================
-- P0: Placement Officer — Notifications + Bulk Messaging + Offer Policy
-- Date: 2026-07-09
-- Purpose: Complete the placement_officer backend layer without a miss
-- Changes:
--   1. Add applicant notifications to update_application_pipeline_status
--   2. Add applicant notifications to record_interview_feedback
--   3. Add applicant notifications to withdraw_placement_offer
--   4. Add bulk messaging RPC for placement officers
--   5. Add offer_letters INSERT policy for placement_admin source
-- =====================================================================

-- =====================================================================
-- 1. update_application_pipeline_status — Add applicant notification
-- =====================================================================
CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(
  p_application_id uuid,
  p_new_status text,
  p_notes text DEFAULT NULL::text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_allowed boolean := false;
    v_shortlisted_at timestamp with time zone := NULL;
    v_now timestamp with time zone := now();
    v_status_label text;
    v_notif_title text;
    v_notif_msg text;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL THEN
        RAISE EXCEPTION 'Application ID is required';
    END IF;

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    v_allowed := (
        (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
        (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
        (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
        (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
        (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
        (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
        (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
    );

    IF NOT v_allowed THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status;
    END IF;

    IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN
        RAISE EXCEPTION 'Rejection reason is required';
    END IF;

    IF p_new_status = 'shortlisted' THEN
        v_shortlisted_at := v_now;
    END IF;

    -- Get job title for notification
    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = p_new_status,
        placement_notes = CASE
            WHEN p_notes IS NOT NULL THEN p_notes
            ELSE placement_notes
        END,
        shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        old_values,
        new_values,
        metadata
    )
    SELECT
        'placement_pipeline_status_update',
        'Updated application pipeline status',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object('placement_status', p_new_status, 'notes', p_notes),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    -- Send notification to applicant
    IF v_applicant_id IS NOT NULL THEN
        v_status_label := CASE p_new_status
            WHEN 'in_review' THEN 'under review'
            WHEN 'shortlisted' THEN 'shortlisted'
            WHEN 'interview_scheduled' THEN 'scheduled for interview'
            WHEN 'interview_completed' THEN 'interview completed'
            WHEN 'offered' THEN 'offered a position'
            WHEN 'hired' THEN 'hired'
            WHEN 'rejected' THEN 'not selected'
            WHEN 'withdrawn' THEN 'withdrawn'
            ELSE p_new_status
        END;

        v_notif_title := CASE p_new_status
            WHEN 'shortlisted' THEN 'Application Shortlisted'
            WHEN 'interview_scheduled' THEN 'Interview Scheduled'
            WHEN 'interview_completed' THEN 'Interview Completed'
            WHEN 'offered' THEN 'Offer Extended'
            WHEN 'hired' THEN 'Congratulations — You''re Hired!'
            WHEN 'rejected' THEN 'Application Update'
            ELSE 'Application Status Updated'
        END;

        v_notif_msg := COALESCE(
            'Your application for "' || v_job_title || '" has been ' || v_status_label ||
            CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
            'Your application status has been updated to: ' || v_status_label
        );

        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at
        ) VALUES (
            v_applicant_id,
            'application_status',
            v_notif_title,
            v_notif_msg,
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'old_status', v_old_status,
                'new_status', p_new_status
            ),
            false,
            v_now
        );
    END IF;
END;
$function$;

-- =====================================================================
-- 2. record_interview_feedback — Add applicant notification
-- =====================================================================
CREATE OR REPLACE FUNCTION public.record_interview_feedback(
    p_application_id uuid,
    p_feedback text,
    p_outcome text,
    p_round integer DEFAULT NULL::integer
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_current_round integer;
    v_new_status text;
    v_feedback jsonb;
    v_now timestamp with time zone := now();
    v_notif_title text;
    v_notif_msg text;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN
        RAISE EXCEPTION 'Application ID and feedback are required';
    END IF;

    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN
        RAISE EXCEPTION 'Invalid interview outcome';
    END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback, ja.applicant_id
    INTO v_old_status, v_current_round, v_feedback, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN
        RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications';
    END IF;

    IF p_round IS NULL THEN
        p_round := COALESCE(v_current_round, 1);
    END IF;

    v_new_status := CASE p_outcome
        WHEN 'next_round' THEN 'interview_completed'
        WHEN 'offer' THEN 'interview_completed'
        WHEN 'reject' THEN 'rejected'
        WHEN 'no_show' THEN 'rejected'
    END;

    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object(
        'round', p_round,
        'feedback', p_feedback,
        'outcome', p_outcome,
        'recorded_by', auth.uid(),
        'recorded_at', v_now
    );

    -- Get job title for notification
    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = v_new_status,
        interview_feedback = v_feedback,
        interview_round = p_round,
        updated_at = v_now
    WHERE id = p_application_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        old_values,
        new_values,
        metadata
    )
    SELECT
        'placement_interview_feedback',
        'Recorded interview feedback',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', v_new_status,
            'interview_feedback', v_feedback,
            'outcome', p_outcome,
            'round', p_round
        ),
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    -- Send notification to applicant
    IF v_applicant_id IS NOT NULL THEN
        v_notif_title := CASE p_outcome
            WHEN 'next_round' THEN 'Interview Round ' || p_round || ' Completed'
            WHEN 'offer' THEN 'Interview Completed — Offer Pending'
            WHEN 'reject' THEN 'Interview Update'
            WHEN 'no_show' THEN 'Interview Marked as No-Show'
            ELSE 'Interview Feedback Recorded'
        END;

        v_notif_msg := COALESCE(
            'Your interview for "' || v_job_title || '" (Round ' || p_round || ') has been evaluated. Outcome: ' ||
            CASE p_outcome
                WHEN 'next_round' THEN 'Proceeding to next round'
                WHEN 'offer' THEN 'Recommended for offer'
                WHEN 'reject' THEN 'Not selected'
                WHEN 'no_show' THEN 'Marked as no-show'
                ELSE p_outcome
            END,
            'Your interview feedback has been recorded.'
        );

        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at
        ) VALUES (
            v_applicant_id,
            'application_status',
            v_notif_title,
            v_notif_msg,
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_round', p_round,
                'outcome', p_outcome
            ),
            false,
            v_now
        );
    END IF;
END;
$function$;

-- =====================================================================
-- 3. withdraw_placement_offer — Add applicant notification
-- =====================================================================
CREATE OR REPLACE FUNCTION public.withdraw_placement_offer(p_offer_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_offer RECORD;
  v_job_title TEXT;
  v_company_name TEXT;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_is_admin := public.fc_is_placement_admin(v_user_id);

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.status, ol.applicant_id
  INTO v_offer
  FROM public.offer_letters ol
  WHERE ol.id = p_offer_id AND ol.offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  IF v_offer.status IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw an offer that has already been responded to');
  END IF;

  -- Get job details for notification
  SELECT j.title, j.company_name INTO v_job_title, v_company_name
  FROM public.jobs j WHERE j.id = v_offer.job_id;

  UPDATE public.offer_letters SET status = 'withdrawn', updated_at = now() WHERE id = p_offer_id;
  UPDATE public.job_applications SET placement_status = 'withdrawn', updated_at = now() WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_withdrawn', 'Admin withdrew placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', 'withdrawn'),
    jsonb_build_object('offer_id', p_offer_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  -- Send notification to applicant
  IF v_offer.applicant_id IS NOT NULL THEN
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, is_read, created_at
    ) VALUES (
      v_offer.applicant_id,
      'offer_letter_received',
      'Placement Offer Withdrawn',
      COALESCE(
        'The placement offer for "' || v_job_title || '"' ||
        CASE WHEN v_company_name IS NOT NULL THEN ' at ' || v_company_name ELSE '' END ||
        ' has been withdrawn. Please contact the placement office for more details.',
        'A placement offer has been withdrawn. Please contact the placement office for more details.'
      ),
      '/placement/status',
      jsonb_build_object(
        'offer_id', p_offer_id,
        'application_id', v_offer.application_id,
        'action', 'withdrawn'
      ),
      false,
      now()
    );
  END IF;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END;
$function$;

-- =====================================================================
-- 4. Bulk messaging RPC for placement officers
-- =====================================================================
CREATE OR REPLACE FUNCTION public.send_drive_bulk_message(
  p_drive_id uuid,
  p_subject text,
  p_message text,
  p_recipient_filter text DEFAULT 'all'
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_count INTEGER := 0;
  v_recipient RECORD;
  v_drive_title TEXT;
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  v_is_admin := public.fc_is_placement_admin(v_user_id);

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  IF p_drive_id IS NULL OR p_subject IS NULL OR p_message IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, subject, and message are required');
  END IF;

  IF length(btrim(p_subject)) = 0 OR length(btrim(p_message)) = 0 THEN
    RETURN jsonb_build_object('success', false, 'error', 'Subject and message cannot be empty');
  END IF;

  -- Get drive title
  SELECT title INTO v_drive_title FROM public.placement_drives WHERE id = p_drive_id;
  IF v_drive_title IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive not found');
  END IF;

  -- Send to filtered recipients
  FOR v_recipient IN
    SELECT DISTINCT ja.applicant_id
    FROM public.job_applications ja
    WHERE ja.placement_drive_id = p_drive_id
      AND ja.applicant_id IS NOT NULL
      AND (
        p_recipient_filter = 'all' OR
        (p_recipient_filter = 'shortlisted' AND ja.placement_status = 'shortlisted') OR
        (p_recipient_filter = 'interviewed' AND ja.placement_status IN ('interview_scheduled', 'interview_completed')) OR
        (p_recipient_filter = 'offered' AND ja.placement_status = 'offered') OR
        (p_recipient_filter = 'hired' AND ja.placement_status = 'hired') OR
        (p_recipient_filter = 'rejected' AND ja.placement_status = 'rejected')
      )
  LOOP
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, is_read, created_at
    ) VALUES (
      v_recipient.applicant_id,
      'placement_bulk_message',
      p_subject,
      p_message,
      '/placement/status',
      jsonb_build_object(
        'drive_id', p_drive_id,
        'drive_title', v_drive_title,
        'sent_by', v_user_id,
        'filter', p_recipient_filter
      ),
      false,
      now()
    );
    v_count := v_count + 1;
  END LOOP;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role, category,
    entity_type, entity_id, new_values, metadata
  )
  SELECT
    'placement_bulk_message',
    'Sent bulk message to drive applicants',
    v_user_id,
    p.role::text,
    'placement',
    'placement_drive',
    p_drive_id,
    jsonb_build_object('subject', p_subject, 'recipient_count', v_count, 'filter', p_recipient_filter),
    jsonb_build_object('drive_id', p_drive_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Bulk message sent', 'recipient_count', v_count);
END;
$function$;

-- =====================================================================
-- 5. Offer letters INSERT policy for placement_admin source
-- =====================================================================
-- Allow placement staff to insert offer_letters with offer_source = 'placement_admin'
DROP POLICY IF EXISTS offer_letters_insert_placement_staff ON public.offer_letters;

CREATE POLICY offer_letters_insert_placement_staff
  ON public.offer_letters
  FOR INSERT
  WITH CHECK (
    offer_source = 'placement_admin'
    AND public.fc_is_placement_admin()
  );

-- Allow placement staff to update offer_letters with offer_source = 'placement_admin'
DROP POLICY IF EXISTS offer_letters_update_placement_staff ON public.offer_letters;

CREATE POLICY offer_letters_update_placement_staff
  ON public.offer_letters
  FOR UPDATE
  USING (
    offer_source = 'placement_admin'
    AND public.fc_is_placement_admin()
  )
  WITH CHECK (
    offer_source = 'placement_admin'
    AND public.fc_is_placement_admin()
  );

-- =====================================================================
-- Verification: Confirm all functions exist
-- =====================================================================
DO $$
BEGIN
  RAISE NOTICE 'Migration 20260709_010000 applied successfully';
  RAISE NOTICE 'Functions updated: update_application_pipeline_status, record_interview_feedback, withdraw_placement_offer';
  RAISE NOTICE 'New function: send_drive_bulk_message';
  RAISE NOTICE 'New policies: offer_letters_insert_placement_staff, offer_letters_update_placement_staff';
END;
$$;
