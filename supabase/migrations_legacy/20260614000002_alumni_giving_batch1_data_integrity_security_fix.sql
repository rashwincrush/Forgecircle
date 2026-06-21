-- ============================================================================
-- Alumni Giving Hub — Batch 1: Data Integrity + Security Fixes
-- Date: 2026-06-14
-- Scope:
--   1. P1: Enforce verified_by/verified_at NOT NULL for confirmed contributions
--   2. P2: Add admin guards to legacy bridge RPCs
--   3. P2: Add rate limiting on contribution submission
--   4. P2: Preserve audit events on profile deletion (SET NULL vs CASCADE)
-- Rules:
--   - All changes are reversible.
--   - No legacy tables touched.
--   - Bridge RPCs updated with CREATE OR REPLACE.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. P1: Data Integrity — Confirmed contributions MUST have verifier
-- ============================================================================

-- Add CHECK constraint: if status = 'confirmed', verified_by and verified_at must be set
ALTER TABLE public.alumni_giving_contributions DROP CONSTRAINT IF EXISTS chk_confirmed_requires_verification, ADD CONSTRAINT chk_confirmed_requires_verification CHECK (
    status != 'confirmed'
    OR (verified_by IS NOT NULL AND verified_at IS NOT NULL)
  );

-- Add CHECK constraint: if status = 'admin_verified', verified_by and verified_at must be set
ALTER TABLE public.alumni_giving_contributions DROP CONSTRAINT IF EXISTS chk_admin_verified_requires_verification, ADD CONSTRAINT chk_admin_verified_requires_verification CHECK (
    status != 'admin_verified'
    OR (verified_by IS NOT NULL AND verified_at IS NOT NULL)
  );

-- ============================================================================
-- 2. P2: Audit Trail Preservation — Change actor_id from CASCADE to SET NULL
-- ============================================================================

-- Note: This requires dropping and re-adding the FK because ALTER FK
-- does not support changing ON DELETE behavior in PostgreSQL.
-- The actor_id column must become nullable to support SET NULL.

ALTER TABLE public.alumni_giving_audit_events
  ALTER COLUMN actor_id DROP NOT NULL;

ALTER TABLE public.alumni_giving_audit_events
  DROP CONSTRAINT IF EXISTS alumni_giving_audit_events_actor_id_fkey;

ALTER TABLE public.alumni_giving_audit_events DROP CONSTRAINT IF EXISTS alumni_giving_audit_events_actor_id_fkey, ADD CONSTRAINT alumni_giving_audit_events_actor_id_fkey FOREIGN KEY (actor_id) REFERENCES public.profiles(id) ON DELETE SET NULL;

-- ============================================================================
-- 3. P2: Rate Limiting — Contribution submission throttle
-- ============================================================================

-- Simple per-user rate limit table (no external dependencies)
CREATE TABLE IF NOT EXISTS public.alumni_giving_rate_limits (
  user_id uuid PRIMARY KEY REFERENCES public.profiles(id) ON DELETE CASCADE,
  last_submission_at timestamptz NOT NULL DEFAULT now(),
  submission_count int NOT NULL DEFAULT 0,
  window_start timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- 4. P2: Security — Add admin guards to legacy bridge RPCs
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
  -- Defense-in-depth: reject non-admin callers
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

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
  -- Defense-in-depth: reject non-admin callers
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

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

-- ============================================================================
-- 5. P2: Rate Limiting — Add throttle check to submit RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.submit_alumni_giving_contribution(
  p_giving_item_id uuid,
  p_amount numeric,
  p_proof_reference text,
  p_is_anonymous boolean DEFAULT false,
  p_contributor_note text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS public.alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_existing public.alumni_giving_contributions%ROWTYPE;
  v_rate public.alumni_giving_rate_limits%ROWTYPE;
  v_max_per_minute int := 3;  -- Max 3 submissions per minute
  v_window_minutes int := 1;
BEGIN
  -- 1. Feature flag gate
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'alumni_giving_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Alumni Giving is not enabled';
  END IF;

  -- 2. Rate limit check
  SELECT * INTO v_rate
  FROM public.alumni_giving_rate_limits
  WHERE user_id = auth.uid();

  IF FOUND THEN
    -- Reset window if expired
    IF v_rate.window_start < now() - (v_window_minutes || ' minutes')::interval THEN
      v_rate.submission_count := 0;
      v_rate.window_start := now();
    END IF;

    -- Check limit
    IF v_rate.submission_count >= v_max_per_minute THEN
      RAISE EXCEPTION 'Rate limit exceeded. Please wait before submitting another contribution.';
    END IF;
  END IF;

  -- 3. Eligibility check
  IF NOT public.can_user_contribute_to_item(auth.uid(), p_giving_item_id) THEN
    RAISE EXCEPTION 'You are not eligible to contribute to this item. Only approved alumni can contribute unless the item explicitly allows other roles.';
  END IF;

  -- 4. Load item
  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_giving_item_id;

  -- 5. Validate amount
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Amount must be greater than 0';
  END IF;

  -- 6. Mock mode guard
  IF v_item.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock contributions are not allowed in production';
  END IF;

  -- 7. Anonymous check
  IF p_is_anonymous = true AND v_item.allow_anonymous = false THEN
    RAISE EXCEPTION 'This item does not allow anonymous contributions';
  END IF;

  -- 8. Check for existing active contribution
  SELECT * INTO v_existing
  FROM public.alumni_giving_contributions
  WHERE giving_item_id = p_giving_item_id
    AND contributor_id = auth.uid()
    AND status IN ('pending', 'payment_submitted', 'admin_verified', 'confirmed');

  IF FOUND THEN
    -- Update existing with new proof
    UPDATE public.alumni_giving_contributions
    SET amount = p_amount,
        proof_reference = p_proof_reference,
        contributor_note = COALESCE(p_contributor_note, contributor_note),
        proof_upload_url = COALESCE(p_proof_upload_url, proof_upload_url),
        status = 'payment_submitted',
        is_anonymous = p_is_anonymous,
        submitted_at = now(),
        updated_at = now()
    WHERE id = v_existing.id
    RETURNING * INTO v_contribution;
  ELSE
    INSERT INTO public.alumni_giving_contributions (
      giving_item_id, contributor_id, amount, currency, status,
      is_anonymous, contributor_note, proof_reference, proof_upload_url, submitted_at
    ) VALUES (
      p_giving_item_id, auth.uid(), p_amount, v_item.currency, 'payment_submitted',
      p_is_anonymous, p_contributor_note, p_proof_reference, p_proof_upload_url, now()
    )
    RETURNING * INTO v_contribution;
  END IF;

  -- 9. Update rate limit
  IF v_rate.user_id IS NOT NULL THEN
    UPDATE public.alumni_giving_rate_limits
    SET submission_count = submission_count + 1,
        last_submission_at = now()
    WHERE user_id = auth.uid();
  ELSE
    INSERT INTO public.alumni_giving_rate_limits (user_id, submission_count, last_submission_at, window_start)
    VALUES (auth.uid(), 1, now(), now());
  END IF;

  -- 10. Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, new_values, source
  ) VALUES (
    p_giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_submitted', 'Contribution submitted',
    jsonb_build_object('amount', p_amount, 'currency', v_item.currency, 'status', 'payment_submitted'),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;

GRANT EXECUTE ON FUNCTION public.submit_alumni_giving_contribution(uuid, numeric, text, boolean, text, text) TO authenticated;

-- ============================================================================
-- 6. Privilege cleanup for new rate limit table
-- ============================================================================

ALTER TABLE public.alumni_giving_rate_limits ENABLE ROW LEVEL SECURITY;

CREATE POLICY "agrl_select_own"
  ON public.alumni_giving_rate_limits
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

COMMIT;
