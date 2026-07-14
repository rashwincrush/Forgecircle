-- ============================================================================
-- P1: Placement staff consolidation — notify_admin + employer_pipeline_stages
--     RPC + get_placement_drive_summary fix
-- ============================================================================
-- Date:       2026-07-14
-- Author:     Devin (FADOS council-reviewed)
-- Status:     WRITTEN — NOT YET APPLIED (awaiting Ashwin approval)
-- Risk:       MEDIUM — modifies notify_admin signature (backward-compatible via
--             DEFAULT), fixes wrong column reference, creates new RPC
-- Blast:      notify_admin callers (no breakage — new param is optional),
--             get_placement_drive_summary (fixes wrong metrics),
--             employer_pipeline_stages writes (new RPC wrapper)
-- ============================================================================
-- LIVE DB CHECK (2026-07-14):
--   fc_is_placement_staff(uuid) — ALREADY EXISTS (delegates to fc_is_admin +
--     fc_is_super_admin + fc_is_placement_officer). NOT replaced here — the
--     existing implementation is MORE robust (checks user_roles table + 
--     profiles.role fallback via app_is_admin_of). Replacing with a direct
--     profiles.role IN (...) check would be a REGRESSION.
--   fc_is_placement_admin(uuid) — ALREADY EXISTS (same delegation pattern).
--     NOT replaced here for the same reason.
--
-- CHANGES (only the parts that are actually missing from live DB):
--   1. Update notify_admin() — add optional p_include_placement_officer param
--   2. Create save_employer_pipeline_stages() RPC — audited bulk-replace
--   3. Fix get_placement_drive_summary() — use placement_status, not placement_stage
--
-- VERIFICATION (run after applying):
--   SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--     p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'notify_admin';
--   SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--     p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'save_employer_pipeline_stages';
--   SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--     p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'get_placement_drive_summary';
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. Update notify_admin() — add optional p_include_placement_officer param
-- ----------------------------------------------------------------------------
-- Backward-compatible: existing callers get p_include_placement_officer=false
-- (current behavior). New callers can pass true for placement-scoped alerts.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.notify_admin(
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL,
  p_severity text DEFAULT 'info',
  p_entity_type text DEFAULT NULL,
  p_entity_id uuid DEFAULT NULL,
  p_action_required boolean DEFAULT false,
  p_extra_metadata jsonb DEFAULT '{}'::jsonb,
  p_include_placement_officer boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_admin_id uuid;
  v_metadata jsonb;
  v_idempotency_key text;
  v_roles text[];
BEGIN
  -- Validate type
  IF p_type NOT IN ('alert', 'system') THEN
    RAISE EXCEPTION 'notify_admin only accepts type "alert" or "system", got: %', p_type;
  END IF;

  -- Validate severity
  IF p_severity NOT IN ('critical', 'warning', 'info') THEN
    RAISE EXCEPTION 'Invalid severity: %. Must be critical, warning, or info', p_severity;
  END IF;

  -- Build metadata
  v_metadata := jsonb_build_object(
    'audience', 'admin',
    'severity', p_severity,
    'action_required', p_action_required
  );

  IF p_entity_type IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_type', p_entity_type);
  END IF;

  IF p_entity_id IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_id', p_entity_id::text);
  END IF;

  -- Merge extra metadata
  v_metadata := v_metadata || p_extra_metadata;

  -- Generate idempotency key for deduplication (optional, based on entity)
  IF p_entity_id IS NOT NULL THEN
    v_idempotency_key := format('admin_%s_%s_%s', p_type, p_entity_type, p_entity_id);
  END IF;

  -- Determine recipient roles
  IF p_include_placement_officer THEN
    v_roles := ARRAY['admin', 'super_admin', 'placement_officer'];
  ELSE
    v_roles := ARRAY['admin', 'super_admin'];
  END IF;

  -- Create notification for each recipient
  FOR v_admin_id IN
    SELECT id
    FROM public.profiles
    WHERE role = ANY(v_roles)
      AND id IS NOT NULL
  LOOP
    -- Insert with ON CONFLICT to handle idempotency
    INSERT INTO public.notifications (
      recipient_id,
      type,
      title,
      message,
      link,
      metadata,
      idempotency_key,
      is_read,
      created_at
    )
    VALUES (
      v_admin_id,
      p_type,
      p_title,
      p_message,
      p_link,
      v_metadata,
      v_idempotency_key,
      false,
      now()
    )
    ON CONFLICT (idempotency_key)
    WHERE idempotency_key IS NOT NULL
    DO NOTHING;
  END LOOP;
END;
$function$;

-- ----------------------------------------------------------------------------
-- 2. Create save_employer_pipeline_stages() RPC — audited bulk-replace
-- ----------------------------------------------------------------------------
-- Wraps the delete-all-then-insert pattern from CandidatePipeline.jsx
-- Adds activity_events audit logging that the direct-to-table write lacks.
-- RLS on employer_pipeline_stages already scopes to company_team_members
-- with owner/admin role — this RPC adds the audit layer.
-- Uses fc_is_placement_staff() for placement staff authorization (existing
-- function that delegates to canonical role helpers).
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.save_employer_pipeline_stages(
  p_company_id uuid,
  p_stages jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_authorized boolean;
  v_stage record;
  v_count integer := 0;
  v_old_stages jsonb;
BEGIN
  -- Check authorization: must be an active team member with owner/admin role
  -- OR placement staff (admin/super_admin/placement_officer)
  SELECT EXISTS(
    SELECT 1 FROM public.company_team_members ctm
    WHERE ctm.company_id = p_company_id
      AND ctm.user_id = v_user_id
      AND ctm.is_active = true
      AND ctm.role IN ('owner', 'admin')
  ) OR public.fc_is_placement_staff(v_user_id)
  INTO v_is_authorized;

  IF NOT v_is_authorized THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized to manage pipeline stages for this company');
  END IF;

  -- Capture old state for audit
  SELECT COALESCE(jsonb_agg(
    jsonb_build_object(
      'stage_key', stage_key,
      'stage_label', stage_label,
      'sort_order', sort_order
    ) ORDER BY sort_order
  ), '[]'::jsonb)
  INTO v_old_stages
  FROM public.employer_pipeline_stages
  WHERE company_id = p_company_id AND is_active = true;

  -- Delete existing active stages
  DELETE FROM public.employer_pipeline_stages
  WHERE company_id = p_company_id;

  -- Insert new stages
  FOR v_stage IN
    SELECT
      elem->>'stage_key' AS stage_key,
      elem->>'stage_label' AS stage_label,
      COALESCE(elem->>'stage_color', '#4165E1') AS stage_color,
      COALESCE(elem->>'stage_bg', '#EEF3FF') AS stage_bg,
      COALESCE((elem->>'sort_order')::int, 0) AS sort_order,
      COALESCE((elem->>'is_terminal')::boolean, false) AS is_terminal
    FROM jsonb_array_elements(p_stages) AS elem
  LOOP
    IF v_stage.stage_key IS NULL OR v_stage.stage_label IS NULL THEN
      CONTINUE; -- Skip invalid entries
    END IF;

    INSERT INTO public.employer_pipeline_stages (
      company_id, stage_key, stage_label, stage_color, stage_bg,
      sort_order, is_terminal, is_active
    )
    VALUES (
      p_company_id, v_stage.stage_key, v_stage.stage_label,
      v_stage.stage_color, v_stage.stage_bg,
      v_stage.sort_order, v_stage.is_terminal, true
    );

    v_count := v_count + 1;
  END LOOP;

  -- Log activity
  INSERT INTO public.activity_events (
    action_code, action_label, actor_id, actor_role, category,
    entity_type, entity_id, old_values, new_values, metadata
  )
  SELECT
    'employer_pipeline_stages_save',
    'Saved employer pipeline stages',
    v_user_id,
    p.role::text,
    'employer',
    'company',
    p_company_id,
    v_old_stages,
    p_stages,
    jsonb_build_object('company_id', p_company_id, 'stage_count', v_count)
  FROM public.profiles p
  WHERE p.id = v_user_id;

  RETURN jsonb_build_object('success', true, 'stage_count', v_count);
END;
$function$;

-- ----------------------------------------------------------------------------
-- 3. Fix get_placement_drive_summary() — use placement_status, not placement_stage
-- ----------------------------------------------------------------------------
-- BUG: This function reads from placement_stage (dead column) instead of
--      placement_status (canonical column). The values also mismatch:
--      - Old: 'shortlisted', 'offer', 'hired'
--      - Canonical: 'shortlisted', 'offered', 'hired'
--      This means drive summary metrics were always wrong/stale.
-- Note: Uses fc_is_placement_staff() (existing function) instead of
--       fc_is_placement_admin() for consistency with the canonical helper.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(p_placement_drive_id uuid)
RETURNS TABLE(total_jobs bigint, total_applications bigint, total_shortlisted bigint, total_offers bigint, total_hired bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');

    IF NOT public.fc_is_placement_staff() THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;

    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted')::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered')::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired')::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id;
END $function$;

-- ----------------------------------------------------------------------------
-- 4. Revoke anon execution on new/modified functions (P22 pattern)
-- ----------------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION public.save_employer_pipeline_stages(uuid, jsonb) FROM anon, PUBLIC;

-- notify_admin signature changed — re-revoke to reset default grants
REVOKE EXECUTE ON FUNCTION public.notify_admin(
  text, text, text, text, text, text, uuid, boolean, jsonb, boolean
) FROM anon, PUBLIC;

-- authenticated retains access via direct grant
GRANT EXECUTE ON FUNCTION public.save_employer_pipeline_stages(uuid, jsonb) TO authenticated;
GRANT EXECUTE ON FUNCTION public.notify_admin(
  text, text, text, text, text, text, uuid, boolean, jsonb, boolean
) TO authenticated;

-- ----------------------------------------------------------------------------
-- 5. Verification block (run manually after applying)
-- ----------------------------------------------------------------------------
-- Confirm notify_admin signature includes new param:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'notify_admin';
--
-- Confirm save_employer_pipeline_stages exists:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'save_employer_pipeline_stages';
--
-- Confirm get_placement_drive_summary now uses placement_status:
-- SELECT pg_get_functiondef(p.oid) FROM pg_proc p JOIN pg_namespace n ON
--   p.pronamespace = n.oid WHERE n.nspname = 'public' AND p.proname = 'get_placement_drive_summary';
--
-- Confirm anon cannot execute new functions:
-- SELECT has_function_privilege('anon', 'save_employer_pipeline_stages(uuid, jsonb)', 'EXECUTE');
-- -- Should return false
