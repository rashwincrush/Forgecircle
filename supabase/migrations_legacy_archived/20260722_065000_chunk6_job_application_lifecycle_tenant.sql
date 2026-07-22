-- Chunk 6: Tenant-scoped job application lifecycle mutators.
BEGIN;

-- Helper used by set/bulk application status: also scope to current tenant.
CREATE OR REPLACE FUNCTION public.app_can_manage_job_applications(p_job_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT EXISTS (
    SELECT 1
    FROM public.jobs j
    WHERE j.id = p_job_id
      AND j.tenant_id = public.current_tenant_id()
      AND COALESCE(j.job_origin, 'employer_posted') = 'employer_posted'
      AND COALESCE(j.application_management_enabled, true) = true
      AND (
        j.employer_owner_id = p_user_id
        OR j.posted_by = p_user_id
        OR j.created_by = p_user_id
        OR j.user_id = p_user_id
        OR EXISTS (
          SELECT 1 FROM public.companies c
          WHERE c.id = j.company_id AND c.created_by = p_user_id
        )
      )
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = p_user_id
          AND p.role = 'employer'
          AND p.approval_status = 'approved'
          AND COALESCE(p.is_deleted, false) = false
          AND COALESCE(p.is_active, true) = true
      )
  );
$function$;

-- 1. Apply to placement drive: tenant-scoped drive/job/application and tenant_id on inserts.
CREATE OR REPLACE FUNCTION public.apply_to_placement_drive_secure(p_drive_id uuid, p_job_id uuid, p_applicant_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_drive RECORD;
  v_job RECORD;
  v_existing_id uuid;
  v_application_id uuid;
  v_user_id uuid := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('placements_enabled');

  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  IF p_drive_id IS NULL OR p_job_id IS NULL OR p_applicant_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Drive ID, Job ID, and Applicant ID are required');
  END IF;

  IF v_user_id != p_applicant_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You can only apply as yourself');
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles WHERE id = p_applicant_id AND tenant_id = public.current_tenant_id()
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not in current tenant');
  END IF;

  SELECT id, status, open_at, close_at, is_deleted
  INTO v_drive
  FROM public.placement_drives
  WHERE id = p_drive_id
    AND tenant_id = public.current_tenant_id();

  IF v_drive.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive not found');
  END IF;

  IF COALESCE(v_drive.is_deleted, false) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Placement drive has been removed');
  END IF;

  IF v_drive.status != 'open' THEN
    RETURN jsonb_build_object('success', false, 'error', 'This placement drive is not accepting applications (status: ' || v_drive.status || ')');
  END IF;

  IF v_drive.close_at IS NOT NULL AND now() > v_drive.close_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'The application deadline for this drive has passed');
  END IF;

  IF v_drive.open_at IS NOT NULL AND now() < v_drive.open_at THEN
    RETURN jsonb_build_object('success', false, 'error', 'This drive is not yet open for applications');
  END IF;

  SELECT id, placement_drive_id, placement_visibility, is_active
  INTO v_job
  FROM public.jobs
  WHERE id = p_job_id
    AND tenant_id = public.current_tenant_id();

  IF v_job.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Job not found');
  END IF;

  IF v_job.placement_drive_id IS NULL OR v_job.placement_drive_id != p_drive_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is not linked to the specified placement drive');
  END IF;

  IF COALESCE(v_job.is_active, true) = false THEN
    RETURN jsonb_build_object('success', false, 'error', 'This job is no longer active');
  END IF;

  SELECT id INTO v_existing_id
  FROM public.job_applications
  WHERE job_id = p_job_id
    AND applicant_id = p_applicant_id
    AND placement_drive_id = p_drive_id
    AND placement_status NOT IN ('withdrawn')
    AND tenant_id = public.current_tenant_id();

  IF v_existing_id IS NOT NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'You have already applied to this job', 'existing_application_id', v_existing_id);
  END IF;

  INSERT INTO public.job_applications (
    applicant_id, placement_drive_id, job_id,
    placement_status, status, created_at, updated_at, tenant_id
  ) VALUES (
    p_applicant_id, p_drive_id, p_job_id,
    'applied', 'submitted', now(), now(), public.current_tenant_id()
  ) RETURNING id INTO v_application_id;

  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role,
    category, entity_type, entity_id, new_values, metadata, tenant_id
  )
  SELECT
    'placement_application_submitted',
    'Student applied to placement drive',
    v_user_id,
    p.role::text,
    'placement',
    'job_application',
    v_application_id,
    jsonb_build_object('placement_status', 'applied', 'drive_id', p_drive_id, 'job_id', p_job_id),
    jsonb_build_object('application_id', v_application_id),
    public.current_tenant_id()
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'application_id', v_application_id);
END $function$;

-- 2. Bulk set application status: tenant-scoped reads/writes and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.bulk_set_application_status(p_application_ids uuid[], p_status text, p_notes text DEFAULT NULL::text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_app_id UUID;
    v_job_id UUID;
    v_applicant_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
    v_succeeded_ids UUID[] := '{}';
    v_failed_ids UUID[] := '{}';
    v_failed_errors TEXT[] := '{}';
    v_success_count INT := 0;
    v_fail_count INT := 0;
BEGIN
    IF v_user_id IS NULL THEN
        RETURN jsonb_build_object('success', false, 'error', 'Not authenticated', 'succeeded_count', 0, 'failed_count', 0);
    END IF;

    IF p_status NOT IN ('submitted', 'under_review', 'shortlisted', 'interviewing', 'offered', 'hired', 'rejected', 'withdrawn') THEN
        RETURN jsonb_build_object('success', false, 'error', 'Invalid status value', 'succeeded_count', 0, 'failed_count', COALESCE(array_length(p_application_ids, 1), 0));
    END IF;

    IF array_length(p_application_ids, 1) IS NULL OR array_length(p_application_ids, 1) = 0 THEN
        RETURN jsonb_build_object('success', true, 'message', 'No applications to update', 'succeeded_count', 0, 'failed_count', 0, 'succeeded_ids', v_succeeded_ids, 'failed_ids', v_failed_ids);
    END IF;

    FOREACH v_app_id IN ARRAY p_application_ids LOOP
      BEGIN
        SELECT ja.job_id, ja.applicant_id, ja.status, j.title
        INTO v_job_id, v_applicant_id, v_old_status, v_job_title
        FROM public.job_applications ja
        JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
        WHERE ja.id = v_app_id
          AND ja.tenant_id = public.current_tenant_id();

        IF v_job_id IS NULL THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Application not found');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, format('Invalid status transition from %s to %s', v_old_status, p_status));
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        IF p_status = v_old_status THEN
          v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
          v_success_count := v_success_count + 1;
          CONTINUE;
        END IF;

        UPDATE public.job_applications
        SET status = p_status,
            updated_at = now(),
            last_status_changed_at = now(),
            status_changed_by = v_user_id
        WHERE id = v_app_id
          AND tenant_id = public.current_tenant_id();

        IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
          INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at, tenant_id
          ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object(
              'application_id', v_app_id,
              'new_status', p_status,
              'job_id', v_job_id,
              'bulk_update', true
            ),
            NOW(),
            public.current_tenant_id()
          );
        END IF;

        INSERT INTO public.activity_logs (
          profile_id, action, entity_type, entity_id, details, created_at, tenant_id
        ) VALUES (
          v_user_id,
          'bulk_update_application_status',
          'job_application',
          v_app_id::text,
          jsonb_build_object(
            'old_status', v_old_status,
            'new_status', p_status,
            'job_id', v_job_id,
            'bulk_update', true
          ),
          NOW(),
          public.current_tenant_id()
        );

        INSERT INTO public.job_application_audit (
          application_id, job_id, applicant_id, actor_id, actor_role, source,
          old_status, new_status, reason, metadata
        ) VALUES (
          v_app_id,
          v_job_id,
          v_applicant_id,
          v_user_id,
          COALESCE(public.get_user_role(v_user_id), 'employer'),
          'employer_bulk',
          v_old_status,
          p_status,
          p_notes,
          jsonb_build_object('bulk_update', true, 'job_title', v_job_title)
        );

        v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
        v_success_count := v_success_count + 1;
      EXCEPTION WHEN OTHERS THEN
        v_failed_ids := array_append(v_failed_ids, v_app_id);
        v_failed_errors := array_append(v_failed_errors, SQLERRM);
        v_fail_count := v_fail_count + 1;
      END;
    END LOOP;

    RETURN jsonb_build_object(
      'success', true,
      'succeeded_count', v_success_count,
      'failed_count', v_fail_count,
      'succeeded_ids', v_succeeded_ids,
      'failed_ids', v_failed_ids,
      'failed_errors', v_failed_errors
    );
END;
$function$;

-- 3. Set single application status: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.set_application_status(p_application_id uuid, p_status text, p_notes text DEFAULT NULL::text, p_rejection_reason text DEFAULT NULL::text, p_internal_notes text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, ja.status, j.title
    INTO v_applicant_id, v_job_id, v_old_status, v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id)
       AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status
        USING ERRCODE = 'P0001';
    END IF;

    IF p_status = v_old_status THEN
        RETURN;
    END IF;

    UPDATE public.job_applications
    SET
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at, tenant_id
        ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object(
                'application_id', p_application_id,
                'new_status', p_status,
                'has_rejection_reason', p_rejection_reason IS NOT NULL
            ),
            NOW(),
            public.current_tenant_id()
        );
    END IF;

    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at, tenant_id
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW(),
        public.current_tenant_id()
    );

    INSERT INTO public.job_application_audit (
        application_id, job_id, applicant_id, actor_id, actor_role, source,
        old_status, new_status, reason, metadata
    ) VALUES (
        p_application_id,
        v_job_id,
        v_applicant_id,
        v_user_id,
        COALESCE(public.get_user_role(v_user_id), 'employer'),
        'employer_single',
        v_old_status,
        p_status,
        COALESCE(p_rejection_reason, p_notes),
        jsonb_build_object(
            'job_title', v_job_title,
            'has_rejection_reason', p_rejection_reason IS NOT NULL,
            'has_internal_notes', p_internal_notes IS NOT NULL
        )
    );
END;
$function$;

-- 4. Schedule interview: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.schedule_interview(p_application_id uuid, p_scheduled_at timestamp with time zone, p_round integer DEFAULT 1, p_notes text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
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
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_old_status IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_old_status NOT IN ('shortlisted', 'interview_completed') THEN
        RAISE EXCEPTION 'Interview can only be scheduled for shortlisted or interview_completed applications';
    END IF;

    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET
        placement_status = 'interview_scheduled',
        interview_scheduled_at = p_scheduled_at,
        interview_round = p_round,
        interview_notes = p_notes,
        updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role, category,
        entity_type, entity_id, old_values, new_values, metadata, tenant_id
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
        jsonb_build_object('application_id', p_application_id),
        public.current_tenant_id()
    FROM public.profiles p
    WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id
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
            v_now,
            public.current_tenant_id()
        );
    END IF;
END;
$function$;

-- 5. Record interview feedback: tenant-scoped read/write and tenant_id on side effects.
CREATE OR REPLACE FUNCTION public.record_interview_feedback(p_application_id uuid, p_feedback text, p_outcome text, p_round integer DEFAULT NULL::integer)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean; v_old_status text; v_applicant_id uuid; v_job_title text;
    v_current_round integer; v_new_status text; v_feedback jsonb;
    v_now timestamp with time zone := now(); v_notif_title text; v_notif_msg text;
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    v_is_admin := public.fc_is_placement_admin();
    IF NOT v_is_admin THEN RAISE EXCEPTION 'Admin access required'; END IF;
    IF p_application_id IS NULL OR p_feedback IS NULL OR length(btrim(p_feedback)) = 0 THEN RAISE EXCEPTION 'Application ID and feedback are required'; END IF;
    IF p_outcome NOT IN ('next_round', 'offer', 'reject', 'no_show') THEN RAISE EXCEPTION 'Invalid interview outcome'; END IF;

    SELECT ja.placement_status, ja.interview_round, ja.interview_feedback, ja.applicant_id
    INTO v_old_status, v_current_round, v_feedback, v_applicant_id
    FROM public.job_applications ja
    WHERE ja.id = p_application_id
      AND ja.tenant_id = public.current_tenant_id();

    IF v_old_status IS NULL THEN RAISE EXCEPTION 'Application not found'; END IF;
    IF v_old_status NOT IN ('interview_scheduled', 'interview_completed') THEN RAISE EXCEPTION 'Feedback can only be recorded for interview_scheduled or interview_completed applications'; END IF;
    IF p_round IS NULL THEN p_round := COALESCE(v_current_round, 1); END IF;

    v_new_status := CASE p_outcome WHEN 'next_round' THEN 'interview_completed' WHEN 'offer' THEN 'interview_completed' WHEN 'reject' THEN 'rejected' WHEN 'no_show' THEN 'rejected' END;
    v_feedback := COALESCE(v_feedback, '[]'::jsonb) || jsonb_build_object('round', p_round, 'feedback', p_feedback, 'outcome', p_outcome, 'recorded_by', auth.uid(), 'recorded_at', v_now);

    SELECT j.title INTO v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id AND j.tenant_id = public.current_tenant_id()
    WHERE ja.id = p_application_id;

    UPDATE public.job_applications
    SET placement_status = v_new_status, interview_feedback = v_feedback, interview_round = p_round, updated_at = v_now
    WHERE id = p_application_id
      AND tenant_id = public.current_tenant_id();

    INSERT INTO public.activity_events (action_code, action_label, actor_id, actor_role, category, entity_type, entity_id, old_values, new_values, metadata, tenant_id)
    SELECT 'placement_interview_feedback', 'Recorded interview feedback', auth.uid(), p.role::text, 'placement', 'job_application', p_application_id,
        jsonb_build_object('placement_status', v_old_status), jsonb_build_object('placement_status', v_new_status, 'interview_feedback', v_feedback, 'outcome', p_outcome, 'round', p_round),
        jsonb_build_object('application_id', p_application_id),
        public.current_tenant_id()
    FROM public.profiles p WHERE p.id = auth.uid();

    IF v_applicant_id IS NOT NULL THEN
        v_notif_title := CASE p_outcome WHEN 'next_round' THEN 'Interview Round ' || p_round || ' Completed' WHEN 'offer' THEN 'Interview Completed — Offer Pending' WHEN 'reject' THEN 'Interview Update' WHEN 'no_show' THEN 'Interview Marked as No-Show' ELSE 'Interview Feedback Recorded' END;
        v_notif_msg := COALESCE('Your interview for "' || v_job_title || '" (Round ' || p_round || ') has been evaluated. Outcome: ' || CASE p_outcome WHEN 'next_round' THEN 'Proceeding to next round' WHEN 'offer' THEN 'Recommended for offer' WHEN 'reject' THEN 'Not selected' WHEN 'no_show' THEN 'Marked as no-show' ELSE p_outcome END, 'Your interview feedback has been recorded.');
        INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, is_read, created_at, tenant_id)
        VALUES (v_applicant_id, 'application_status', v_notif_title, v_notif_msg, '/placement/status', jsonb_build_object('application_id', p_application_id, 'interview_round', p_round, 'outcome', p_outcome), false, v_now, public.current_tenant_id());
    END IF;
END;
$function$;

COMMIT;
