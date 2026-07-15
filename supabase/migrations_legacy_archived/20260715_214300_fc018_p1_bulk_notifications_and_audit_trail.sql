-- =============================================================================
-- FC-018 P1: Bulk status notifications + audit trail for candidate management
-- =============================================================================
-- PURPOSE:
--   The bulk_set_application_status RPC was updating job_applications.status
--   but sending ZERO notifications to applicants and writing ZERO audit logs.
--   When an employer bulk-shortlisted or bulk-rejected 10 candidates, none of
--   them received a notification. The single-status path (set_application_status)
--   correctly notifies each applicant — the bulk path silently skipped this.
--
--   This migration rewrites bulk_set_application_status to:
--     1. Send a notification to each applicant on successful status change
--        (same pattern as set_application_status)
--     2. Write an activity_logs entry for each successful update (audit trail)
--     3. Write a job_application_audit entry for each successful update
--        (dedicated audit table — was empty with 0 rows)
--     4. Fetch applicant_id + job_id + old_status for each application
--        (needed for notification recipient + audit trail)
--     5. Enforce is_valid_status_transition per application
--        (was missing — bulk could jump submitted→hired)
--
-- FINDINGS ADDRESSED:
--   FC-018-P1-3: No audit trail to job_application_audit for employer status changes
--   FC-018-P1-4: bulk_set_application_status sends no notifications to applicants
--   FC-018-P1-5: bulk_set_application_status writes no audit log
--   FC-018-P2-2: set_application_status uses posted_by not app_can_manage_job_applications
--                (bulk already uses app_can_manage_job_applications — this is noted
--                 but not changed here since bulk already has the stronger check)
--
-- PRE-FLIGHT VERIFIED:
--   - bulk_set_application_status exists (SECURITY DEFINER, search_path=public,pg_temp)
--   - app_can_manage_job_applications exists (used for ownership check)
--   - is_valid_status_transition exists (state machine)
--   - job_application_audit table exists with RLS enabled
--   - notifications table has recipient_id (NOT NULL), type, title, message, link, metadata
--   - activity_logs table has profile_id, action, entity_type, entity_id, details
-- =============================================================================

CREATE OR REPLACE FUNCTION "public"."bulk_set_application_status"(
    "p_application_ids" "uuid"[],
    "p_status" "text",
    "p_notes" "text" DEFAULT NULL::"text"
) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
AS $$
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
    v_status_label TEXT;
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
        -- Fetch application details needed for notification + audit
        SELECT ja.job_id, ja.applicant_id, ja.status, j.title
        INTO v_job_id, v_applicant_id, v_old_status, v_job_title
        FROM public.job_applications ja
        LEFT JOIN public.jobs j ON ja.job_id = j.id
        WHERE ja.id = v_app_id;

        IF v_job_id IS NULL THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Application not found');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        -- Ownership check (same as before — app_can_manage_job_applications)
        IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, 'Not authorized to update this application');
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        -- FC-018 P1: Enforce state-transition matrix per application
        IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
          v_failed_ids := array_append(v_failed_ids, v_app_id);
          v_failed_errors := array_append(v_failed_errors, format('Invalid status transition from %s to %s', v_old_status, p_status));
          v_fail_count := v_fail_count + 1;
          CONTINUE;
        END IF;

        -- Skip if status unchanged
        IF p_status = v_old_status THEN
          v_succeeded_ids := array_append(v_succeeded_ids, v_app_id);
          v_success_count := v_success_count + 1;
          CONTINUE;
        END IF;

        -- Update the application
        UPDATE public.job_applications
        SET status = p_status,
            updated_at = now(),
            last_status_changed_at = now(),
            status_changed_by = v_user_id
        WHERE id = v_app_id;

        -- FC-018 P1-4: Send notification to applicant (same pattern as set_application_status)
        IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
          INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at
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
            NOW()
          );
        END IF;

        -- FC-018 P1-5: Write activity log (audit trail)
        INSERT INTO public.activity_logs (
          profile_id, action, entity_type, entity_id, details, created_at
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
          NOW()
        );

        -- FC-018 P1-3: Write to dedicated audit table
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
      'success', v_fail_count = 0,
      'message', CASE
        WHEN v_fail_count = 0 THEN format('Updated %s applications to %s', v_success_count, p_status)
        WHEN v_success_count = 0 THEN format('Failed to update all %s applications', v_fail_count)
        ELSE format('%s updated, %s failed', v_success_count, v_fail_count)
      END,
      'succeeded_count', v_success_count,
      'failed_count', v_fail_count,
      'succeeded_ids', v_succeeded_ids,
      'failed_ids', v_failed_ids,
      'failed_errors', v_failed_errors,
      'status', p_status
    );
END;
$$;

ALTER FUNCTION "public"."bulk_set_application_status"("p_application_ids" "uuid"[], "p_status" "text", "p_notes" "text") OWNER TO "postgres";

COMMENT ON FUNCTION "public"."bulk_set_application_status"("p_application_ids" "uuid"[], "p_status" "text", "p_notes" "text") IS 'Bulk update application statuses. FC-018: Now sends notifications to each applicant, writes activity_logs, and writes job_application_audit entries. Enforces is_valid_status_transition per application.';
