-- ============================================================================
-- FC-018 P2: Add job_application_audit write to set_application_status
-- ============================================================================
-- PURPOSE:
--   The single-status path (set_application_status) was writing audit entries
--   to activity_logs but NOT to the dedicated job_application_audit table.
--   Only the bulk path (bulk_set_application_status) wrote to the audit table.
--   This left job_application_audit with 0 rows, which broke the candidate
--   timeline feature (get_job_application_timeline_for_candidate reads from
--   job_application_audit).
--
-- FIXES:
--   P2-1: set_application_status now writes to job_application_audit
--   P2-2: Candidate timeline (get_job_application_timeline_for_candidate)
--         will now return data because the audit table is populated
--
-- APPROVED BY: Ashwin (FounderCEO + FounderCTO + ProgramManager council)
-- ============================================================================

CREATE OR REPLACE FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text" DEFAULT NULL::"text",
    "p_rejection_reason" "text" DEFAULT NULL::"text",
    "p_internal_notes" "text" DEFAULT NULL::"text"
) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
    v_job_poster UUID;
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, j.posted_by, ja.status, j.title
    INTO v_applicant_id, v_job_id, v_job_poster, v_old_status, v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    IF v_job_poster != v_user_id AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    -- FC-017 P2-1: Enforce state-transition matrix
    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status
        USING ERRCODE = 'P0001';
    END IF;

    -- Skip audit + notification if status is unchanged (no-op)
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
    WHERE id = p_application_id;

    -- Send notification to applicant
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
                'application_id', p_application_id,
                'new_status', p_status,
                'has_rejection_reason', p_rejection_reason IS NOT NULL
            ),
            NOW()
        );
    END IF;

    -- Write activity log (audit trail)
    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW()
    );

    -- FC-018 P2-1: Write to dedicated audit table
    -- This populates job_application_audit so get_job_application_timeline_for_candidate
    -- can return the candidate's status history (P2-2 auto-resolved).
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
$$;

ALTER FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text",
    "p_rejection_reason" "text",
    "p_internal_notes" "text"
) OWNER TO "postgres";

COMMENT ON FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text",
    "p_rejection_reason" "text",
    "p_internal_notes" "text"
) IS 'Updates application status with rejection reason and internal notes.
   Sends notification to applicant, writes activity_logs entry, and writes
   job_application_audit entry (FC-018 P2-1).
   Enforces is_valid_status_transition guard (FC-017 P2-1).
   Skips audit/notification if status is unchanged (no-op).';
