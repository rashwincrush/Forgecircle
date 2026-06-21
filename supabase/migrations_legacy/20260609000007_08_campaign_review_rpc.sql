-- ============================================================
-- Migration: 20260609_08_campaign_review_rpc
-- Phase 3B: Campaign Security/Compliance Gate
-- Adds review_campaign RPC with status transition rules,
-- audit logging, and privilege hardening.
-- STRICTLY: No provider code, no webhooks, no real-money,
-- no 80G, no FCRA, no foreign donations.
-- ============================================================

-- Extend activity_enums to support campaign audit logging
DO $$ BEGIN
  ALTER TYPE public.activity_entity_type ADD VALUE 'campaign';
EXCEPTION WHEN duplicate_object THEN
  NULL;
END; $$;

DO $$ BEGIN
  ALTER TYPE public.activity_category ADD VALUE 'campaigns';
EXCEPTION WHEN duplicate_object THEN
  NULL;
END; $$;

-- ============================================================
-- 1. review_campaign RPC
-- ============================================================
CREATE OR REPLACE FUNCTION public.review_campaign(
  p_campaign_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL
)
RETURNS public.group_campaigns
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_old_status public.campaign_status;
  v_new_status public.campaign_status;
  v_reviewer uuid;
  v_is_super_admin boolean;
  v_is_platform_admin boolean;
  v_is_group_admin boolean;
  v_valid boolean := false;
  v_route text;
  v_group_name text;
BEGIN
  -- 1. Authenticated user required
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- 2. Campaign must exist
  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;

  -- 3. Verify reviewer privileges
  -- Use app_is_admin_of (role-based admin) in addition to is_platform_admin (profile.role-based)
  -- to match the existing RLS policy pattern used by group_campaigns.
  v_is_super_admin := public.is_super_admin(v_reviewer);
  v_is_platform_admin := public.is_platform_admin(v_reviewer) OR public.app_is_admin_of(v_reviewer);
  v_is_group_admin := public.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT (v_is_super_admin OR v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group admin or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- 4. Self-review block (unless super_admin override)
  IF v_campaign.created_by = v_reviewer AND NOT v_is_super_admin THEN
    RAISE EXCEPTION 'Self-review not permitted. Another admin must review this campaign.' USING ERRCODE = 'P0001';
  END IF;

  -- 5. Validate decision
  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision. Allowed: approve, reject, pause, resume, complete, cancel' USING ERRCODE = 'check_violation';
  END IF;

  -- 6. Map decision to status and validate transition
  CASE p_decision
    WHEN 'approve' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'reject' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'rejected';
        v_valid := true;
      END IF;
    WHEN 'pause' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'paused';
        v_valid := true;
      END IF;
    WHEN 'resume' THEN
      IF v_old_status = 'paused' THEN
        v_new_status := 'active';
        v_valid := true;
      END IF;
    WHEN 'complete' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'completed';
        v_valid := true;
      END IF;
    WHEN 'cancel' THEN
      IF v_old_status IN ('active','paused') THEN
        v_new_status := 'cancelled';
        v_valid := true;
      END IF;
  END CASE;

  IF NOT v_valid THEN
    RAISE EXCEPTION 'Invalid status transition: % -> % is not allowed', v_old_status, p_decision USING ERRCODE = 'check_violation';
  END IF;

  -- 7. Require notes for reject, pause, cancel
  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  -- 8. Update campaign
  UPDATE public.group_campaigns
  SET status        = v_new_status,
      reviewed_by   = v_reviewer,
      reviewed_at   = now(),
      review_notes  = coalesce(trim(p_notes), v_campaign.review_notes),
      updated_at    = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

  -- 9. Audit log
  BEGIN
    SELECT g.name INTO v_group_name FROM public.groups g WHERE g.id = v_campaign.group_id;

    INSERT INTO public.activity_events (
      actor_id,
      actor_role,
      category,
      action_code,
      action_label,
      entity_type,
      entity_id,
      entity_name,
      metadata,
      old_values,
      new_values,
      route,
      source,
      impact
    ) VALUES (
      v_reviewer,
      CASE WHEN v_is_super_admin THEN 'super_admin' WHEN v_is_platform_admin THEN 'admin' ELSE 'group_admin' END,
      'campaigns'::public.activity_category,
      p_decision,
      initcap(p_decision) || ' campaign',
      'campaign'::public.activity_entity_type,
      p_campaign_id,
      v_campaign.title,
      jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
      jsonb_build_object('status', v_old_status::text),
      jsonb_build_object('status', v_new_status::text),
      '/campaigns/' || p_campaign_id,
      'review_campaign RPC',
      jsonb_build_object('severity', 'medium', 'category', 'campaign_review')
    );
  EXCEPTION WHEN OTHERS THEN
    -- Audit insert must not block the main transaction
    NULL;
  END;

  -- 10. Notify campaign creator (best-effort)
  BEGIN
    PERFORM public.create_notification(
      v_campaign.created_by,
      'Campaign ' || initcap(p_decision),
      'Your campaign "' || v_campaign.title || '" has been ' || p_decision || '.',
      '/groups/' || v_campaign.group_id || '/campaigns/' || p_campaign_id
    );
  EXCEPTION WHEN OTHERS THEN
    NULL;
  END;

  RETURN v_campaign;
END;
$$;

-- ============================================================
-- 2. Privilege Hardening
-- ============================================================
REVOKE EXECUTE ON FUNCTION public.review_campaign(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.review_campaign(uuid, text, text) TO authenticated;

-- ============================================================
-- 3. Cleanup old rate limits (keep existing function healthy)
-- ============================================================
-- cleanup_payment_rate_limits already exists from migration 07.
-- Ensure it is also hardened if not already done.
DO $$
BEGIN
  PERFORM public.pg_has_role('authenticated', 'authenticated', 'MEMBER');
  REVOKE EXECUTE ON FUNCTION public.cleanup_payment_rate_limits() FROM PUBLIC, anon;
  GRANT EXECUTE ON FUNCTION public.cleanup_payment_rate_limits() TO authenticated;
EXCEPTION WHEN undefined_function THEN
  NULL;
END;
$$;
