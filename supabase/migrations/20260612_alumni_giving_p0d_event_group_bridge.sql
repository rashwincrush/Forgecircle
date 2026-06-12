-- ============================================================================
-- P0D: Alumni Giving Hub — Legacy Bridge (Event Payment + Group Campaign)
-- Branch: feature/alumni-giving-hub-p0d
-- Date: 2026-06-12
-- Scope:
--   - Add legacy_source columns for idempotency
--   - Bridge RPC: event payment settings -> hub item
--   - Bridge RPC: group campaign -> hub item
-- Rules:
--   - No historical backfill.
--   - Legacy tables untouched.
--   - Bridge is idempotent.
--   - Bridge failures do not block legacy writes.
--   - All RPCs SECURITY DEFINER with search_path = public.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Add legacy source tracking to alumni_giving_items
-- ============================================================================

ALTER TABLE public.alumni_giving_items
  ADD COLUMN IF NOT EXISTS legacy_source_type text,
  ADD COLUMN IF NOT EXISTS legacy_source_id uuid;

CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_items_legacy
  ON public.alumni_giving_items(legacy_source_type, legacy_source_id)
  WHERE legacy_source_type IS NOT NULL AND legacy_source_id IS NOT NULL;

-- ============================================================================
-- 2. ensure_alumni_giving_item_for_event_payment
-- Idempotently creates/updates a hub item linked to an event.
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
  -- 1. Load event
  SELECT * INTO v_event FROM public.events WHERE id = p_event_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event not found';
  END IF;

  -- 2. Load payment settings
  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Event payment settings not found. Create payment settings first.';
  END IF;

  -- 3. Check for existing hub item
  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings'
    AND legacy_source_id = p_event_id;

  -- Build title
  v_title := COALESCE(v_event.title, 'Event') || ' — Contribution';

  -- Map event status to hub item status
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
    -- Update existing hub item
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
        updated_at = now()
    WHERE id = v_item.id
    RETURNING * INTO v_item;
  ELSE
    -- Create new hub item
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode,
      manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
      compliance_disclaimer, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id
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
      p_event_id
    )
    RETURNING * INTO v_item;
  END IF;

  -- 4. Ensure link exists
  INSERT INTO public.alumni_giving_item_links (
    giving_item_id, link_type, linked_entity_id, is_primary, display_context
  ) VALUES (
    v_item.id, 'event', p_event_id, true, 'full'
  )
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;

  -- 5. Audit log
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

-- ============================================================================
-- 3. ensure_alumni_giving_item_for_group_campaign
-- Idempotently creates/updates a hub item linked to a group campaign.
-- ============================================================================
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
  -- 1. Load campaign
  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;

  -- 2. Load group
  SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;

  -- 3. Check for existing hub item
  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign'
    AND legacy_source_id = p_campaign_id;

  -- Map campaign status to hub item status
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
        updated_at = now()
    WHERE id = v_item.id
    RETURNING * INTO v_item;
  ELSE
    INSERT INTO public.alumni_giving_items (
      title, description, purpose_type, goal_amount, currency, payment_mode,
      compliance_disclaimer, allow_anonymous, status, starts_at, ends_at, created_by,
      legacy_source_type, legacy_source_id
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
      p_campaign_id
    )
    RETURNING * INTO v_item;
  END IF;

  -- 4. Ensure link exists
  INSERT INTO public.alumni_giving_item_links (
    giving_item_id, link_type, linked_entity_id, is_primary, display_context
  ) VALUES (
    v_item.id, 'group', v_campaign.group_id, true, 'full'
  )
  ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;

  -- 5. Audit log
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

COMMIT;
