-- ============================================================================
-- FC-023 P0: Eligibility Override Enforcement + Stale Data Awareness
-- ============================================================================
-- Date: 2026-07-15
-- Author: Devin (@BackendEngineer + @DataIntegrityInvariantOS + @DebugDeep)
-- Risk: MEDIUM — modifies existing SECURITY DEFINER functions, adds trigger
-- Blast: check_student_eligibility callers, check_student_eligibility_for_profile callers
--
-- FIXES:
--   P0-1: check_student_eligibility + check_student_eligibility_for_profile
--         now check placement_eligibility_overrides table BEFORE running rules.
--         If an override exists with eligible=true, return true immediately.
--         If an override exists with eligible=false, return false immediately.
--   P0-2: Add trigger on student_placement_profiles UPDATE to log activity event
--         so admins are aware that eligibility may need re-evaluation.
--         (Full automatic re-evaluation is deferred — the on-demand RPC model
--          means eligibility is always computed fresh, so stale data is mitigated
--          by design. The trigger logs an event for audit awareness.)
-- ============================================================================

-- ----------------------------------------------------------------------------
-- P0-1: Modify check_student_eligibility to check overrides first
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_student_eligibility(
    p_placement_drive_id uuid DEFAULT NULL,
    p_job_id uuid DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_user_role text;
    v_user_status text;
    v_profile_id uuid;
    v_override public.placement_eligibility_overrides%ROWTYPE;
    v_application_id uuid;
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

    -- P0-1: Check for manual override FIRST (before rule evaluation)
    -- Find the student's application for this drive/job, then check for override
    SELECT ja.id
    INTO v_application_id
    FROM public.job_applications ja
    WHERE ja.applicant_id = v_profile_id
      AND (p_placement_drive_id IS NULL OR ja.placement_drive_id = p_placement_drive_id)
      AND (p_job_id IS NULL OR ja.job_id = p_job_id)
    LIMIT 1;

    IF v_application_id IS NOT NULL THEN
        SELECT *
        INTO v_override
        FROM public.placement_eligibility_overrides
        WHERE application_id = v_application_id
        ORDER BY created_at DESC
        LIMIT 1;

        -- If override exists, it takes precedence over rules
        IF FOUND THEN
            RETURN v_override.eligible;
        END IF;
    END IF;

    -- If no active rules, consider eligible
    IF NOT EXISTS (
        SELECT 1 FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND (p_placement_drive_id IS NULL OR r.placement_drive_id = p_placement_drive_id)
          AND (p_job_id IS NULL OR r.job_id = p_job_id)
    ) THEN
        RETURN true;
    END IF;

    -- Evaluate each active rule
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

COMMENT ON FUNCTION public.check_student_eligibility(uuid, uuid) IS
  'Deterministic eligibility check for a placement drive or job. Checks manual overrides FIRST, then evaluates active rules. No AI scoring.';

-- ----------------------------------------------------------------------------
-- P0-1: Modify check_student_eligibility_for_profile to check overrides first
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.check_student_eligibility_for_profile(
    p_profile_id uuid,
    p_placement_drive_id uuid DEFAULT NULL,
    p_job_id uuid DEFAULT NULL
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
    v_profile public.student_placement_profiles%ROWTYPE;
    v_rule public.placement_eligibility_rules%ROWTYPE;
    v_override public.placement_eligibility_overrides%ROWTYPE;
    v_application_id uuid;
BEGIN
    IF p_profile_id IS NULL THEN
        RETURN false;
    END IF;

    SELECT *
    INTO v_profile
    FROM public.student_placement_profiles
    WHERE profile_id = p_profile_id;

    -- P0-1: Check for manual override FIRST (before rule evaluation)
    SELECT ja.id
    INTO v_application_id
    FROM public.job_applications ja
    WHERE ja.applicant_id = p_profile_id
      AND (p_placement_drive_id IS NULL OR ja.placement_drive_id = p_placement_drive_id)
      AND (p_job_id IS NULL OR ja.job_id = p_job_id)
    LIMIT 1;

    IF v_application_id IS NOT NULL THEN
        SELECT *
        INTO v_override
        FROM public.placement_eligibility_overrides
        WHERE application_id = v_application_id
        ORDER BY created_at DESC
        LIMIT 1;

        IF FOUND THEN
            RETURN v_override.eligible;
        END IF;
    END IF;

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

COMMENT ON FUNCTION public.check_student_eligibility_for_profile(uuid, uuid, uuid) IS
  'Deterministic eligibility check for a specific profile. Checks manual overrides FIRST, then evaluates active rules. Used by admin preview RPCs.';

-- ----------------------------------------------------------------------------
-- P0-2: Trigger on student_placement_profiles UPDATE for stale data awareness
-- ----------------------------------------------------------------------------
-- When a student updates their CGPA or backlog_status, log an activity event
-- so placement officers are aware that eligibility may need re-evaluation.
-- The on-demand RPC model means eligibility is always computed fresh, so
-- this trigger provides audit awareness rather than cached re-evaluation.
CREATE OR REPLACE FUNCTION public.log_placement_profile_update()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
    v_cgpa_changed boolean := false;
    v_backlog_changed boolean := false;
BEGIN
    -- Only log if academically relevant fields changed
    v_cgpa_changed := (OLD.cgpa IS DISTINCT FROM NEW.cgpa);
    v_backlog_changed := (OLD.backlog_status IS DISTINCT FROM NEW.backlog_status);

    IF NOT (v_cgpa_changed OR v_backlog_changed) THEN
        RETURN NEW;
    END IF;

    INSERT INTO public.activity_events (
        action_code, action_label, actor_id, actor_role,
        category, entity_type, entity_id,
        old_values, new_values, metadata
    )
    SELECT
        'placement_profile_academic_update',
        'Student placement profile academic fields updated',
        NEW.profile_id,
        p.role::text,
        'placement',
        'student_placement_profile',
        NEW.id,
        jsonb_build_object(
            'cgpa', OLD.cgpa,
            'backlog_status', OLD.backlog_status
        ),
        jsonb_build_object(
            'cgpa', NEW.cgpa,
            'backlog_status', NEW.backlog_status
        ),
        jsonb_build_object(
            'cgpa_changed', v_cgpa_changed,
            'backlog_changed', v_backlog_changed,
            'note', 'Eligibility may need re-evaluation for active drives'
        )
    FROM public.profiles p
    WHERE p.id = NEW.profile_id;

    RETURN NEW;
END $$;

DROP TRIGGER IF EXISTS trg_log_placement_profile_update ON public.student_placement_profiles;
CREATE TRIGGER trg_log_placement_profile_update
    AFTER UPDATE OF cgpa, backlog_status ON public.student_placement_profiles
    FOR EACH ROW
    EXECUTE FUNCTION public.log_placement_profile_update();

REVOKE EXECUTE ON FUNCTION public.log_placement_profile_update() FROM anon, PUBLIC;

COMMENT ON FUNCTION public.log_placement_profile_update() IS
  'Logs activity event when student placement profile academic fields (cgpa, backlog_status) change. Provides audit awareness for eligibility re-evaluation.';
