-- ============================================================================
-- P0A: Alumni Giving Hub — RPC Functions
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: Hub contribution lifecycle and admin verification RPCs.
-- Rules:
--   - All write RPCs are SECURITY DEFINER with search_path = public.
--   - All submit RPCs enforce blocked/rejected/pending/role eligibility.
--   - Self-verify/self-confirm is blocked.
--   - Audit logging to alumni_giving_audit_events.
--   - Feature flag gating where applicable.
-- ============================================================================

BEGIN;

-- ============================================================================
-- 0. Feature Flag Default
-- ============================================================================
ALTER TABLE public.feature_flags ADD COLUMN IF NOT EXISTS description text;

INSERT INTO public.feature_flags (key, enabled, description)
VALUES ('alumni_giving_enabled', false, 'Enable the Alumni Giving hub module')
ON CONFLICT (key) DO NOTHING;

INSERT INTO public.feature_flags (key, enabled, description)
VALUES ('alumni_giving_mock_mode_enabled', false, 'Enable mock contribution mode for Alumni Giving')
ON CONFLICT (key) DO NOTHING;

-- ============================================================================
-- 1. Helper: can_user_contribute_to_item
-- Validates eligibility before any contribution submission.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.can_user_contribute_to_item(
  p_user_id uuid,
  p_item_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_profile public.profiles%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
BEGIN
  -- 1. User must exist and have a profile
  SELECT * INTO v_profile FROM public.profiles WHERE id = p_user_id;
  IF NOT FOUND THEN
    RETURN false;
  END IF;

  -- 2. User must not be blocked/inactive
  IF v_profile.is_active = false THEN
    RETURN false;
  END IF;

  -- 3. User must be approved
  IF v_profile.approval_status != 'approved' THEN
    RETURN false;
  END IF;

  -- 4. Item must exist and be active
  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_item_id;
  IF NOT FOUND OR v_item.status != 'active' THEN
    RETURN false;
  END IF;

  -- 5. Item must be within date window if dates are set
  IF v_item.starts_at IS NOT NULL AND v_item.starts_at > now() THEN
    RETURN false;
  END IF;
  IF v_item.ends_at IS NOT NULL AND v_item.ends_at < now() THEN
    RETURN false;
  END IF;

  -- 6. Role eligibility check
  -- Default: alumni only
  IF v_profile.role = 'alumni'::public.app_role_enum THEN
    RETURN true;
  END IF;

  -- Students: only if item explicitly allows
  IF v_profile.role = 'student'::public.app_role_enum AND v_item.allow_students = true THEN
    RETURN true;
  END IF;

  -- Employers: only if item explicitly allows
  IF v_profile.role = 'employer'::public.app_role_enum AND v_item.allow_employers = true THEN
    RETURN true;
  END IF;

  -- Admin, super_admin, and mentor are NOT allowed to contribute by default.
  -- They may verify/confirm/reject through admin-only RPCs.
  -- This preserves the business lock: default contributor eligibility = approved alumni only.

  RETURN false;
END;
$$;

GRANT EXECUTE ON FUNCTION public.can_user_contribute_to_item(uuid, uuid) TO authenticated;

-- ============================================================================
-- 2. create_alumni_giving_item
-- Admin or authorized user creates a giving item.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.create_alumni_giving_item(
  p_title text,
  p_description text DEFAULT NULL,
  p_purpose_type text DEFAULT 'institution_general',
  p_goal_amount numeric DEFAULT NULL,
  p_currency text DEFAULT 'INR',
  p_payment_mode text DEFAULT 'manual',
  p_manual_instructions text DEFAULT NULL,
  p_reference_label text DEFAULT 'Transaction Reference / UTR',
  p_requires_proof boolean DEFAULT true,
  p_is_refundable boolean DEFAULT false,
  p_refund_policy text DEFAULT NULL,
  p_allow_anonymous boolean DEFAULT false,
  p_allow_students boolean DEFAULT false,
  p_allow_employers boolean DEFAULT false,
  p_compliance_disclaimer text DEFAULT NULL,
  p_starts_at timestamptz DEFAULT NULL,
  p_ends_at timestamptz DEFAULT NULL
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  -- Only admin or authorized roles can create items
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required to create giving items';
  END IF;

  INSERT INTO public.alumni_giving_items (
    title, description, purpose_type, goal_amount, currency, payment_mode,
    manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
    allow_anonymous, allow_students, allow_employers,
    compliance_disclaimer, status, starts_at, ends_at, created_by
  ) VALUES (
    p_title,
    p_description,
    p_purpose_type::public.alumni_giving_item_purpose_type,
    p_goal_amount,
    p_currency,
    p_payment_mode::public.alumni_giving_payment_mode,
    p_manual_instructions,
    COALESCE(p_reference_label, 'Transaction Reference / UTR'),
    COALESCE(p_requires_proof, true),
    COALESCE(p_is_refundable, false),
    p_refund_policy,
    COALESCE(p_allow_anonymous, false),
    COALESCE(p_allow_students, false),
    COALESCE(p_allow_employers, false),
    COALESCE(p_compliance_disclaimer, v_default_disclaimer),
    'draft',
    p_starts_at,
    p_ends_at,
    auth.uid()
  )
  RETURNING * INTO v_item;

  -- Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'item_created', 'Alumni giving item created',
    jsonb_build_object('title', v_item.title, 'purpose_type', v_item.purpose_type, 'status', v_item.status),
    'rpc'
  );

  RETURN v_item;
END;
$$;

GRANT EXECUTE ON FUNCTION public.create_alumni_giving_item(text, text, text, numeric, text, text, text, text, boolean, boolean, text, boolean, boolean, boolean, text, timestamptz, timestamptz) TO authenticated;

-- ============================================================================
-- 3. get_alumni_giving_items_for_entity
-- Returns giving items linked to a spoke entity (event, group, etc.).
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_alumni_giving_items_for_entity(
  p_link_type text,
  p_linked_entity_id uuid
)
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
  status public.alumni_giving_item_status,
  starts_at timestamptz,
  ends_at timestamptz,
  is_primary boolean,
  display_context text,
  total_raised numeric,
  verified_contributor_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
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
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agil.is_primary,
    agil.display_context,
    COALESCE(
      (SELECT SUM(c.amount) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS total_raised,
    COALESCE(
      (SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  JOIN public.alumni_giving_item_links agil ON agil.giving_item_id = agi.id
  WHERE agil.link_type = p_link_type::public.alumni_giving_item_link_type
    AND agil.linked_entity_id = p_linked_entity_id
    AND agi.status IN ('active', 'completed')
  ORDER BY agil.is_primary DESC, agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alumni_giving_items_for_entity(text, uuid) TO authenticated;


-- ============================================================================
-- 4. submit_alumni_giving_contribution
-- User-facing: submits a contribution to an active giving item.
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
BEGIN
  -- 1. Feature flag gate
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags WHERE key = 'alumni_giving_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Alumni Giving is not enabled';
  END IF;

  -- 2. Eligibility check
  IF NOT public.can_user_contribute_to_item(auth.uid(), p_giving_item_id) THEN
    RAISE EXCEPTION 'You are not eligible to contribute to this item. Only approved alumni can contribute unless the item explicitly allows other roles.';
  END IF;

  -- 3. Load item
  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_giving_item_id;

  -- 4. Validate amount
  IF p_amount IS NULL OR p_amount <= 0 THEN
    RAISE EXCEPTION 'Amount must be greater than 0';
  END IF;

  -- 5. Mock mode guard (same pattern as legacy)
  IF v_item.payment_mode = 'mock' AND NOT public.is_mock_payment_allowed() THEN
    RAISE EXCEPTION 'Mock contributions are not allowed in production';
  END IF;

  -- 6. Anonymous check
  IF p_is_anonymous = true AND v_item.allow_anonymous = false THEN
    RAISE EXCEPTION 'This item does not allow anonymous contributions';
  END IF;

  -- 7. Check for existing active contribution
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

  -- 8. Audit log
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
-- 5. verify_alumni_giving_contribution
-- Admin only: verify, reject, cancel, or refund a contribution.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.verify_alumni_giving_contribution(
  p_contribution_id uuid,
  p_decision text,  -- 'verify' | 'reject' | 'cancel' | 'refund'
  p_notes text DEFAULT NULL
)
RETURNS public.alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_item public.alumni_giving_items%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
  v_new_status public.alumni_giving_contribution_status;
BEGIN
  -- 1. Admin check
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 2. Load contribution
  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  -- 3. Self-verify block
  IF v_contribution.contributor_id = auth.uid() THEN
    -- Audit the blocked attempt before returning
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_verification_attempt_blocked', 'Self-verification attempt blocked',
      jsonb_build_object('reason', 'Verifier cannot verify their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  v_old_status := v_contribution.status;

  -- 4. Validate decision and status transition
  CASE p_decision
    WHEN 'verify' THEN
      IF v_contribution.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify contributions with status payment_submitted. Current: %', v_contribution.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_contribution.status NOT IN ('payment_submitted', 'pending') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_contribution.status NOT IN ('pending', 'payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_contribution.status NOT IN ('admin_verified', 'confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  -- 5. Update contribution
  UPDATE public.alumni_giving_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  -- 6. Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, metadata, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_' || p_decision, 'Contribution ' || p_decision || ' by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', v_new_status::text, 'verified_by', auth.uid()),
    jsonb_build_object('notes', p_notes),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;

GRANT EXECUTE ON FUNCTION public.verify_alumni_giving_contribution(uuid, text, text) TO authenticated;

-- ============================================================================
-- 6. confirm_alumni_giving_contribution
-- Admin only: confirm an admin_verified contribution.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.confirm_alumni_giving_contribution(
  p_contribution_id uuid
)
RETURNS public.alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
BEGIN
  -- 1. Admin check
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 2. Load contribution
  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  -- 3. Self-confirm block
  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_confirmation_attempt_blocked', 'Self-confirmation attempt blocked',
      jsonb_build_object('reason', 'Confirmer cannot confirm their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  -- 4. State machine check
  IF v_contribution.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm contributions with status admin_verified. Current: %', v_contribution.status;
  END IF;

  v_old_status := v_contribution.status;

  -- 5. Update
  UPDATE public.alumni_giving_contributions
  SET status = 'confirmed',
      verified_by = auth.uid(),
      verified_at = now(),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  -- 6. Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_confirmed', 'Contribution confirmed by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', 'confirmed', 'verified_by', auth.uid()),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;

GRANT EXECUTE ON FUNCTION public.confirm_alumni_giving_contribution(uuid) TO authenticated;


-- ============================================================================
-- 7. get_my_alumni_giving_contributions
-- Returns the current user's contributions with item details.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_my_alumni_giving_contributions()
RETURNS TABLE (
  contribution_id uuid,
  giving_item_id uuid,
  item_title text,
  item_purpose_type public.alumni_giving_item_purpose_type,
  amount numeric,
  currency text,
  status public.alumni_giving_contribution_status,
  is_anonymous boolean,
  proof_reference text,
  submitted_at timestamptz,
  verified_at timestamptz,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    c.id AS contribution_id,
    c.giving_item_id,
    agi.title AS item_title,
    agi.purpose_type AS item_purpose_type,
    c.amount,
    c.currency,
    c.status,
    c.is_anonymous,
    c.proof_reference,
    c.submitted_at,
    c.verified_at,
    c.created_at
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items agi ON agi.id = c.giving_item_id
  WHERE c.contributor_id = auth.uid()
  ORDER BY c.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_my_alumni_giving_contributions() TO authenticated;

-- ============================================================================
-- 8. get_alumni_giving_admin_queue
-- Returns all contributions needing admin action (payment_submitted or admin_verified).
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_alumni_giving_admin_queue(
  p_status_filter text DEFAULT NULL
)
RETURNS TABLE (
  contribution_id uuid,
  giving_item_id uuid,
  item_title text,
  contributor_id uuid,
  contributor_name text,
  contributor_email text,
  amount numeric,
  currency text,
  status public.alumni_giving_contribution_status,
  proof_reference text,
  proof_upload_url text,
  is_anonymous boolean,
  contributor_note text,
  submitted_at timestamptz,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    c.id AS contribution_id,
    c.giving_item_id,
    agi.title AS item_title,
    c.contributor_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name) AS contributor_name,
    p.email AS contributor_email,
    c.amount,
    c.currency,
    c.status,
    c.proof_reference,
    c.proof_upload_url,
    c.is_anonymous,
    c.contributor_note,
    c.submitted_at,
    c.created_at
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items agi ON agi.id = c.giving_item_id
  LEFT JOIN public.profiles p ON p.id = c.contributor_id
  WHERE c.status = COALESCE(p_status_filter::public.alumni_giving_contribution_status, c.status)
    AND (
      p_status_filter IS NOT NULL
      OR c.status IN ('payment_submitted', 'admin_verified')
    )
  ORDER BY c.submitted_at DESC NULLS LAST;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alumni_giving_admin_queue(text) TO authenticated;

-- ============================================================================
-- 9. Privilege Hardening
-- Revoke from PUBLIC/anon; grant to authenticated only.
-- ============================================================================
DO $$
DECLARE
  v_func text;
  v_funcs text[] := ARRAY[
    'can_user_contribute_to_item',
    'create_alumni_giving_item',
    'get_alumni_giving_items_for_entity',
    'submit_alumni_giving_contribution',
    'verify_alumni_giving_contribution',
    'confirm_alumni_giving_contribution',
    'get_my_alumni_giving_contributions',
    'get_alumni_giving_admin_queue'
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
