-- ============================================================================
-- P0F2 Expansion: Placement Feature-Flag Enforcement — PROPOSAL
-- Date: 2026-06-24
-- Purpose:
--   Add backend feature-flag checks to ALL placement RPCs that are currently
--   gated only in the frontend. This closes direct-RPC bypass paths for:
--     - create_placement_offer
--     - schedule_interview
--     - record_interview_feedback
--     - withdraw_placement_offer
--     - respond_to_placement_offer
--     - update_application_pipeline_status
--     - get_drive_applicants
--     - get_eligible_students_for_drive
--     - get_placement_drive_summary
--     - check_student_eligibility
--
-- Safety rules:
--   - No table schema changes; only CREATE OR REPLACE FUNCTION.
--   - No data changes.
--   - Uses a reusable helper public.require_feature_flag(key).
--   - Each function is recreated with its original body plus an early flag check.
--   - Rollback: re-run the original baseline migration (or restore prior dumps)
--     to recreate the pre-enforcement versions.
--   - PROPOSAL ONLY — apply to staging/test DB after dry-run verification.
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- Helper: reusable feature-flag guard
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.require_feature_flag(p_key text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags
    WHERE key = p_key AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Feature % is not enabled', p_key;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.require_feature_flag(text) TO authenticated;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: schedule_interview
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."schedule_interview"("p_application_id" "uuid", "p_scheduled_at" timestamp with time zone, "p_round" integer DEFAULT 1, "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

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

    SELECT ja.placement_status INTO v_old_status
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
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
        'placement_interview_schedule',
        'Scheduled interview',
        auth.uid(),
        p.role::text,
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
        jsonb_build_object('application_id', p_application_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: record_interview_feedback
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."record_interview_feedback"("p_application_id" "uuid", "p_feedback" "text", "p_outcome" "text", "p_round" integer DEFAULT NULL::integer) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_current_round integer;
    v_new_status text;
    v_feedback jsonb;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN
        RAISE EXCEPTION 'Application ID and feedback are required';
    END IF;

    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN
        RAISE EXCEPTION 'Invalid interview outcome';
    END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback
    INTO v_old_status, v_current_round, v_feedback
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
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: withdraw_placement_offer
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."withdraw_placement_offer"("p_offer_id" "uuid") RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_offer RECORD;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT id, application_id, job_id, status INTO v_offer
  FROM public.offer_letters
  WHERE id = p_offer_id AND offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found');
  END IF;

  IF v_offer.status IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Cannot withdraw an offer that has already been responded to');
  END IF;

  UPDATE public.offer_letters SET status = 'withdrawn', updated_at = now() WHERE id = p_offer_id;
  UPDATE public.job_applications SET placement_status = 'withdrawn', updated_at = now() WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_withdrawn', 'Admin withdrew placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', 'withdrawn'),
    jsonb_build_object('offer_id', p_offer_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Offer withdrawn');
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: respond_to_placement_offer
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."respond_to_placement_offer"("p_offer_id" "uuid", "p_response" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_response NOT IN ('accepted', 'declined') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid response. Must be accepted or declined');
  END IF;

  SELECT ol.id, ol.application_id, ol.job_id, ol.applicant_id, ol.status, ol.offer_source
  INTO v_offer
  FROM public.offer_letters ol
  WHERE ol.id = p_offer_id
    AND ol.applicant_id = v_user_id
    AND ol.offer_source = 'placement_admin';

  IF v_offer.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer not found or not authorized');
  END IF;

  IF v_offer.status NOT IN ('sent', 'viewed') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Offer has already been responded to or expired');
  END IF;

  v_new_offer_status := p_response;
  v_new_app_status := CASE
    WHEN p_response = 'accepted' THEN 'hired'
    WHEN p_response = 'declined' THEN 'rejected'
    ELSE v_offer.status
  END;

  UPDATE public.offer_letters
  SET status = v_new_offer_status,
      responded_at = now(),
      response_notes = p_notes,
      updated_at = now()
  WHERE id = p_offer_id;

  UPDATE public.job_applications
  SET placement_status = v_new_app_status,
      updated_at = now()
  WHERE id = v_offer.application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_responded', 'Student responded to placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', v_new_offer_status, 'response', p_response),
    jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: update_application_pipeline_status
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."update_application_pipeline_status"("p_application_id" "uuid", "p_new_status" "text", "p_notes" "text" DEFAULT NULL::"text") RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_allowed boolean := false;
    v_shortlisted_at timestamp with time zone := NULL;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    IF p_application_id IS NULL THEN
        RAISE EXCEPTION 'Application ID is required';
    END IF;

    SELECT ja.placement_status INTO v_old_status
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
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: get_drive_applicants
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."get_drive_applicants"("p_drive_id" "uuid") RETURNS TABLE("application_id" "uuid", "job_id" "uuid", "job_title" "text", "applicant_id" "uuid", "applicant_email" "text", "applicant_name" "text", "applicant_department" "text", "applicant_batch" "text", "cgpa" numeric, "backlog_status" "text", "placement_status" "text", "placement_notes" "text", "shortlisted_at" timestamp with time zone, "interview_scheduled_at" timestamp with time zone, "interview_round" integer, "interview_feedback" "jsonb", "is_eligible" boolean, "created_at" timestamp with time zone)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        metadata
    )
    SELECT
        'placement_drive_applicants_view',
        'Viewed drive applicants',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        ja.id AS application_id,
        j.id AS job_id,
        j.title AS job_title,
        p.id AS applicant_id,
        p.email AS applicant_email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS applicant_name,
        p.department AS applicant_department,
        p.batch AS applicant_batch,
        spp.cgpa,
        spp.backlog_status,
        ja.placement_status,
        ja.placement_notes,
        ja.shortlisted_at,
        ja.interview_scheduled_at,
        ja.interview_round,
        ja.interview_feedback,
        public.check_student_eligibility_for_profile(p.id, pd.id, j.id) AS is_eligible,
        ja.created_at
    FROM public.placement_drives pd
    JOIN public.jobs j ON j.placement_drive_id = pd.id
    JOIN public.job_applications ja ON ja.job_id = j.id
    JOIN public.profiles p ON p.id = ja.applicant_id
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE pd.id = p_drive_id
      AND pd.is_deleted = false
    ORDER BY ja.created_at DESC;
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: get_eligible_students_for_drive
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."get_eligible_students_for_drive"("p_drive_id" "uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS TABLE("profile_id" "uuid", "email" "text", "full_name" "text", "department" "text", "batch" "text", "cgpa" numeric, "backlog_status" "text", "is_eligible" boolean)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_is_admin boolean;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    SELECT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        metadata
    )
    SELECT
        'placement_eligibility_preview',
        'Previewed eligible students',
        auth.uid(),
        p.role::text,
        'placement',
        'placement_drive',
        p_drive_id,
        jsonb_build_object('drive_id', p_drive_id, 'job_id', p_job_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();

    RETURN QUERY
    SELECT
        p.id AS profile_id,
        p.email,
        COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
        p.department,
        p.batch,
        spp.cgpa,
        spp.backlog_status,
        public.check_student_eligibility_for_profile(p.id, p_drive_id, p_job_id) AS is_eligible
    FROM public.profiles p
    LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
    WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
    ORDER BY p.email;
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: get_placement_drive_summary
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."get_placement_drive_summary"("p_placement_drive_id" "uuid") RETURNS TABLE("total_jobs" bigint, "total_applications" bigint, "total_shortlisted" bigint, "total_offers" bigint, "total_hired" bigint)
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    IF NOT EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
          AND p.approval_status = 'approved'::profile_approval_status
          AND COALESCE(p.is_deleted, false) = false
    ) THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'shortlisted'::text)::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'offer'::text)::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_stage = 'hired'::text)::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: check_student_eligibility
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."check_student_eligibility"("p_placement_drive_id" "uuid" DEFAULT NULL::"uuid", "p_job_id" "uuid" DEFAULT NULL::"uuid") RETURNS boolean
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_user_role text;
    v_user_status text;
    v_profile_id uuid;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    IF auth.uid() IS NULL THEN
        RETURN false;
    END IF;

    SELECT id, role::text, approval_status
    INTO v_profile_id, v_user_role, v_user_status
    FROM public.profiles
    WHERE id = auth.uid();

    IF COALESCE(v_user_role, '') NOT IN ('student', 'alumni') OR v_user_status != 'approved'::profile_approval_status THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = v_profile_id;

    IF NOT EXISTS (
        SELECT 1 FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    ) THEN
        RETURN true;
    END IF;

    FOR v_rule IN
        SELECT *
        FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    LOOP
        IF v_rule.min_cgpa IS NOT NULL AND (v_profile.cgpa IS NULL OR v_profile.cgpa < v_rule.min_cgpa) THEN
            RETURN false;
        END IF;
        IF v_rule.max_backlogs IS NOT NULL THEN
            IF v_profile.backlog_status = 'active' AND v_rule.max_backlogs < 1 THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_departments <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.department = ANY (v_rule.eligible_departments)
            ) THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_batches <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = v_profile_id
                  AND p.batch = ANY (v_rule.eligible_batches)
            ) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;

    RETURN true;
END $$;

-- ---------------------------------------------------------------------------
-- Placement feature-flag enforcement: create_placement_offer
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION "public"."create_placement_offer"("p_application_id" "uuid", "p_file_path" "text" DEFAULT NULL::"text", "p_file_name" "text" DEFAULT NULL::"text", "p_notes" "text" DEFAULT NULL::"text", "p_ctc" numeric DEFAULT NULL::numeric, "p_role" "text" DEFAULT NULL::"text", "p_location" "text" DEFAULT NULL::"text", "p_joining_date" "date" DEFAULT NULL::"date", "p_expires_at" timestamp with time zone DEFAULT NULL::timestamp with time zone) RETURNS "jsonb"
    LANGUAGE "plpgsql"
    SET "search_path" TO 'public', 'pg_temp'
    AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.profiles p
    WHERE p.id = v_user_id
      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT ja.job_id, ja.applicant_id, ja.placement_drive_id
  INTO v_job_id, v_applicant_id, v_drive_id
  FROM public.job_applications ja
  WHERE ja.id = p_application_id;

  IF v_job_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  IF v_drive_id IS NULL THEN
    SELECT j.placement_drive_id INTO v_drive_id
    FROM public.jobs j WHERE j.id = v_job_id;
  END IF;

  IF v_drive_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application is not linked to a placement drive');
  END IF;

  SELECT COALESCE(j.posted_by, j.created_by) INTO v_employer_id
  FROM public.jobs j WHERE j.id = v_job_id;

  INSERT INTO public.offer_letters (
    job_id, application_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at, offer_source, ctc, role, location, joining_date
  ) VALUES (
    v_job_id, p_application_id, v_employer_id, v_applicant_id, COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'), p_notes, 'sent', now(), p_expires_at, 'placement_admin', p_ctc, p_role, p_location, p_joining_date
  ) RETURNING id INTO v_offer_id;

  UPDATE public.job_applications SET placement_status = 'offered', offered_at = now(), updated_at = now() WHERE id = p_application_id;

  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, new_values, metadata)
  SELECT 'placement_offer_created', 'Created placement offer', v_user_id, p.role::text, 'placement', 'job_application', p_application_id, jsonb_build_object('offer_id', v_offer_id, 'status', 'sent'), jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'drive_id', v_drive_id, 'ctc', p_ctc, 'role', p_role)
  FROM public.profiles p WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END $$;


COMMIT;
