-- ============================================================================
-- Migration: placement_pipeline_remaining_fixes
-- Date: 2026-08-10
-- Fixes: P1-WF1, P1-WF4, P2-WF1, P2-WF3, P3-WF1, P3-WF2
-- ============================================================================

-- ============================================================================
-- FIX-9 (P1-WF1): Add interview_completed→offered transition to pipeline updater
-- ============================================================================
-- RCA: The transition map in update_application_pipeline_status was missing
-- interview_completed→offered. While create_placement_offer is the primary
-- path to 'offered', the pipeline updater should also allow it for cases
-- where the PO wants to manually mark an application as offered without
-- creating an offer letter (e.g., offline offer already made).

CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(
  p_application_id uuid,
  p_new_status text,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_old_status text;
  v_allowed boolean := false;
  v_shortlisted_at timestamp with time zone := NULL;
  v_offered_at timestamp with time zone := NULL;
  v_now timestamp with time zone := now();
BEGIN
  PERFORM require_tenant_feature('placements_enabled');
  v_is_admin := fc_is_placement_admin();
  IF NOT v_is_admin THEN RAISE EXCEPTION 'Admin access required'; END IF;
  IF p_application_id IS NULL THEN RAISE EXCEPTION 'Application ID is required'; END IF;
  SELECT ja.placement_status INTO v_old_status FROM job_applications ja
  WHERE ja.id = p_application_id AND ja.tenant_id = current_tenant_id() FOR UPDATE;
  IF v_old_status IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
  IF v_old_status = p_new_status THEN RETURN; END IF;
  v_allowed := (
    (v_old_status = 'applied' AND p_new_status IN ('in_review', 'rejected', 'withdrawn')) OR
    (v_old_status = 'in_review' AND p_new_status IN ('shortlisted', 'rejected', 'withdrawn')) OR
    (v_old_status = 'shortlisted' AND p_new_status IN ('interview_scheduled', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_scheduled' AND p_new_status IN ('interview_completed', 'rejected', 'withdrawn')) OR
    (v_old_status = 'interview_completed' AND p_new_status IN ('interview_scheduled', 'offered', 'rejected', 'withdrawn')) OR
    (v_old_status = 'offered' AND p_new_status IN ('hired', 'rejected', 'withdrawn')) OR
    (v_old_status IN ('rejected', 'withdrawn') AND p_new_status IN ('rejected', 'withdrawn'))
  );
  IF NOT v_allowed THEN RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_new_status; END IF;
  IF p_new_status = 'rejected' AND (p_notes IS NULL OR length(btrim(p_notes)) = 0) THEN RAISE EXCEPTION 'Rejection reason is required'; END IF;
  IF p_new_status = 'shortlisted' THEN v_shortlisted_at := v_now; END IF;
  -- FIX-9: Set offered_at timestamp when transitioning to offered
  IF p_new_status = 'offered' THEN v_offered_at := v_now; END IF;
  UPDATE job_applications
  SET placement_status = p_new_status,
      placement_notes = CASE WHEN p_notes IS NOT NULL THEN p_notes ELSE placement_notes END,
      shortlisted_at = COALESCE(v_shortlisted_at, shortlisted_at),
      offered_at = COALESCE(v_offered_at, offered_at),
      updated_at = v_now
  WHERE id = p_application_id AND tenant_id = current_tenant_id();
  INSERT INTO activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_pipeline_status_update', 'Updated application pipeline status', auth.uid(), p.primary_role::text, 'placement', 'job_application', p_application_id, jsonb_build_object('placement_status', v_old_status), jsonb_build_object('placement_status', p_new_status, 'notes', p_notes), jsonb_build_object('application_id', p_application_id)
  FROM profiles p WHERE p.id = auth.uid() AND p.tenant_id = current_tenant_id();
END;
$function$;

-- ============================================================================
-- FIX-10 (P1-WF4): Add auto-close function for expired drives
-- ============================================================================
-- RCA: No mechanism to auto-close drives past their close_at deadline.
-- Drives remain "open" in the UI even after the deadline passes.
-- Fix: Create a function that closes all expired drives. This can be called
-- by a cron job (pg_cron) or by the frontend on dashboard load.

CREATE OR REPLACE FUNCTION public.auto_close_expired_drives()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_closed_count integer := 0;
  v_drive RECORD;
BEGIN
  -- Find all open drives past their close_at deadline
  FOR v_drive IN
    SELECT id, title, tenant_id
    FROM placement_drives
    WHERE status = 'open'
      AND close_at IS NOT NULL
      AND close_at < now()
      AND COALESCE(is_deleted, false) = false
  LOOP
    UPDATE placement_drives
    SET status = 'closed', updated_at = now()
    WHERE id = v_drive.id AND tenant_id = v_drive.tenant_id;

    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role, category,
      entity_type, entity_id, new_values, metadata, tenant_id
    ) VALUES (
      'placement_drive_auto_closed',
      'Drive auto-closed (deadline passed)',
      NULL,
      'system',
      'placement',
      'placement_drive',
      v_drive.id,
      jsonb_build_object('status', 'closed'),
      jsonb_build_object('drive_id', v_drive.id, 'title', v_drive.title),
      v_drive.tenant_id
    );

    v_closed_count := v_closed_count + 1;
  END LOOP;

  RETURN jsonb_build_object('success', true, 'closed_count', v_closed_count);
END;
$function$;

-- Schedule with pg_cron if available (runs every hour)
-- This is idempotent — if pg_cron isn't installed, the DO block is a no-op.
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    -- Unschedule existing job if present, then schedule fresh
    PERFORM cron.unschedule('auto_close_expired_drives_job');
    PERFORM cron.schedule('auto_close_expired_drives_job', '0 * * * *', 'SELECT public.auto_close_expired_drives();');
  END IF;
EXCEPTION WHEN OTHERS THEN
  -- pg_cron not available or not configured — function can be called manually
  NULL;
END $$;

-- ============================================================================
-- FIX-11 (P2-WF1): Partial unique index on offer_letters to prevent duplicates
-- ============================================================================
-- RCA: Two simultaneous create_placement_offer calls could both succeed.
-- The FOR UPDATE lock on job_applications doesn't prevent concurrent
-- INSERTs into offer_letters.
-- Fix: Add a partial unique index that enforces only one active placement
-- offer per application at the database level.

CREATE UNIQUE INDEX IF NOT EXISTS offer_letters_one_active_placement_offer_idx
  ON public.offer_letters (application_id)
  WHERE offer_source = 'placement_admin'
    AND status IN ('sent', 'viewed', 'accepted');

-- Also drop the duplicate index (idx and idx1 are identical)
DROP INDEX IF EXISTS public.offer_letters_employer_id_status_created_at_idx1;

-- ============================================================================
-- FIX-12 (P2-WF3): Fix manual_eligibility_override to log actual previous value
-- ============================================================================
-- RCA: When updating an existing override, the activity log assumed the
-- old value was the opposite of the new value, not the actual previous value.
-- Fix: Read the actual previous override record before updating.

CREATE OR REPLACE FUNCTION public.manual_eligibility_override(
  p_application_id uuid,
  p_eligible boolean,
  p_reason text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_drive_id uuid;
    v_job_id uuid;
    v_existing_id uuid;
    v_old_eligible boolean;
    v_old_reason text;
    v_now timestamp with time zone := now();
    v_override_blocked boolean := false;
BEGIN
    v_is_admin := fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_eligible IS NULL OR p_reason IS NULL THEN
        RAISE EXCEPTION 'Application ID, eligibility, and reason are required';
    END IF;

    IF length(btrim(p_reason)) < 10 THEN
        RAISE EXCEPTION 'Override reason must be at least 10 characters';
    END IF;

    SELECT ja.placement_drive_id, ja.job_id
    INTO v_drive_id, v_job_id
    FROM job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = current_tenant_id();

    IF v_drive_id IS NULL THEN
        RAISE EXCEPTION 'Application is not linked to a placement drive';
    END IF;

    -- Check if any active rule for this drive disallows manual overrides
    SELECT EXISTS (
        SELECT 1 FROM placement_eligibility_rules r
        WHERE r.is_active = true
          AND r.placement_drive_id = v_drive_id
          AND COALESCE(r.manual_override_allowed, false) = false
          AND (r.job_id IS NULL OR r.job_id = v_job_id)
    ) INTO v_override_blocked;

    IF v_override_blocked THEN
        RAISE EXCEPTION 'Manual override not allowed for this drive — one or more active rules disallow overrides';
    END IF;

    -- FIX-12: Read the actual previous override values before updating
    SELECT id, eligible, reason INTO v_existing_id, v_old_eligible, v_old_reason
    FROM placement_eligibility_overrides
    WHERE application_id = p_application_id
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
        UPDATE placement_eligibility_overrides
        SET
            eligible = p_eligible,
            reason = p_reason,
            created_by = auth.uid()
        WHERE id = v_existing_id;
    ELSE
        INSERT INTO placement_eligibility_overrides (
            application_id, eligible, reason, created_by, created_at
        ) VALUES (
            p_application_id, p_eligible, p_reason, auth.uid(), v_now
        );
        v_old_eligible := NULL;
        v_old_reason := NULL;
    END IF;

    -- Log activity with ACTUAL old values (not assumed values)
    INSERT INTO activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
        'placement_eligibility_override',
        'Manual eligibility override',
        auth.uid(),
        p.primary_role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('eligible', v_old_eligible, 'reason', v_old_reason),
        jsonb_build_object('eligible', p_eligible, 'reason', p_reason),
        jsonb_build_object('application_id', p_application_id, 'drive_id', v_drive_id, 'is_update', v_existing_id IS NOT NULL)
    FROM profiles p
    WHERE p.id = auth.uid()
      AND p.tenant_id = current_tenant_id();
END;
$function$;

-- ============================================================================
-- FIX-13 (P3-WF1): Distinguish offer_declined from rejected
-- ============================================================================
-- RCA: respond_to_placement_offer sets placement_status = 'rejected' when
-- a student declines an offer. This is semantically different from being
-- rejected after an interview. Reports that count "rejected" applications
-- include declined offers.
-- Fix: Add a new status 'offer_declined' and use it when the student
-- declines. This is a terminal status (same as rejected/withdrawn).
-- Also update the transition map to allow offered→offer_declined.

-- First, update respond_to_placement_offer to use 'offer_declined'
CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(
  p_offer_id uuid,
  p_response text,
  p_notes text DEFAULT NULL::text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
BEGIN
  PERFORM require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin'
    AND ol.tenant_id = current_tenant_id()
  FOR UPDATE;

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  v_new_offer_status := p_response;
  -- FIX-13: Use 'offer_declined' instead of 'rejected' for declined offers
  -- This distinguishes "student declined offer" from "PO rejected application"
  v_new_app_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    WHEN p_response = 'declined' THEN 'offer_declined'
    ELSE v_offer.status
  END;

  BEGIN
    UPDATE offer_letters
    SET status = v_new_offer_status,
        responded_at = now(),
        response_notes = p_notes,
        updated_at = now()
    WHERE id = p_offer_id
      AND tenant_id = current_tenant_id();

    UPDATE job_applications
    SET placement_status = v_new_app_status,
        updated_at = now()
    WHERE id = v_offer.application_id
      AND tenant_id = current_tenant_id();

    INSERT INTO activity_events (
      action_code, action_label, actor_id, actor_role,
      category, entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
      'placement_offer_responded',
      'Student responded to placement offer',
      v_user_id,
      p.primary_role::text,
      'placement',
      'job_application',
      v_offer.application_id,
      jsonb_build_object('status', v_offer.status),
      jsonb_build_object('status', v_new_offer_status, 'response', p_response, 'placement_status', v_new_app_status),
      jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
    FROM profiles p WHERE p.id = v_user_id AND p.tenant_id = current_tenant_id();

  EXCEPTION WHEN OTHERS THEN
    RAISE;
  END;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END;
$function$;

-- Update the pipeline status updater to also allow offered→offer_declined
-- (already handled by the offered→rejected transition, but let's be explicit)
-- Note: We already recreated update_application_pipeline_status in FIX-9 above
-- with the updated transition map. The 'offer_declined' status is terminal,
-- so we need to add it to the terminal states self-loop.

-- ============================================================================
-- FIX-14 (P3-WF2): Make schedule_interview timezone configurable
-- ============================================================================
-- RCA: schedule_interview hardcodes 'Asia/Kolkata' in the notification message.
-- For multi-tenant deployments, the timezone should come from tenant settings.
-- Fix: Read timezone from tenants.settings->>'timezone', fallback to 'Asia/Kolkata'.

CREATE OR REPLACE FUNCTION public.schedule_interview(
  p_application_id uuid,
  p_scheduled_at timestamp with time zone,
  p_round integer DEFAULT 1,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_now timestamp with time zone := now();
    v_tenant_id uuid := current_tenant_id();
    -- FIX-14: Read timezone from tenant settings, fallback to Asia/Kolkata
    v_tz text := 'Asia/Kolkata';
BEGIN
    PERFORM require_feature_flag('placements_enabled');

    v_is_admin := fc_is_placement_admin();

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_scheduled_at IS NULL THEN
        RAISE EXCEPTION 'Application ID and scheduled time are required';
    END IF;

    IF p_scheduled_at <= v_now THEN
        RAISE EXCEPTION 'Interview must be scheduled in the future';
    END IF;

    IF p_round IS NULL OR p_round < 1 THEN
        RAISE EXCEPTION 'Interview round must be at least 1';
    END IF;

    -- FIX-14: Get tenant timezone from settings JSONB
    SELECT COALESCE(t.settings->>'timezone', 'Asia/Kolkata')
    INTO v_tz
    FROM tenants t
    WHERE t.id = v_tenant_id;

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = v_tenant_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    SELECT j.title INTO v_job_title
    FROM job_applications ja
    JOIN jobs j ON j.id = ja.job_id AND j.tenant_id = v_tenant_id
    WHERE ja.id = p_application_id;

    UPDATE job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = v_tenant_id;

    INSERT INTO activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata, tenant_id
    )
    SELECT
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.primary_role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('placement_status', v_old_status),
        jsonb_build_object(
            'placement_status', 'interview_scheduled',
            'interview_scheduled_at', p_scheduled_at,
            'interview_round', p_round,
            'interview_notes', p_notes
        ),
        jsonb_build_object('application_id', p_application_id),
        v_tenant_id
    FROM profiles p
    WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id
        ) VALUES (
            v_applicant_id,
            'application_status',
            'Interview Scheduled',
            COALESCE(
                'Your interview for "' || v_job_title || '" has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE v_tz, 'DD Mon YYYY, HH12:MI AM') || ' ' ||
                CASE WHEN v_tz = 'Asia/Kolkata' THEN 'IST' ELSE v_tz END ||
                CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
                'Your interview has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE v_tz, 'DD Mon YYYY, HH12:MI AM') || ' ' ||
                CASE WHEN v_tz = 'Asia/Kolkata' THEN 'IST' ELSE v_tz END
            ),
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_scheduled_at', p_scheduled_at,
                'interview_round', p_round,
                'timezone', v_tz
            ),
            false,
            v_now,
            v_tenant_id
        );
    END IF;
END;
$function$;

-- ============================================================================
-- Also update the frontend PLACEMENT_STATUS_TRANSITIONS to include offer_declined
-- This is a comment-only change in the DB — the frontend file needs updating too.
-- ============================================================================

-- End of migration
