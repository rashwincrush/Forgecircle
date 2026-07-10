-- ============================================================================
-- P0: Placement Officer Complete Fixes
-- Date: 2026-07-08
-- Purpose:
--   Fix all P0/P1 gaps identified in the 360° stakeholder satisfaction audit:
--     1. jobs UPDATE RLS for placement_officer (link/unlink jobs to drives)
--     2. alumni_referrals SELECT RLS for placement_officer (referral impact)
--     3. company_team_members SELECT RLS for placement_officer
--     4. 5 report RPCs to include placement_officer
--     5. Notifications in schedule_interview, create_placement_offer, respond_to_placement_offer
--     6. Referral conversion notification triggers on alumni_referrals
--     7. get_applications_for_job_v2 to include placement_status for employer sync
--
-- Safety:
--   - All RLS policies are scoped to placement_officer role only
--   - All RPC guards use fc_is_placement_admin() (admin + super_admin + placement_officer)
--   - Notifications use existing notification types from chk_notifications_type constraint
--   - No schema changes, no data changes outside function bodies
--   - Idempotent: uses CREATE OR REPLACE and DROP POLICY IF EXISTS
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. RLS: jobs UPDATE for placement_officer (P0-1)
--    Allows placement_officer to update placement_drive_id, placement_visibility,
--    placement_status columns on jobs (for link/unlink jobs to drives)
-- ============================================================================

DROP POLICY IF EXISTS "jobs_update_placement_staff" ON public.jobs;
CREATE POLICY "jobs_update_placement_staff" ON public.jobs
  FOR UPDATE TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  )
  WITH CHECK (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  );

-- ============================================================================
-- 2. RLS: alumni_referrals SELECT for placement_officer (P0-2)
--    Allows placement_officer to view all alumni referrals (for referral impact)
-- ============================================================================

DROP POLICY IF EXISTS "alumni_referrals_placement_staff_select" ON public.alumni_referrals;
CREATE POLICY "alumni_referrals_placement_staff_select" ON public.alumni_referrals
  FOR SELECT TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  );

-- ============================================================================
-- 3. RLS: company_team_members SELECT for placement_officer (P0-3)
--    Allows placement_officer to view team members for any company
--    (needed for company CRM detail page)
-- ============================================================================

DROP POLICY IF EXISTS "team_members_placement_staff_view" ON public.company_team_members;
CREATE POLICY "team_members_placement_staff_view" ON public.company_team_members
  FOR SELECT TO authenticated
  USING (
    public.fc_is_placement_officer()
    AND COALESCE(
      (SELECT p.approval_status FROM public.profiles p WHERE p.id = auth.uid()),
      'pending'
    ) = 'approved'
  );

-- ============================================================================
-- 4. RPC: Fix 5 report RPCs to use fc_is_placement_admin() (P0-4)
--    get_department_placement_report, get_batch_placement_report,
--    get_company_hiring_report, get_unplaced_students, manual_eligibility_override
-- ============================================================================

-- get_batch_placement_report
CREATE OR REPLACE FUNCTION public.get_batch_placement_report(p_drive_id UUID)
RETURNS TABLE(batch TEXT, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint)
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT public.fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.batch, 'Unknown') AS batch,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.batch
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- get_company_hiring_report
CREATE OR REPLACE FUNCTION public.get_company_hiring_report(p_drive_id UUID)
RETURNS TABLE(company_name TEXT, total_jobs bigint, total_applications bigint, total_offered bigint, total_hired bigint)
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT public.fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(j.company_name, 'Unknown') AS company_name,
    COUNT(DISTINCT j.id) AS total_jobs,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.jobs j
  LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    AND ja.placement_drive_id = p_drive_id
  WHERE j.placement_drive_id = p_drive_id
  GROUP BY j.company_name
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- get_department_placement_report
CREATE OR REPLACE FUNCTION public.get_department_placement_report(p_drive_id UUID)
RETURNS TABLE(department TEXT, total_applications bigint, total_shortlisted bigint, total_offered bigint, total_hired bigint)
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT public.fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(p.department, 'Unknown') AS department,
    COUNT(DISTINCT ja.id) AS total_applications,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted') AS total_shortlisted,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered') AS total_offered,
    COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired') AS total_hired
  FROM public.profiles p
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text, 'alumni'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
  GROUP BY p.department
  ORDER BY total_hired DESC, total_offered DESC, total_applications DESC;
END;
$$;

-- get_unplaced_students
CREATE OR REPLACE FUNCTION public.get_unplaced_students(p_drive_id UUID)
RETURNS TABLE(profile_id UUID, full_name TEXT, email TEXT, department TEXT, batch TEXT, cgpa NUMERIC)
LANGUAGE plpgsql
SET search_path = public, pg_temp
AS $$
BEGIN
  IF NOT public.fc_is_placement_admin() THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    p.id AS profile_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name, p.email) AS full_name,
    p.email,
    p.department,
    p.batch,
    spp.cgpa
  FROM public.profiles p
  LEFT JOIN public.student_placement_profiles spp ON spp.profile_id = p.id
  LEFT JOIN public.job_applications ja ON ja.applicant_id = p.id
    AND ja.placement_drive_id = p_drive_id
  WHERE p.role = ANY (ARRAY['student'::text]::app_role_enum[])
    AND p.approval_status = 'approved'::profile_approval_status
    AND COALESCE(p.is_deleted, false) = false
    AND ja.id IS NULL
  ORDER BY p.department, p.batch, p.full_name;
END;
$$;

-- manual_eligibility_override
CREATE OR REPLACE FUNCTION public.manual_eligibility_override(
  p_application_id UUID,
  p_eligible BOOLEAN,
  p_reason TEXT
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
    v_drive_id uuid;
    v_job_id uuid;
    v_override_allowed boolean;
    v_override_id uuid;
    v_now timestamp with time zone := now();
BEGIN
    v_is_admin := public.fc_is_placement_admin();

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
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_drive_id IS NULL THEN
        RAISE EXCEPTION 'Application is not linked to a placement drive';
    END IF;

    -- Insert or update override
    INSERT INTO public.placement_eligibility_overrides (
        placement_drive_id, job_id, application_id, is_eligible, override_reason, overridden_by, created_at
    ) VALUES (
        v_drive_id, v_job_id, p_application_id, p_eligible, p_reason, auth.uid(), v_now
    )
    ON CONFLICT (placement_drive_id, application_id)
    DO UPDATE SET
        is_eligible = EXCLUDED.is_eligible,
        override_reason = EXCLUDED.override_reason,
        overridden_by = EXCLUDED.overridden_by,
        updated_at = v_now;

    -- Log activity
    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata
    )
    SELECT
        'placement_eligibility_override',
        'Manual eligibility override',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object('eligible', NOT p_eligible),
        jsonb_build_object('eligible', p_eligible, 'reason', p_reason),
        jsonb_build_object('application_id', p_application_id, 'drive_id', v_drive_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END;
$$;

-- ============================================================================
-- 5. Notifications: schedule_interview (P0-8)
--    Override to add notification to student when interview is scheduled
-- ============================================================================

CREATE OR REPLACE FUNCTION public.schedule_interview(
  p_application_id UUID,
  p_scheduled_at TIMESTAMPTZ,
  p_round INTEGER DEFAULT 1,
  p_notes TEXT DEFAULT NULL
) RETURNS void
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_applicant_id uuid;
    v_job_title text;
    v_now timestamp with time zone := now();
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    v_is_admin := public.fc_is_placement_admin();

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

    SELECT ja.placement_status, ja.applicant_id
    INTO v_old_status, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id;

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    -- Get job title for notification message
    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id;

    -- Log activity
    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata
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

    -- Send notification to student (P0-8 fix)
    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at
        ) VALUES (
            v_applicant_id,
            'application_status',
            'Interview Scheduled',
            COALESCE(
                'Your interview for "' || v_job_title || '" has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST' ||
                CASE WHEN p_notes IS NOT NULL AND btrim(p_notes) <> '' THEN '. Notes: ' || p_notes ELSE '' END,
                'Your interview has been scheduled for ' ||
                to_char(p_scheduled_at AT TIME ZONE 'Asia/Kolkata', 'DD Mon YYYY, HH12:MI AM') || ' IST'
            ),
            '/placement/status',
            jsonb_build_object(
                'application_id', p_application_id,
                'interview_scheduled_at', p_scheduled_at,
                'interview_round', p_round
            ),
            false,
            v_now
        );
    END IF;
END;
$$;

-- ============================================================================
-- 6. Notifications: create_placement_offer (P0-9)
--    Override to add notification to student when offer is created
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_placement_offer(
  p_application_id UUID,
  p_file_path TEXT DEFAULT NULL,
  p_file_name TEXT DEFAULT NULL,
  p_notes TEXT DEFAULT NULL,
  p_ctc NUMERIC DEFAULT NULL,
  p_role TEXT DEFAULT NULL,
  p_location TEXT DEFAULT NULL,
  p_joining_date DATE DEFAULT NULL,
  p_expires_at TIMESTAMPTZ DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_is_admin BOOLEAN;
  v_job_id UUID;
  v_applicant_id UUID;
  v_drive_id UUID;
  v_employer_id UUID;
  v_offer_id UUID;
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

  SELECT COALESCE(j.posted_by, j.created_by), j.title, j.company_name
  INTO v_employer_id, v_job_title, v_company_name
  FROM public.jobs j WHERE j.id = v_job_id;

  INSERT INTO public.offer_letters (
    job_id, application_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at, offer_source, ctc, role, location, joining_date
  ) VALUES (
    v_job_id, p_application_id, v_employer_id, v_applicant_id, COALESCE(p_file_path, ''), COALESCE(p_file_name, 'Placement Offer'), p_notes, 'sent', now(), p_expires_at, 'placement_admin', p_ctc, p_role, p_location, p_joining_date
  ) RETURNING id INTO v_offer_id;

  UPDATE public.job_applications SET placement_status = 'offered', offered_at = now(), updated_at = now() WHERE id = p_application_id;

  -- Log activity
  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, new_values, metadata)
  SELECT 'placement_offer_created', 'Created placement offer', v_user_id, p.role::text, 'placement', 'job_application', p_application_id,
    jsonb_build_object('offer_id', v_offer_id, 'status', 'offered'),
    jsonb_build_object('offer_id', v_offer_id, 'job_id', v_job_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  -- Send notification to student (P0-9 fix)
  IF v_applicant_id IS NOT NULL THEN
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, is_read, created_at
    ) VALUES (
      v_applicant_id,
      'offer_letter_received',
      'Placement Offer Received',
      COALESCE(
        'You have received a placement offer for "' || v_job_title || '"' ||
        CASE WHEN v_company_name IS NOT NULL THEN ' at ' || v_company_name ELSE '' END ||
        CASE WHEN p_ctc IS NOT NULL THEN '. CTC: ' || p_ctc::text ELSE '' END ||
        CASE WHEN p_role IS NOT NULL THEN '. Role: ' || p_role ELSE '' END,
        'You have received a placement offer. Please check your placement status page.'
      ),
      '/placement/status',
      jsonb_build_object(
        'offer_id', v_offer_id,
        'application_id', p_application_id,
        'job_id', v_job_id,
        'ctc', p_ctc,
        'role', p_role
      ),
      false,
      now()
    );
  END IF;

  RETURN jsonb_build_object('success', true, 'offer_id', v_offer_id);
END;
$$;

-- ============================================================================
-- 7. Notifications: respond_to_placement_offer (P0-10)
--    Override to add notification to placement officers when student responds
-- ============================================================================

CREATE OR REPLACE FUNCTION public.respond_to_placement_offer(
  p_offer_id UUID,
  p_response TEXT,
  p_notes TEXT DEFAULT NULL
) RETURNS JSONB
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_offer RECORD;
  v_new_offer_status TEXT;
  v_new_app_status TEXT;
  v_job_title TEXT;
  v_po_record RECORD;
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

  -- Get job title for notification
  SELECT j.title INTO v_job_title
  FROM public.jobs j WHERE j.id = v_offer.job_id;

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

  -- Log activity
  INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata)
  SELECT 'placement_offer_responded', 'Student responded to placement offer', v_user_id, p.role::text, 'placement', 'job_application', v_offer.application_id,
    jsonb_build_object('status', v_offer.status), jsonb_build_object('status', v_new_offer_status, 'response', p_response),
    jsonb_build_object('offer_id', p_offer_id, 'job_id', v_offer.job_id)
  FROM public.profiles p WHERE p.id = v_user_id;

  -- Send notification to all placement officers (P0-10 fix)
  FOR v_po_record IN
    SELECT p.id, p.full_name
    FROM public.profiles p
    WHERE p.role = 'placement_officer'
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
  LOOP
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, is_read, created_at
    ) VALUES (
      v_po_record.id,
      'job_offer_response',
      'Student ' || p_response || ' offer',
      COALESCE(
        'A student has ' || p_response || ' the placement offer for "' || v_job_title || '"',
        'A student has ' || p_response || ' a placement offer'
      ),
      '/admin/placement-drives',
      jsonb_build_object(
        'offer_id', p_offer_id,
        'application_id', v_offer.application_id,
        'student_id', v_user_id,
        'response', p_response
      ),
      false,
      now()
    );
  END LOOP;

  -- Also notify admins
  FOR v_po_record IN
    SELECT p.id
    FROM public.profiles p
    WHERE p.role IN ('admin', 'super_admin')
      AND p.approval_status = 'approved'
      AND COALESCE(p.is_deleted, false) = false
  LOOP
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, is_read, created_at
    ) VALUES (
      v_po_record.id,
      'job_offer_response',
      'Student ' || p_response || ' offer',
      COALESCE(
        'A student has ' || p_response || ' the placement offer for "' || v_job_title || '"',
        'A student has ' || p_response || ' a placement offer'
      ),
      '/admin/placement-drives',
      jsonb_build_object(
        'offer_id', p_offer_id,
        'application_id', v_offer.application_id,
        'student_id', v_user_id,
        'response', p_response
      ),
      false,
      now()
    );
  END LOOP;

  RETURN jsonb_build_object('success', true, 'message', 'Response recorded', 'status', v_new_offer_status);
END;
$$;

-- ============================================================================
-- 8. Notification trigger: alumni_referrals conversion (P1-17)
--    Notify alumni when their referral converts to application, offer, or hire
-- ============================================================================

-- Helper function to send referral conversion notification
CREATE OR REPLACE FUNCTION public.notify_referral_conversion()
RETURNS TRIGGER
LANGUAGE plpgsql SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_alumni_id UUID;
  v_job_title TEXT;
  v_notification_type TEXT;
  v_notification_title TEXT;
  v_notification_message TEXT;
BEGIN
  -- Get the alumni who shared the referral
  SELECT NEW.shared_by_profile_id INTO v_alumni_id;

  IF v_alumni_id IS NULL THEN
    RETURN NEW;
  END IF;

  -- Get job title for the notification message
  SELECT j.title INTO v_job_title
  FROM public.jobs j
  WHERE j.id = NEW.job_id;

  -- Determine notification type based on what changed
  IF TG_OP = 'UPDATE' THEN
    IF NEW.converted_to_application_at IS NOT NULL AND OLD.converted_to_application_at IS NULL THEN
      v_notification_type := 'application_status';
      v_notification_title := 'Referral Converted to Application';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has been converted to an application!',
        'One of your referrals has been converted to an application!'
      );
    ELSIF NEW.converted_to_offer_at IS NOT NULL AND OLD.converted_to_offer_at IS NULL THEN
      v_notification_type := 'offer_letter_received';
      v_notification_title := 'Referral Led to an Offer!';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has resulted in an offer!',
        'One of your referrals has resulted in an offer!'
      );
    ELSIF NEW.outcome_status = 'hired' AND (OLD.outcome_status IS NULL OR OLD.outcome_status <> 'hired') THEN
      v_notification_type := 'application_status';
      v_notification_title := 'Referral Led to a Hire!';
      v_notification_message := COALESCE(
        'Your referral for "' || v_job_title || '" has been hired! Congratulations!',
        'One of your referrals has been hired! Congratulations!'
      );
    ELSE
      RETURN NEW;
    END IF;
  ELSE
    RETURN NEW;
  END IF;

  -- Send notification to alumni
  INSERT INTO public.notifications (
    recipient_id, type, title, message, link, metadata, is_read, created_at
  ) VALUES (
    v_alumni_id,
    v_notification_type,
    v_notification_title,
    v_notification_message,
    '/placement/status',
    jsonb_build_object(
      'referral_id', NEW.id,
      'job_id', NEW.job_id,
      'outcome_status', NEW.outcome_status
    ),
    false,
    now()
  );

  RETURN NEW;
END;
$$;

-- Drop existing trigger if any, then create
DROP TRIGGER IF EXISTS trg_referral_conversion_notify ON public.alumni_referrals;
CREATE TRIGGER trg_referral_conversion_notify
  AFTER UPDATE ON public.alumni_referrals
  FOR EACH ROW
  EXECUTE FUNCTION public.notify_referral_conversion();

-- ============================================================================
-- 9. RPC: get_applications_for_job_v2 - add placement_status (P1-18)
--    Update to include placement_status and placement_drive_id for employer sync
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_applications_for_job_v2(
  p_job_id UUID,
  p_limit INTEGER DEFAULT 50,
  p_offset INTEGER DEFAULT 0
) RETURNS TABLE(
  id UUID,
  applicant_id UUID,
  job_id UUID,
  status TEXT,
  created_at TIMESTAMPTZ,
  applicant_name TEXT,
  applicant_email TEXT,
  resume_url TEXT,
  rejection_reason TEXT,
  employer_internal_notes TEXT,
  total_count BIGINT,
  placement_status TEXT,
  placement_drive_id UUID
)
LANGUAGE sql STABLE SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  owner_ok as (
    select 1
    from public.jobs j, role_name rn
    where j.id = p_job_id
      and (
        rn.r in ('admin','super_admin','placement_officer')
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
      )
  ),
  base as (
    select
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      a.placement_status,
      a.placement_drive_id,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email
    from public.job_applications a
    join owner_ok ok on true
    join public.profiles p on p.id = a.applicant_id
    where a.job_id = p_job_id
  ),
  total as (
    select count(*) as cnt from base
  )
  select
    b.id,
    b.applicant_id,
    b.job_id,
    b.status,
    b.created_at,
    b.applicant_name,
    b.applicant_email,
    b.resume_url,
    b.rejection_reason,
    b.employer_internal_notes,
    t.cnt as total_count,
    b.placement_status,
    b.placement_drive_id
  from base b
  cross join total t
  order by b.created_at desc
  limit p_limit
  offset p_offset;
$$;

COMMIT;
