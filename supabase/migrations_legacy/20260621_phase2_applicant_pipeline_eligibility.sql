-- ============================================================================
-- Phase 2: Placement Lite — Applicant Pipeline + Eligibility
-- ============================================================================
-- Purpose: Enable deterministic eligibility, applicant pipeline, and interview
-- workflow while keeping all placement mutations behind audited RPCs.
--
-- Constraints:
--   - placements_enabled remains false by default.
--   - No AI matching, resume scoring, WhatsApp/SMS/push, NAAC/NIRF, ERP integration.
--   - No alumni referral UI, no offer-letter UI, no new employer UI.
--   - No company_team_members references in any new RLS policy.
--   - All mutation RPCs are SECURITY DEFINER with explicit search_path and no anon grants.
--   - Every mutation writes an audit record to activity_events.
--
-- Date: 2026-06-21
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. EXTEND placement_status enum
-- ============================================================================

-- Migrate any legacy 'interview' rows to the new granular statuses.
UPDATE public.job_applications
SET placement_status = CASE
    WHEN interview_scheduled_at IS NOT NULL THEN 'interview_scheduled'
    ELSE 'interview_completed'
END
WHERE placement_status = 'interview';

ALTER TABLE public.job_applications
    DROP CONSTRAINT IF EXISTS job_applications_placement_status_check;

ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_placement_status_check, ADD CONSTRAINT job_applications_placement_status_check CHECK (
            placement_status = ANY (
                ARRAY[
                    'applied'::text,
                    'in_review'::text,
                    'shortlisted'::text,
                    'interview_scheduled'::text,
                    'interview_completed'::text,
                    'offered'::text,
                    'hired'::text,
                    'rejected'::text,
                    'withdrawn'::text
                ]
            )
        );

-- ============================================================================
-- 2. MANUAL ELIGIBILITY OVERRIDE TABLE
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.placement_eligibility_overrides (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    application_id uuid NOT NULL,
    eligible boolean NOT NULL,
    reason text NOT NULL,
    created_by uuid NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    CONSTRAINT placement_eligibility_overrides_pkey PRIMARY KEY (id),
    CONSTRAINT placement_eligibility_overrides_application_id_fkey
        FOREIGN KEY (application_id) REFERENCES public.job_applications(id) ON DELETE CASCADE,
    CONSTRAINT placement_eligibility_overrides_created_by_fkey
        FOREIGN KEY (created_by) REFERENCES public.profiles(id) ON DELETE SET NULL,
    CONSTRAINT placement_eligibility_overrides_reason_check
        CHECK (length(btrim(reason)) >= 10)
);

COMMENT ON TABLE public.placement_eligibility_overrides IS
    'Manual eligibility overrides for individual applications. Always paired with an activity_events audit record.';

CREATE INDEX IF NOT EXISTS idx_placement_eligibility_overrides_application_id
    ON public.placement_eligibility_overrides(application_id);

ALTER TABLE public.placement_eligibility_overrides ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "placement_eligibility_overrides_admin_all" ON public.placement_eligibility_overrides;

DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public' AND tablename = 'placement_eligibility_overrides'
          AND policyname = 'placement_eligibility_overrides_admin_all'
    ) THEN
        CREATE POLICY "placement_eligibility_overrides_admin_all"
            ON public.placement_eligibility_overrides
            FOR ALL
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            )
            WITH CHECK (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;
END $$;

-- ============================================================================
-- 3. RLS: Admin can update placement fields on job_applications
-- ============================================================================
DROP POLICY IF EXISTS "job_applications_admin_placement_update" ON public.job_applications;

CREATE POLICY "job_applications_admin_placement_update"
    ON public.job_applications
    FOR UPDATE
    TO authenticated
    USING (
        EXISTS (
            SELECT 1 FROM public.profiles p
            WHERE p.id = auth.uid()
              AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
              AND p.approval_status = 'approved'::profile_approval_status
              AND COALESCE(p.is_deleted, false) = false
        )
    )
    WITH CHECK (
        EXISTS (
            SELECT 1 FROM public.profiles p
            WHERE p.id = auth.uid()
              AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
              AND p.approval_status = 'approved'::profile_approval_status
              AND COALESCE(p.is_deleted, false) = false
        )
    );

-- ============================================================================
-- 4. HELPER: Check eligibility for a specific profile
-- ============================================================================
CREATE OR REPLACE FUNCTION public.check_student_eligibility_for_profile(
    p_profile_id uuid,
    p_placement_drive_id uuid DEFAULT NULL,
    p_job_id uuid DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
BEGIN
    IF p_profile_id IS NULL THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = p_profile_id;

    -- If no rules, consider eligible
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
                WHERE p.id = p_profile_id
                  AND p.department = ANY (v_rule.eligible_departments)
            ) THEN
                RETURN false;
            END IF;
        END IF;
        IF v_rule.eligible_batches <> '{}'::text[] THEN
            IF NOT EXISTS (
                SELECT 1 FROM public.profiles p
                WHERE p.id = p_profile_id
                  AND p.batch = ANY (v_rule.eligible_batches)
            ) THEN
                RETURN false;
            END IF;
        END IF;
    END LOOP;

    RETURN true;
END $$;

GRANT EXECUTE ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) TO authenticated;
REVOKE EXECUTE ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) FROM anon;

-- ============================================================================
-- 5. RPC: Get all applicants for a placement drive
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_drive_applicants(
    p_drive_id uuid
)
RETURNS TABLE (
    application_id uuid,
    job_id uuid,
    job_title text,
    applicant_id uuid,
    applicant_email text,
    applicant_name text,
    applicant_department text,
    applicant_batch text,
    cgpa numeric,
    backlog_status text,
    placement_status text,
    placement_notes text,
    shortlisted_at timestamp with time zone,
    interview_scheduled_at timestamp with time zone,
    interview_round integer,
    interview_feedback jsonb,
    is_eligible boolean,
    created_at timestamp with time zone
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
BEGIN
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
        public.check_student_eligibility(pd.id, j.id) AS is_eligible,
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

-- ============================================================================
-- 6. RPC: Get eligible students for a drive or job
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_eligible_students_for_drive(
    p_drive_id uuid,
    p_job_id uuid DEFAULT NULL
)
RETURNS TABLE (
    profile_id uuid,
    email text,
    full_name text,
    department text,
    batch text,
    cgpa numeric,
    backlog_status text,
    is_eligible boolean
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
BEGIN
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

-- ============================================================================
-- 7. RPC: Update application pipeline status
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_application_pipeline_status(
    p_application_id uuid,
    p_new_status text,
    p_notes text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_allowed boolean := false;
    v_shortlisted_at timestamp with time zone := NULL;
    v_now timestamp with time zone := now();
BEGIN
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

    -- Allowed transitions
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

-- ============================================================================
-- 8. RPC: Schedule an interview
-- ============================================================================
CREATE OR REPLACE FUNCTION public.schedule_interview(
    p_application_id uuid,
    p_scheduled_at timestamp with time zone,
    p_round integer DEFAULT 1,
    p_notes text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_now timestamp with time zone := now();
BEGIN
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

-- ============================================================================
-- 9. RPC: Record interview feedback
-- ============================================================================
CREATE OR REPLACE FUNCTION public.record_interview_feedback(
    p_application_id uuid,
    p_feedback text,
    p_outcome text,
    p_round integer DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
    v_is_admin boolean;
    v_old_status text;
    v_current_round integer;
    v_new_status text;
    v_feedback jsonb;
    v_now timestamp with time zone := now();
BEGIN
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

-- ============================================================================
-- 10. RPC: Manual eligibility override
-- ============================================================================
CREATE OR REPLACE FUNCTION public.manual_eligibility_override(
    p_application_id uuid,
    p_eligible boolean,
    p_reason text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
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

    SELECT COALESCE(bool_or(r.manual_override_allowed), false)
    INTO v_override_allowed
    FROM public.placement_eligibility_rules r
    WHERE r.is_active = true
      AND (r.placement_drive_id = v_drive_id OR r.job_id = v_job_id);

    IF NOT v_override_allowed THEN
        RAISE EXCEPTION 'Manual override is not allowed for this drive/job';
    END IF;

    INSERT INTO public.placement_eligibility_overrides (
        application_id,
        eligible,
        reason,
        created_by
    )
    VALUES (
        p_application_id,
        p_eligible,
        p_reason,
        auth.uid()
    )
    RETURNING id INTO v_override_id;

    INSERT INTO public.activity_events (
        action_code,
        action_label,
        actor_id,
        actor_role,
        category,
        entity_type,
        entity_id,
        new_values,
        metadata
    )
    SELECT
        'placement_eligibility_override',
        'Manual eligibility override',
        auth.uid(),
        p.role::text,
        'placement',
        'job_application',
        p_application_id,
        jsonb_build_object(
            'eligible', p_eligible,
            'reason', p_reason,
            'override_id', v_override_id
        ),
        jsonb_build_object('application_id', p_application_id, 'drive_id', v_drive_id, 'job_id', v_job_id)
    FROM public.profiles p
    WHERE p.id = auth.uid();
END $$;

-- ============================================================================
-- 11. GRANTS: authenticated only, no anon
-- ============================================================================
GRANT EXECUTE ON FUNCTION public.get_drive_applicants(uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_eligible_students_for_drive(uuid, uuid) TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_application_pipeline_status(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.schedule_interview(uuid, timestamp with time zone, integer, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.record_interview_feedback(uuid, text, text, integer) TO authenticated;
GRANT EXECUTE ON FUNCTION public.manual_eligibility_override(uuid, boolean, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.get_drive_applicants(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_eligible_students_for_drive(uuid, uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.update_application_pipeline_status(uuid, text, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.schedule_interview(uuid, timestamp with time zone, integer, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.record_interview_feedback(uuid, text, text, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.manual_eligibility_override(uuid, boolean, text) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.get_drive_applicants(uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.get_eligible_students_for_drive(uuid, uuid) FROM anon;
REVOKE EXECUTE ON FUNCTION public.update_application_pipeline_status(uuid, text, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.schedule_interview(uuid, timestamp with time zone, integer, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.record_interview_feedback(uuid, text, text, integer) FROM anon;
REVOKE EXECUTE ON FUNCTION public.manual_eligibility_override(uuid, boolean, text) FROM anon;
REVOKE EXECUTE ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) FROM anon;

-- ============================================================================
-- 12. ROLLBACK NOTES
-- ============================================================================
-- To rollback this migration safely:
--   DROP FUNCTION IF EXISTS public.get_drive_applicants(uuid);
--   DROP FUNCTION IF EXISTS public.get_eligible_students_for_drive(uuid, uuid);
--   DROP FUNCTION IF EXISTS public.update_application_pipeline_status(uuid, text, text);
--   DROP FUNCTION IF EXISTS public.schedule_interview(uuid, timestamp with time zone, integer, text);
--   DROP FUNCTION IF EXISTS public.record_interview_feedback(uuid, text, text, integer);
--   DROP FUNCTION IF EXISTS public.manual_eligibility_override(uuid, boolean, text);
--   DROP TABLE IF EXISTS public.placement_eligibility_overrides CASCADE;
--   DROP POLICY IF EXISTS "job_applications_admin_placement_update" ON public.job_applications;
--   ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_placement_status_check;
--   ALTER TABLE public.job_applications DROP CONSTRAINT IF EXISTS job_applications_placement_status_check, ADD CONSTRAINT job_applications_placement_status_check --     CHECK (placement_status = ANY (ARRAY['applied','in_review','shortlisted','interview','offer','hired','rejected','withdrawn']::text[]));
--
-- Note: The old enum values included 'interview' and 'offer' which were replaced
-- by the more granular 'interview_scheduled', 'interview_completed', 'offered'.
-- Any existing data using 'interview' or 'offer' would need to be migrated
-- before applying the rollback.
-- ============================================================================

COMMIT;
