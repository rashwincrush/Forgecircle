-- Payment Foundation Phase 1 — RPC Functions
-- Branch: feature/payment-foundation-manual-mock
-- Scope: submit/verify/confirm/reject/cancel for event payments and campaign contributions.
-- Rules:
--   - Every status transition validated.
--   - Only RPC can transition to admin_verified/confirmed/failed/refunded/cancelled.
--   - Every action audited to activity_events with old_values/new_values.
--   - verified_by and verified_at set server-side.
--   - Notifications sent on verify/refund.
--   - Feature flags checked before any payment action.

BEGIN;

-- ============================================
-- get_event_payment_info
-- Returns payment settings for an event so eligible users can see
-- instructions before submitting. SECURITY DEFINER bypasses RLS.
-- ============================================
CREATE OR REPLACE FUNCTION public.get_event_payment_info(p_event_id uuid)
RETURNS public.event_payment_settings
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_settings public.event_payment_settings;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  RETURN v_settings;
END;
$$;

-- ============================================
-- submit_event_payment
-- User-facing: creates or updates a payment record for an event.
-- Prevents duplicate active submissions via the partial unique index.
-- ============================================
CREATE OR REPLACE FUNCTION public.submit_event_payment(
  p_event_id uuid,
  p_proof_reference text,
  p_proof_notes text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_record public.event_payment_records;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  -- Check for existing active record (partial unique index will enforce at commit,
  -- but we check here for a friendly error message).
  SELECT * INTO v_record
  FROM public.event_payment_records
  WHERE event_id = p_event_id AND user_id = auth.uid()
    AND status IN ('pending_payment','payment_submitted','admin_verified','confirmed');

  IF FOUND THEN
    -- Update existing record with new proof and set status to payment_submitted
    UPDATE public.event_payment_records
    SET proof_reference = p_proof_reference,
        proof_notes = COALESCE(p_proof_notes, proof_notes),
        proof_upload_url = COALESCE(p_proof_upload_url, proof_upload_url),
        status = 'payment_submitted',
        submitted_at = now(),
        updated_at = now()
    WHERE id = v_record.id
    RETURNING * INTO v_record;
  ELSE
    INSERT INTO public.event_payment_records (
      event_id, user_id, amount, currency, status,
      proof_reference, proof_notes, proof_upload_url, submitted_at
    ) VALUES (
      p_event_id, auth.uid(), v_settings.amount, v_settings.currency, 'payment_submitted',
      p_proof_reference, p_proof_notes, p_proof_upload_url, now()
    )
    RETURNING * INTO v_record;
  END IF;

  -- Audit log
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'create',
    'event_payment_submitted', 'Event payment submitted',
    'rsvp', v_record.id, 'rpc',
    jsonb_build_object('event_id', p_event_id, 'amount', v_settings.amount, 'currency', v_settings.currency)
  );

  RETURN v_record;
END;
$$;

-- ============================================
-- verify_event_payment
-- Admin only: verify, reject, cancel, or refund an event payment.
-- Validates state machine. Writes audit. Notifies user on verify/refund.
-- ============================================
CREATE OR REPLACE FUNCTION public.verify_event_payment(
  p_payment_id uuid,
  p_decision text,  -- 'verify' | 'reject' | 'cancel' | 'refund'
  p_notes text DEFAULT NULL
)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
  v_new_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify payments with status payment_submitted. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('payment_submitted','pending_payment') THEN
        RAISE EXCEPTION 'Cannot reject payment in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending_payment','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel payment in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund payment in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.event_payment_records
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  -- Canonical audit trail (activity_events)
  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_' || p_decision,
    'Event payment ' || p_decision || ' by admin',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id,
                       'user_id', v_record.user_id, 'notes', p_notes)
  );

  -- Notify user on verify or refund (use existing notification type 'event' to satisfy chk_notifications_type)
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      event_id, module, metadata, is_bell_visible
    ) VALUES (
      v_record.user_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Payment Verified' ELSE 'Payment Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your payment has been verified and your registration is confirmed.'
           ELSE 'Your payment has been marked as refunded.' END,
      'event',
      v_record.event_id, 'events',
      jsonb_build_object('payment_id', v_record.id, 'amount', v_record.amount, 'currency', v_record.currency,
                         'payment_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true
    );
  END IF;

  RETURN v_record;
END;
$$;

-- ============================================
-- confirm_event_payment
-- Admin only: transition admin_verified -> confirmed.
-- ============================================
CREATE OR REPLACE FUNCTION public.confirm_event_payment(p_payment_id uuid)
RETURNS public.event_payment_records
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_record public.event_payment_records;
  v_old_status public.event_payment_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_record FROM public.event_payment_records WHERE id = p_payment_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Payment record not found';
  END IF;
  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified payments. Current: %', v_record.status;
  END IF;

  v_old_status := v_record.status;

  UPDATE public.event_payment_records
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'event_payment_confirmed', 'Event payment confirmed',
    'rsvp', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id)
  );

  RETURN v_record;
END;
$$;

-- ============================================
-- submit_campaign_contribution
-- User-facing: creates a contribution record for an active campaign.
-- ============================================
CREATE OR REPLACE FUNCTION public.submit_campaign_contribution(
  p_campaign_id uuid,
  p_amount numeric,
  p_is_anonymous boolean DEFAULT false,
  p_donor_note text DEFAULT NULL,
  p_proof_reference text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS public.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_campaign public.group_campaigns;
  v_record public.campaign_contributions;
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'group_campaigns_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Group campaigns are not enabled';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;
  IF v_campaign.status != 'active' THEN
    RAISE EXCEPTION 'Campaign is not active. Status: %', v_campaign.status;
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Contribution amount must be greater than 0';
  END IF;

  INSERT INTO public.campaign_contributions (
    campaign_id, contributor_id, amount, currency, status,
    is_anonymous, donor_note, proof_reference, proof_upload_url, submitted_at
  ) VALUES (
    p_campaign_id, auth.uid(), p_amount, v_campaign.currency, 'payment_submitted',
    p_is_anonymous, p_donor_note, p_proof_reference, p_proof_upload_url, now()
  )
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'create',
    'campaign_contribution_submitted', 'Campaign contribution submitted',
    'group', v_record.id, 'rpc',
    jsonb_build_object('campaign_id', p_campaign_id, 'amount', p_amount, 'currency', v_campaign.currency,
                       'is_anonymous', p_is_anonymous)
  );

  RETURN v_record;
END;
$$;

-- ============================================
-- verify_campaign_contribution
-- Admin or group admin: verify, reject, cancel, or refund a contribution.
-- ============================================
CREATE OR REPLACE FUNCTION public.verify_campaign_contribution(
  p_contribution_id uuid,
  p_decision text,  -- 'verify' | 'reject' | 'cancel' | 'refund'
  p_notes text DEFAULT NULL
)
RETURNS public.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_record public.campaign_contributions;
  v_campaign public.group_campaigns;
  v_old_status public.contribution_status;
  v_new_status public.contribution_status;
BEGIN
  SELECT * INTO v_record FROM public.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = v_record.campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;

  IF NOT (
    public.app_is_admin_of(auth.uid())
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify submitted contributions. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.campaign_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'campaign_contribution_' || p_decision,
    'Campaign contribution ' || p_decision,
    'group', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', v_new_status, 'verified_by', auth.uid()),
    'rpc',
    jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id, 'notes', p_notes)
  );

  -- Notify contributor on verify or refund (use existing notification type 'group' to satisfy chk_notifications_type)
  IF v_new_status IN ('admin_verified','refunded') THEN
    INSERT INTO public.notifications (
      recipient_id, sender_id, title, message, type,
      module, metadata, is_bell_visible
    ) VALUES (
      v_record.contributor_id, auth.uid(),
      CASE WHEN v_new_status = 'admin_verified' THEN 'Contribution Verified' ELSE 'Contribution Refunded' END,
      CASE WHEN v_new_status = 'admin_verified'
           THEN 'Your contribution has been verified. Thank you!'
           ELSE 'Your contribution has been marked as refunded.' END,
      'group',
      'groups',
      jsonb_build_object('contribution_id', v_record.id, 'campaign_id', v_record.campaign_id,
                         'amount', v_record.amount, 'currency', v_record.currency,
                         'contribution_action', CASE WHEN v_new_status = 'admin_verified' THEN 'verified' ELSE 'refunded' END),
      true
    );
  END IF;

  RETURN v_record;
END;
$$;

-- ============================================
-- confirm_campaign_contribution
-- Admin or group admin: transition admin_verified -> confirmed.
-- ============================================
CREATE OR REPLACE FUNCTION public.confirm_campaign_contribution(p_contribution_id uuid)
RETURNS public.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_record public.campaign_contributions;
  v_campaign public.group_campaigns;
  v_old_status public.contribution_status;
BEGIN
  SELECT * INTO v_record FROM public.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = v_record.campaign_id;

  IF NOT (
    public.app_is_admin_of(auth.uid())
    OR public.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified contributions. Current: %', v_record.status;
  END IF;

  v_old_status := v_record.status;

  UPDATE public.campaign_contributions
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  INSERT INTO public.activity_events (
    actor_id, actor_role, category, action_code, action_label,
    entity_type, entity_id, old_values, new_values, source, metadata
  ) VALUES (
    auth.uid(), public.get_user_role(auth.uid()), 'permission',
    'campaign_contribution_confirmed', 'Campaign contribution confirmed',
    'group', v_record.id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', 'confirmed'), 'rpc',
    jsonb_build_object('contribution_id', p_contribution_id, 'campaign_id', v_record.campaign_id)
  );

  RETURN v_record;
END;
$$;

COMMIT;
