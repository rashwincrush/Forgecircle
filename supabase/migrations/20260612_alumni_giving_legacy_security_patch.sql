-- ============================================================================
-- P0A: Legacy Financial RPC Security Hardening
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: Patch existing event payment and campaign contribution RPCs
-- to close role leakage and eligibility gaps discovered in audit.
-- Rules:
--   - Blocked users cannot submit payments or contributions.
--   - Rejected profiles cannot submit payments or contributions.
--   - Pending profiles cannot submit payments or contributions.
--   - Default eligibility: approved alumni only.
--   - Group membership enforced for campaign contributions.
--   - Anonymous contributions only allowed when item/campaign allows.
--   - Do NOT break existing flows; keep behind feature flags.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Helper: assert_approved_alumni_or_eligible_role
-- ============================================================================
CREATE OR REPLACE FUNCTION public.assert_approved_alumni_or_eligible_role(p_user_id uuid)
RETURNS void
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_profile public.profiles%ROWTYPE;
BEGIN
  SELECT * INTO v_profile FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found';
  END IF;

  -- Blocked / inactive
  IF v_profile.is_active = false THEN
    RAISE EXCEPTION 'Your account is blocked and cannot perform this action';
  END IF;

  -- Rejected
  IF v_profile.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected and cannot perform this action';
  END IF;

  -- Pending
  IF v_profile.approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval. Please wait for admin approval before contributing.';
  END IF;

  -- Role eligibility: approved alumni ONLY by default.
  -- Students and employers are blocked unless explicitly allowed by the specific item/campaign.
  -- Admin, super_admin, and mentor roles cannot contribute by default.
  -- Admin/super_admin may still verify/confirm/reject through admin-only RPCs.
  IF v_profile.role != 'alumni'::public.app_role_enum THEN
    RAISE EXCEPTION 'Contributions are restricted to approved alumni. Your role (%) is not eligible by default.', v_profile.role;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.assert_approved_alumni_or_eligible_role(uuid) TO authenticated;

-- ============================================================================
-- 2. Patch get_event_payment_info — add blocked user check
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_event_payment_info(p_event_id uuid)
RETURNS public.event_payment_settings
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_settings public.event_payment_settings;
  v_profile public.profiles%ROWTYPE;
BEGIN
  -- Eligibility: blocked users cannot even view payment info
  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'Your account is blocked';
  END IF;

  -- Align with submission eligibility: profile must exist, approved, alumni only
  SELECT * INTO v_profile FROM public.profiles WHERE id = auth.uid();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found';
  END IF;
  IF v_profile.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected';
  END IF;
  IF v_profile.approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval';
  END IF;
  IF v_profile.role != 'alumni'::public.app_role_enum THEN
    RAISE EXCEPTION 'Event payments are restricted to approved alumni';
  END IF;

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

-- ============================================================================
-- 3. Patch submit_event_payment — add blocked/rejected/pending/role checks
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
  v_profile public.profiles%ROWTYPE;
BEGIN
  -- Feature flag gate
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'event_payments_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Event payments are not enabled';
  END IF;

  -- Rate limit check
  IF NOT public.check_payment_rate_limit(auth.uid(), 'submit_event_payment', 10, 60) THEN
    RAISE EXCEPTION 'Too many payment submission attempts. Please try again later.';
  END IF;

  -- SECURITY: blocked/rejected/pending/role eligibility
  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'Your account is blocked and cannot submit payments';
  END IF;

  SELECT * INTO v_profile FROM public.profiles WHERE id = auth.uid();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found';
  END IF;
  IF v_profile.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected and cannot submit payments';
  END IF;
  IF v_profile.approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval. Please wait for admin approval before making a payment.';
  END IF;
  IF v_profile.role != 'alumni'::public.app_role_enum THEN
    RAISE EXCEPTION 'Event payments are restricted to approved alumni';
  END IF;

  SELECT * INTO v_settings FROM public.event_payment_settings WHERE event_id = p_event_id;
  IF NOT FOUND OR v_settings.payment_mode = 'none' THEN
    RAISE EXCEPTION 'Payments are not required for this event';
  END IF;

  -- Mock guard
  IF v_settings.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock payments are not allowed in production';
  END IF;

  -- Check for existing active record
  SELECT * INTO v_record
  FROM public.event_payment_records
  WHERE event_id = p_event_id AND user_id = auth.uid()
    AND status IN ('pending_payment','payment_submitted','admin_verified','confirmed');

  IF FOUND THEN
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
-- 4. Patch submit_campaign_contribution — add blocked/rejected/pending/role/membership/anonymous checks
-- ============================================================================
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
  v_profile public.profiles%ROWTYPE;
  v_is_member boolean := false;
BEGIN
  -- Feature flag
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'group_campaigns_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Group campaigns are not enabled';
  END IF;

  -- SECURITY: blocked user
  IF public.is_user_blocked(auth.uid()) THEN
    RAISE EXCEPTION 'Your account is blocked and cannot submit contributions';
  END IF;

  -- SECURITY: profile status and role
  SELECT * INTO v_profile FROM public.profiles WHERE id = auth.uid();
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Profile not found';
  END IF;
  IF v_profile.approval_status = 'rejected' THEN
    RAISE EXCEPTION 'Your profile has been rejected and cannot submit contributions';
  END IF;
  IF v_profile.approval_status = 'pending' THEN
    RAISE EXCEPTION 'Your profile is pending approval. Please wait for admin approval before contributing.';
  END IF;
  IF v_profile.role != 'alumni'::public.app_role_enum THEN
    RAISE EXCEPTION 'Campaign contributions are restricted to approved alumni';
  END IF;

  -- Load campaign
  SELECT * INTO v_campaign FROM public.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;
  IF v_campaign.status != 'active' THEN
    RAISE EXCEPTION 'Campaign is not active. Status: %', v_campaign.status;
  END IF;

  -- Amount validation
  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Contribution amount must be greater than 0';
  END IF;

  -- SECURITY: group membership check
  SELECT EXISTS (
    SELECT 1 FROM public.group_members
    WHERE group_id = v_campaign.group_id
      AND user_id = auth.uid()
      AND status = 'approved'
  ) INTO v_is_member;

  IF NOT v_is_member THEN
    RAISE EXCEPTION 'You must be an approved member of this group to contribute';
  END IF;

  -- SECURITY: anonymous check
  IF p_is_anonymous = true AND v_campaign.allow_anonymous = false THEN
    RAISE EXCEPTION 'This campaign does not allow anonymous contributions';
  END IF;

  -- Insert contribution
  INSERT INTO public.campaign_contributions (
    campaign_id, contributor_id, amount, currency, status,
    is_anonymous, donor_note, proof_reference, proof_upload_url, submitted_at
  ) VALUES (
    p_campaign_id, auth.uid(), p_amount, v_campaign.currency, 'payment_submitted',
    p_is_anonymous, p_donor_note, p_proof_reference, p_proof_upload_url, now()
  )
  RETURNING * INTO v_record;

  -- Audit log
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

-- ============================================================================
-- 5. Privilege Hardening for new helper
-- ============================================================================
REVOKE EXECUTE ON FUNCTION public.assert_approved_alumni_or_eligible_role(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assert_approved_alumni_or_eligible_role(uuid) TO authenticated;

COMMIT;
