-- =============================================================================
-- FC-020: Placement Configuration & Eligibility Rules Fixes
-- Date: 2026-07-19
-- Scope: P2-1 — Add manual_override_allowed check to manual_eligibility_override
-- Council: FounderCEO + FounderCTO + ProductManager + ProgramManager + DatabaseRLS
--          + DataIntegrityInvariantOS + QAEngineer + BackendEngineer
-- =============================================================================

-- P2-1: Update manual_eligibility_override to check manual_override_allowed
-- on the active eligibility rules for the drive.
--
-- Logic:
--   1. Look up the application's placement_drive_id
--   2. Check if ANY active rule for that drive has manual_override_allowed = false
--   3. If such a rule exists, block the override with a clear error
--   4. If no rules exist OR all rules allow overrides, proceed (backward compatible)
--
-- This ensures that if even one active rule disallows manual overrides,
-- the admin cannot bypass eligibility for that drive.

CREATE OR REPLACE FUNCTION public.manual_eligibility_override(
  p_application_id uuid,
  p_eligible boolean,
  p_reason text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
    v_is_admin boolean;
    v_drive_id uuid;
    v_job_id uuid;
    v_existing_id uuid;
    v_now timestamp with time zone := now();
    v_override_blocked boolean := false;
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

    -- P2-1: Check if any active rule for this drive disallows manual overrides
    -- Only block if there are active rules AND at least one has manual_override_allowed = false
    SELECT EXISTS (
        SELECT 1 FROM public.placement_eligibility_rules r
        WHERE r.is_active = true
          AND r.placement_drive_id = v_drive_id
          AND COALESCE(r.manual_override_allowed, false) = false
          AND (r.job_id IS NULL OR r.job_id = v_job_id)
    ) INTO v_override_blocked;

    IF v_override_blocked THEN
        RAISE EXCEPTION 'Manual override not allowed for this drive — one or more active rules disallow overrides';
    END IF;

    -- Check if an override already exists for this application
    SELECT id INTO v_existing_id
    FROM public.placement_eligibility_overrides
    WHERE application_id = p_application_id
    LIMIT 1;

    IF v_existing_id IS NOT NULL THEN
        -- Update existing override
        UPDATE public.placement_eligibility_overrides
        SET
            eligible = p_eligible,
            reason = p_reason,
            created_by = auth.uid()
        WHERE id = v_existing_id;
    ELSE
        -- Insert new override
        INSERT INTO public.placement_eligibility_overrides (
            application_id, eligible, reason, created_by, created_at
        ) VALUES (
            p_application_id, p_eligible, p_reason, auth.uid(), v_now
        );
    END IF;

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
$function$;

-- Verification: Confirm the function exists and has the new check
SELECT proname, prosrc LIKE '%v_override_blocked%' AS has_override_check
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public' AND p.proname = 'manual_eligibility_override';
