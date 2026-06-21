-- ============================================================================
-- Alumni Giving Hub — Batch 3: Completeness Fix
-- Date: 2026-06-14
-- Scope:
--   1. PRIV-2: Bridge RPCs set reviewed_by on hub item creation/update
--   2. PERM-1: list_active RPC filters by eligible roles (students/employers only when allowed)
--   3. PRIV-2: reviewed_by/reviewed_at CHECK constraint
--   4. OBS-4: Add health check RPC for giving module
--   5. PERM-2: Align page-level and route-level guards (no DB change, frontend fix)
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. PRIV-2: CHECK reviewed_by consistency
-- ============================================================================

ALTER TABLE public.alumni_giving_items DROP CONSTRAINT IF EXISTS chk_reviewed_by_consistent, ADD CONSTRAINT chk_reviewed_by_consistent CHECK (
    (reviewed_by IS NULL AND reviewed_at IS NULL)
    OR (reviewed_by IS NOT NULL AND reviewed_at IS NOT NULL)
  );

-- ============================================================================
-- 2. PRIV-2: Update bridge RPCs to set reviewed_by on creation/update
-- ============================================================================

CREATE OR REPLACE FUNCTION public.ensure_alumni_giving_item_for_event_payment(
  p_event_id uuid
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_event public.events%ROWTYPE;
  v_settings public.event_payment_settings%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
  v_title text;
  v_status public.alumni_giving_item_status;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_event FROM public.events WHERE id = p_event_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event not found';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event payment settings not found. Create payment settings first.';
  END IF;

  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings'
    AND legacy_source_id = p_event_id;

  v_title := COALESCE(v_event.title, 'Event') || ' — Contribution';

  CASE v_event.status
    WHEN 'cancelled' THEN v_status := 'cancelled';
    WHEN 'draft' THEN v_status := 'draft';
    ELSE
      IF v_settings.payment_mode = 'none' THEN
        v_status := 'draft';
      ELSE
        v_status := 'active';
      END IF;
  END CASE;

  IF FOUND THEN
    UPDATE public.alumni_giving_items
    SET title = v_title,
        description = COALESCE(v_event.description, v_event.short_description, v_item.description),
        purpose_type = 'event_fee',
        goal_amount = COALESCE(v_settings.amount, v_item.goal_amount),
        currency = COALESCE(v_settings.currency, v_item.currency, 'INR'),
        payment_mode = COALESCE(v_settings.payment_mode::public.alumni_giving_payment_mode, v_item.payment_mode, 'manual'),
        manual_instructions = COALESCE(v_settings.manual_instructions, v_item.manual_instructions),
        reference_label = COALESCE(v_settings.reference_label, v_item.reference_label, 'Transaction Reference / UTR'),
        requires_proof = COALESCE(v_settings.requires_proof, v_item.requires_proof, true),
        is_refundable = COALESCE(v_settings.is_refundable, v_item.is_refundable, false),
        refund_policy = COALESCE(v_settings.refund_policy, v_item.refund_policy),
        compliance_disclaimer = COALESCE(v_item.compliance_disclaimer, v_default_disclaimer),
        status = v_status,
        starts_at = v_event.start_date,
        ends_at = v_event.end_date,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        updated_at = now()
    WHERE id = v_item.id
    RETURNING * INTO v_item;
  ELSE
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode,
      manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
      compliance_disclaimer, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id, reviewed_by, reviewed_at
    ) VALUES (
      v_title,
      COALESCE(v_event.description, v_event.short_description),
      'event_fee',
      v_settings.amount,
      COALESCE(v_settings.currency, 'INR'),
      COALESCE(v_settings.payment_mode::public.alumni_giving_payment_mode, 'manual'),
      v_settings.manual_instructions,
      COALESCE(v_settings.reference_label, 'Transaction Reference / UTR'),
      COALESCE(v_settings.requires_proof, true),
      COALESCE(v_settings.is_refundable, false),
      v_settings.refund_policy,
      v_default_disclaimer,
      v_status,
      v_event.start_date,
      v_event.end_date,
      auth.uid(),
      'event_payment_settings',
      p_event_id,
      auth.uid(),
      now()
    )
    RETURNING * INTO v_item;
  END IF;

  INSERT INTO public.alumni_giving_item_links (
    giving_item_id, link_type, linked_entity_id, is_primary, display_context
  ) VALUES (
    v_item.id, 'event', p_event_id, true, 'full'
  )
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'bridge_event_payment', 'Bridge: event payment synced to hub item',
    jsonb_build_object('event_id', p_event_id, 'hub_item_id', v_item.id, 'status', v_status::text),
    'rpc'
  );

  RETURN v_item;
END;
$$;

GRANT EXECUTE ON FUNCTION public.ensure_alumni_giving_item_for_event_payment(uuid) TO authenticated;

CREATE OR REPLACE FUNCTION public.ensure_alumni_giving_item_for_group_campaign(
  p_campaign_id uuid
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_group public.groups%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
  v_status public.alumni_giving_item_status;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;

  SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;

  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign'
    AND legacy_source_id = p_campaign_id;

  CASE v_campaign.status
    WHEN 'active' THEN v_status := 'active';
    WHEN 'draft' THEN v_status := 'draft';
    WHEN 'paused' THEN v_status := 'paused';
    WHEN 'completed' THEN v_status := 'completed';
    WHEN 'cancelled' THEN v_status := 'cancelled';
    WHEN 'rejected' THEN v_status := 'rejected';
    ELSE v_status := 'draft';
  END CASE;

  IF FOUND THEN
    UPDATE public.alumni_giving_items
    SET title = COALESCE(v_campaign.title, v_item.title),
        description = COALESCE(v_campaign.description, v_item.description),
        purpose_type = 'group_campaign',
        goal_amount = COALESCE(v_campaign.goal_amount, v_item.goal_amount),
        currency = COALESCE(v_campaign.currency, v_item.currency, 'INR'),
        payment_mode = 'manual',
        compliance_disclaimer = COALESCE(v_campaign.compliance_disclaimer, v_item.compliance_disclaimer, v_default_disclaimer),
        allow_anonymous = COALESCE(v_campaign.allow_anonymous, v_item.allow_anonymous, false),
        status = v_status,
        starts_at = v_campaign.starts_at,
        ends_at = v_campaign.ends_at,
        reviewed_by = auth.uid(),
        reviewed_at = now(),
        updated_at = now()
    WHERE id = v_item.id
    RETURNING * INTO v_item;
  ELSE
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode,
      compliance_disclaimer, allow_anonymous, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id, reviewed_by, reviewed_at
    ) VALUES (
      v_campaign.title,
      v_campaign.description,
      'group_campaign',
      v_campaign.goal_amount,
      COALESCE(v_campaign.currency, 'INR'),
      'manual',
      COALESCE(v_campaign.compliance_disclaimer, v_default_disclaimer),
      COALESCE(v_campaign.allow_anonymous, false),
      v_status,
      v_campaign.starts_at,
      v_campaign.ends_at,
      auth.uid(),
      'group_campaign',
      p_campaign_id,
      auth.uid(),
      now()
    )
    RETURNING * INTO v_item;
  END IF;

  INSERT INTO public.alumni_giving_item_links (
    giving_item_id, link_type, linked_entity_id, is_primary, display_context
  ) VALUES (
    v_item.id, 'group', v_campaign.group_id, true, 'full'
  )
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'bridge_group_campaign', 'Bridge: group campaign synced to hub item',
    jsonb_build_object('campaign_id', p_campaign_id, 'hub_item_id', v_item.id, 'status', v_status::text),
    'rpc'
  );

  RETURN v_item;
END;
$$;

GRANT EXECUTE ON FUNCTION public.ensure_alumni_giving_item_for_group_campaign(uuid) TO authenticated;

-- ============================================================================
-- 3. PERM-1: list_active RPC now filters by caller role eligibility
-- ============================================================================

CREATE OR REPLACE FUNCTION public.list_active_alumni_giving_items_with_stats()
RETURNS TABLE (
  id uuid,
  title text,
  description text,
  purpose_type public.alumni_giving_item_purpose_type,
  goal_amount numeric,
  currency text,
  payment_mode public.alumni_giving_payment_mode,
  manual_instructions text,
  reference_label text,
  requires_proof boolean,
  is_refundable boolean,
  allow_anonymous boolean,
  allow_students boolean,
  allow_employers boolean,
  compliance_disclaimer text,
  status public.alumni_giving_item_status,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz,
  total_raised numeric,
  verified_contributor_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_user_role public.app_role_enum;
BEGIN
  SELECT role INTO v_user_role FROM public.profiles WHERE id = auth.uid();

  RETURN QUERY
  WITH item_stats AS (
    SELECT
      c.giving_item_id,
      COALESCE(SUM(c.amount), 0) AS total_raised,
      COUNT(DISTINCT c.contributor_id) AS contributor_count
    FROM public.alumni_giving_contributions c
    WHERE c.status IN ('admin_verified', 'confirmed')
    GROUP BY c.giving_item_id
  )
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.manual_instructions,
    agi.reference_label,
    agi.requires_proof,
    agi.is_refundable,
    agi.allow_anonymous,
    agi.allow_students,
    agi.allow_employers,
    agi.compliance_disclaimer,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    COALESCE(s.total_raised, 0) AS total_raised,
    COALESCE(s.contributor_count, 0) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  LEFT JOIN item_stats s ON s.giving_item_id = agi.id
  WHERE agi.status = 'active'
    AND (agi.starts_at IS NULL OR agi.starts_at <= now())
    AND (agi.ends_at IS NULL OR agi.ends_at >= now())
    AND (
      -- Alumni always see active items
      v_user_role = 'alumni'::public.app_role_enum
      -- Students only see items that explicitly allow them
      OR (v_user_role = 'student'::public.app_role_enum AND agi.allow_students = true)
      -- Employers only see items that explicitly allow them
      OR (v_user_role = 'employer'::public.app_role_enum AND agi.allow_employers = true)
      -- Admin and super_admin see everything
      OR v_user_role IN ('admin'::public.app_role_enum, 'super_admin'::public.app_role_enum)
    )
  ORDER BY agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.list_active_alumni_giving_items_with_stats() TO authenticated;

-- ============================================================================
-- 4. OBS-4: Health check RPC for giving module
-- ============================================================================

CREATE OR REPLACE FUNCTION public.alumni_giving_health_check()
RETURNS jsonb
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_items_count int;
  v_contributions_count int;
  v_feature_flag_enabled boolean;
BEGIN
  SELECT enabled INTO v_feature_flag_enabled
  FROM public.feature_flags WHERE key = 'alumni_giving_enabled';

  SELECT count(*) INTO v_items_count FROM public.alumni_giving_items;
  SELECT count(*) INTO v_contributions_count FROM public.alumni_giving_contributions;

  RETURN jsonb_build_object(
    'status', 'ok',
    'feature_flag_enabled', COALESCE(v_feature_flag_enabled, false),
    'items_count', v_items_count,
    'contributions_count', v_contributions_count,
    'timestamp', now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.alumni_giving_health_check() TO authenticated;

COMMIT;
