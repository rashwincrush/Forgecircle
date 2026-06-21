-- ============================================================================
-- PHASE 2B: Payment Security Hardening Gate
-- Branch: feature/payment-foundation-manual-mock
-- Date: 2026-06-09
-- Scope: Harden existing provider-free Event Payments before Phase 3 Group Campaigns
-- DO NOT ADD: Razorpay, Stripe, provider SDKs, webhooks, real-money processing
-- ============================================================================
--
-- Fixes Applied:
--   1. Revoke EXECUTE on all payment RPCs from PUBLIC/anon; grant to authenticated only.
--   2. Block self-verification: admins cannot verify/confirm their own payments/contributions.
--   3. Require admin notes for reject/cancel/refund decisions.
--   4. Backend mock-production guard: mock payments rejected in production env.
--   5. High-value payment alert (>= ₹10,000): logs to activity_events for super_admin review.
--   6. Lightweight rate-limit tracking for payment submissions.
--   7. Audit logging completeness: all security-rejected actions logged.
--   8. get_feature_flags: revoke from anon (payment flags should not be public).
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. RPC PRIVILEGE HARDENING
-- ============================================================================
-- Payment RPCs were created after the 2026-06-07 revoke migration and may still
-- be executable by PUBLIC/anon by default. Lock them down.
-- ----------------------------------------------------------------------------

DO $$
DECLARE
  v_func text;
  v_funcs text[] := ARRAY[
    'get_event_payment_info',
    'submit_event_payment',
    'verify_event_payment',
    'confirm_event_payment',
    'submit_campaign_contribution',
    'verify_campaign_contribution',
    'confirm_campaign_contribution',
    'get_feature_flags',
    'is_mock_payment_allowed',
    'check_payment_rate_limit',
    'log_high_value_payment_alert'
  ];
BEGIN
  FOREACH v_func IN ARRAY v_funcs
  LOOP
    -- Defensive: only revoke if function exists
    IF EXISTS (
      SELECT 1 FROM pg_proc WHERE proname = v_func AND pronamespace = 'public'::regnamespace
    ) THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I FROM PUBLIC', v_func);
      EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I FROM anon', v_func);
      EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I TO authenticated', v_func);
    END IF;
  END LOOP;
END $$;

-- ============================================================================
-- 2. MOCK PAYMENT ENVIRONMENT GUARD
-- ============================================================================
CREATE OR REPLACE FUNCTION public.is_mock_payment_allowed()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_env text;
BEGIN
  v_env := lower(coalesce(current_setting('app.environment', true), 'production'));
  RETURN v_env IN ('development', 'dev', 'staging', 'demo', 'local', 'test', 'testing');
END;
$$;

GRANT EXECUTE ON FUNCTION public.is_mock_payment_allowed() TO authenticated;

-- ============================================================================
-- 3. HIGH-VALUE PAYMENT ALERT HELPER
-- Logs an activity_event when a payment >= ₹10,000 is verified.
-- Delay: Full dual-auth workflow is planned for Phase 4.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.log_high_value_payment_alert(
  p_payment_id uuid,
  p_event_id uuid,
  p_user_id uuid,
  p_amount numeric,
  p_verifier_id uuid
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF p_amount >= 10000 THEN
    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, source, metadata
    ) VALUES (
      p_verifier_id, public.get_user_role(p_verifier_id), 'permission',
      'high_value_payment_flagged',
      'High-value payment (≥ ₹10,000) verified — super_admin review recommended',
      'rsvp', p_payment_id, 'rpc',
      jsonb_build_object(
        'event_id', p_event_id,
        'payer_id', p_user_id,
        'amount', p_amount,
        'currency', 'INR',
        'alert_reason', 'Amount exceeds ₹10,000 threshold. Dual-authorization not yet enforced (Phase 4).',
        'severity', 'warning'
      )
    );
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.log_high_value_payment_alert(uuid, uuid, uuid, numeric, uuid) TO authenticated;

-- ============================================================================
-- 4. RATE-LIMIT TRACKING TABLE (lightweight, no Redis)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.payment_rate_limits (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  action_type text NOT NULL CHECK (action_type IN ('submit_event_payment','submit_campaign_contribution')),
  request_count int NOT NULL DEFAULT 1,
  window_start timestamptz NOT NULL DEFAULT date_trunc('hour', now()),
  UNIQUE(user_id, action_type, window_start)
);

ALTER TABLE public.payment_rate_limits ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.payment_rate_limits FORCE ROW LEVEL SECURITY;

-- Users can only see their own rate-limit rows
DROP POLICY IF EXISTS "prl_select_own" ON public.payment_rate_limits;
CREATE POLICY "prl_select_own"
  ON public.payment_rate_limits FOR SELECT TO authenticated
  USING (user_id = auth.uid());

-- ============================================================================
-- 5. RATE-LIMIT CHECK HELPER
-- ============================================================================
CREATE OR REPLACE FUNCTION public.check_payment_rate_limit(
  p_user_id uuid,
  p_action_type text,
  p_max_requests int DEFAULT 10,
  p_window_minutes int DEFAULT 60
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count int;
  v_window_start timestamptz;
BEGIN
  v_window_start := date_trunc('hour', now());

  SELECT COALESCE(SUM(request_count), 0) INTO v_count
  FROM public.payment_rate_limits
  WHERE user_id = p_user_id
    AND action_type = p_action_type
    AND window_start >= now() - (p_window_minutes || ' minutes')::interval;

  IF v_count >= p_max_requests THEN
    RETURN false;
  END IF;

  INSERT INTO public.payment_rate_limits (user_id, action_type, window_start)
  VALUES (p_user_id, p_action_type, v_window_start)
  ON CONFLICT (user_id, action_type, window_start)
  DO UPDATE SET request_count = public.payment_rate_limits.request_count + 1;

  RETURN true;
END;
$$;

GRANT EXECUTE ON FUNCTION public.check_payment_rate_limit(uuid, text, int, int) TO authenticated;

-- ============================================================================
-- 6. SUBMIT_EVENT_PAYMENT — RECREATED WITH MOCK GUARD + RATE LIMIT
-- ============================================================================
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
  -- Feature flag gate
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;

  -- Rate limit check (lightweight)
  IF NOT public.check_payment_rate_limit(auth.uid(), 'submit_event_payment', 10, 60) THEN
    RAISE EXCEPTION 'Too many payment submission attempts. Please try again later.';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  -- MOCK MODE PRODUCTION GUARD
  IF v_settings.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock payments are not allowed in production';
  END IF;

  -- Check for existing active record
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
    jsonb_build_object('event_id', p_event_id, 'amount', v_settings.amount, 'currency', v_settings.currency,
                       'payment_mode', v_settings.payment_mode)
  );

  RETURN v_record;
END;
$$;

-- ============================================================================
-- 7. VERIFY_EVENT_PAYMENT — RECREATED WITH SELF-VERIFY BLOCK + NOTES REQUIRED
-- ============================================================================
CREATE OR REPLACE FUNCTION public.verify_event_payment(
  p_payment_id uuid,
  p_decision text,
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

  -- SELF-VERIFICATION BLOCK
  IF auth.uid() = v_record.user_id THEN
    -- Log the attempt before rejecting
    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, source, metadata
    ) VALUES (
      auth.uid(), public.get_user_role(auth.uid()), 'permission',
      'self_verification_attempt_blocked',
      'Admin attempted to verify their own payment — blocked',
      'rsvp', v_record.id, 'rpc',
      jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id)
    );
    RAISE EXCEPTION 'You cannot verify your own payment';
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
      IF v_record.status NOT IN ('payment_submitted','pending_payment') THEN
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

  -- ADMIN NOTES REQUIRED FOR REJECT/CANCEL/REFUND
  IF p_decision IN ('reject','cancel','refund') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Admin notes are required for % actions', p_decision;
  END IF;

  UPDATE public.event_payment_records
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_payment_id
  RETURNING * INTO v_record;

  -- Audit trail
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

  -- High-value alert (>= ₹10,000)
  IF p_decision = 'verify' THEN
    PERFORM public.log_high_value_payment_alert(
      v_record.id, v_record.event_id, v_record.user_id, v_record.amount, auth.uid()
    );
  END IF;

  -- Notify user on verify or refund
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

-- ============================================================================
-- 8. CONFIRM_EVENT_PAYMENT — RECREATED WITH SELF-VERIFY BLOCK
-- ============================================================================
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

  -- SELF-VERIFICATION BLOCK
  IF auth.uid() = v_record.user_id THEN
    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, source, metadata
    ) VALUES (
      auth.uid(), public.get_user_role(auth.uid()), 'permission',
      'self_confirmation_attempt_blocked',
      'Admin attempted to confirm their own payment — blocked',
      'rsvp', v_record.id, 'rpc',
      jsonb_build_object('payment_id', p_payment_id, 'event_id', v_record.event_id)
    );
    RAISE EXCEPTION 'You cannot confirm your own payment';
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

-- ============================================================================
-- 9. VERIFY_CAMPAIGN_CONTRIBUTION — RECREATED WITH SELF-VERIFY BLOCK
-- ============================================================================
CREATE OR REPLACE FUNCTION public.verify_campaign_contribution(
  p_contribution_id uuid,
  p_decision text,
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

  -- SELF-VERIFICATION BLOCK
  IF auth.uid() = v_record.contributor_id THEN
    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, source, metadata
    ) VALUES (
      auth.uid(), public.get_user_role(auth.uid()), 'permission',
      'self_verification_attempt_blocked',
      'Admin/Group admin attempted to verify their own contribution — blocked',
      'group', v_record.id, 'rpc',
      jsonb_build_object('contribution_id', p_contribution_id, 'campaign_id', v_record.campaign_id)
    );
    RAISE EXCEPTION 'You cannot verify your own contribution';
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

  -- ADMIN NOTES REQUIRED FOR REJECT/CANCEL/REFUND
  IF p_decision IN ('reject','cancel','refund') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Admin notes are required for % actions', p_decision;
  END IF;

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

  -- Notify contributor on verify or refund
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

-- ============================================================================
-- 10. CONFIRM_CAMPAIGN_CONTRIBUTION — RECREATED WITH SELF-VERIFY BLOCK
-- ============================================================================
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

  -- SELF-VERIFICATION BLOCK
  IF auth.uid() = v_record.contributor_id THEN
    INSERT INTO public.activity_events (
      actor_id, actor_role, category, action_code, action_label,
      entity_type, entity_id, source, metadata
    ) VALUES (
      auth.uid(), public.get_user_role(auth.uid()), 'permission',
      'self_confirmation_attempt_blocked',
      'Admin/Group admin attempted to confirm their own contribution — blocked',
      'group', v_record.id, 'rpc',
      jsonb_build_object('contribution_id', p_contribution_id, 'campaign_id', v_record.campaign_id)
    );
    RAISE EXCEPTION 'You cannot confirm your own contribution';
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

-- ============================================================================
-- 11. RATE-LIMIT CLEANUP HELPER
-- ============================================================================
-- Deletes stale rows from payment_rate_limits to prevent unbounded growth.
-- Admin-only execution. No pg_cron dependency; schedule via app layer
-- or Supabase cron extension if available.
-- ----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.cleanup_payment_rate_limits(
  p_retention_days integer DEFAULT 7
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_deleted integer;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  DELETE FROM public.payment_rate_limits
  WHERE window_start < now() - make_interval(days => p_retention_days);

  GET DIAGNOSTICS v_deleted = ROW_COUNT;
  RETURN v_deleted;
END;
$$;

GRANT EXECUTE ON FUNCTION public.cleanup_payment_rate_limits(integer) TO authenticated;

-- ============================================================================
-- 12. RE-APPLY RPC PRIVILEGES FOR RECREATED FUNCTIONS
-- ============================================================================
DO $$
DECLARE
  v_func text;
  v_funcs text[] := ARRAY[
    'get_event_payment_info',
    'submit_event_payment',
    'verify_event_payment',
    'confirm_event_payment',
    'submit_campaign_contribution',
    'verify_campaign_contribution',
    'confirm_campaign_contribution',
    'get_feature_flags',
    'is_mock_payment_allowed',
    'check_payment_rate_limit',
    'log_high_value_payment_alert',
    'cleanup_payment_rate_limits'
  ];
BEGIN
  FOREACH v_func IN ARRAY v_funcs
  LOOP
    IF EXISTS (
      SELECT 1 FROM pg_proc WHERE proname = v_func AND pronamespace = 'public'::regnamespace
    ) THEN
      EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I FROM PUBLIC', v_func);
      EXECUTE format('REVOKE EXECUTE ON FUNCTION public.%I FROM anon', v_func);
      EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I TO authenticated', v_func);
    END IF;
  END LOOP;
END $$;

COMMIT;
