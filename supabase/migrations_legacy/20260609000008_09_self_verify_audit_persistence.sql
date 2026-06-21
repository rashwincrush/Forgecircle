-- ============================================================================
-- P0 FIX: Self-Review / Self-Verify Audit Persistence
-- Branch: main
-- Date: 2026-06-09
-- Problem: RAISE EXCEPTION after audit INSERT rolls back the audit row.
-- Fix: Replace expected business-rule RAISE EXCEPTION with RETURN NULL
--      so the audit persists and the transaction commits safely.
--      The caller (frontend) must check for NULL and surface the error.
-- ============================================================================
-- Affected RPCs:
--   1. verify_event_payment
--   2. confirm_event_payment
--   3. verify_campaign_contribution
--   4. confirm_campaign_contribution
--   5. review_campaign
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. VERIFY_EVENT_PAYMENT — self-verify block returns NULL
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

  -- SELF-VERIFICATION BLOCK: audit persists, then return NULL
  IF auth.uid() = v_record.user_id THEN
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
    RETURN NULL;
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

  IF p_decision = 'verify' THEN
    PERFORM public.log_high_value_payment_alert(
      v_record.id, v_record.event_id, v_record.user_id, v_record.amount, auth.uid()
    );
  END IF;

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
-- 2. CONFIRM_EVENT_PAYMENT — self-confirmation block returns NULL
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

  -- SELF-CONFIRMATION BLOCK: audit persists, then return NULL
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
    RETURN NULL;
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
-- 3. VERIFY_CAMPAIGN_CONTRIBUTION — self-verify block returns NULL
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

  -- SELF-VERIFICATION BLOCK: audit persists, then return NULL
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
    RETURN NULL;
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
-- 4. CONFIRM_CAMPAIGN_CONTRIBUTION — self-confirmation block returns NULL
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

  -- SELF-CONFIRMATION BLOCK: audit persists, then return NULL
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
    RETURN NULL;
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
-- 5. REVIEW_CAMPAIGN — self-review block: add audit + return NULL
-- ============================================================================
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
  v_group_name text;
BEGIN
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;

  v_is_super_admin := public.is_super_admin(v_reviewer);
  v_is_platform_admin := public.is_platform_admin(v_reviewer) OR public.app_is_admin_of(v_reviewer);
  v_is_group_admin := public.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT (v_is_super_admin OR v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group admin or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- SELF-REVIEW BLOCK: audit persists, then return NULL (super_admin can override)
  IF v_campaign.created_by = v_reviewer AND NOT v_is_super_admin THEN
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
        'self_review_attempt_blocked',
        'Self-review attempt blocked',
        'campaign'::public.activity_entity_type,
        p_campaign_id,
        v_campaign.title,
        jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision, 'reviewer_is_super_admin', v_is_super_admin),
        jsonb_build_object('status', v_old_status::text),
        jsonb_build_object('status', v_old_status::text, 'blocked_reason', 'Self-review not permitted'),
        '/campaigns/' || p_campaign_id,
        'review_campaign RPC',
        jsonb_build_object('severity', 'high', 'category', 'campaign_review')
      );
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
    RETURN NULL;
  END IF;

  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision. Allowed: approve, reject, pause, resume, complete, cancel' USING ERRCODE = 'check_violation';
  END IF;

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

  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  UPDATE public.group_campaigns
  SET status        = v_new_status,
      reviewed_by   = v_reviewer,
      reviewed_at   = now(),
      review_notes  = coalesce(trim(p_notes), v_campaign.review_notes),
      updated_at    = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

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
    NULL;
  END;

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

COMMIT;
