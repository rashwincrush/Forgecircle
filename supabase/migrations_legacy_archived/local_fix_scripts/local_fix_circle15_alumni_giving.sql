-- Local compatibility patch for CIRCLE-15 Alumni Giving
-- Generated from migrations_legacy alumni_giving files.
-- Creates missing tables, views, types, and RPCs with tenant isolation.
-- Applies only to local dev DB; NOT a migration.

BEGIN;


-- === source: 20260612000002_alumni_giving_hub_tables.sql ===
-- ============================================================================
-- P0A: Alumni Giving Hub — Table and Enum Foundation
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: Create canonical hub tables for Alumni Giving.
-- Rules:
--   - All tables have ENABLE + FORCE ROW LEVEL SECURITY.
--   - Enums are self-contained (do not reuse legacy payment enums).
--   - No data migration in this migration (foundation only).
--   - Do NOT drop or modify legacy tables.
-- ============================================================================


-- ============================================================================
-- 1. ENUMS
-- ============================================================================

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_status AS ENUM (
  'draft',
  'admin_review',
  'active',
  'paused',
  'completed',
  'rejected',
  'cancelled'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_purpose_type AS ENUM (
  'event_fee',
  'group_campaign',
  'chapter_fund',
  'batch_gift',
  'department_project',
  'institution_general'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_item_link_type AS ENUM (
  'event',
  'group',
  'chapter',
  'batch',
  'department',
  'institution'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_contribution_status AS ENUM (
  'not_required',
  'pending',
  'payment_submitted',
  'admin_verified',
  'confirmed',
  'failed',
  'cancelled',
  'refunded'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$ BEGIN
CREATE TYPE public.alumni_giving_payment_mode AS ENUM (
  'none',
  'manual',
  'mock'
);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- ============================================================================
-- 2. alumni_giving_items
-- Canonical financial item. Created once in Alumni Giving.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_items (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  description text,
  purpose_type public.alumni_giving_item_purpose_type NOT NULL DEFAULT 'institution_general',
  goal_amount numeric(12,2) CHECK (goal_amount >= 0),
  currency text NOT NULL DEFAULT 'INR',
  payment_mode public.alumni_giving_payment_mode NOT NULL DEFAULT 'none',
  manual_instructions text,
  reference_label text DEFAULT 'Transaction Reference / UTR',
  requires_proof boolean NOT NULL DEFAULT true,
  is_refundable boolean NOT NULL DEFAULT false,
  refund_policy text,
  allow_anonymous boolean NOT NULL DEFAULT false,
  allow_students boolean NOT NULL DEFAULT false,
  allow_employers boolean NOT NULL DEFAULT false,
  compliance_disclaimer text,
  status public.alumni_giving_item_status NOT NULL DEFAULT 'draft',
  starts_at timestamptz,
  ends_at timestamptz,
  created_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reviewed_by uuid REFERENCES public.profiles(id),
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.alumni_giving_items ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_items FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_status ON public.alumni_giving_items(status);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_purpose_type ON public.alumni_giving_items(purpose_type);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_created_by ON public.alumni_giving_items(created_by);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_dates ON public.alumni_giving_items(starts_at, ends_at);

-- ============================================================================
-- 3. alumni_giving_item_links
-- Connects a giving item to any spoke entity (event, group, chapter, etc.).
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_item_links (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  link_type public.alumni_giving_item_link_type NOT NULL,
  linked_entity_id uuid NOT NULL,
  is_primary boolean NOT NULL DEFAULT false,
  display_context text NOT NULL DEFAULT 'full',
  created_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(giving_item_id, link_type, linked_entity_id)
);

ALTER TABLE public.alumni_giving_item_links ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_item_links FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_item_links_giving_item_id ON public.alumni_giving_item_links(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_item_links_entity ON public.alumni_giving_item_links(link_type, linked_entity_id);

-- ============================================================================
-- 4. alumni_giving_contributions
-- Unified contribution record. Replaces legacy event_payment_records
-- and campaign_contributions over time.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  contributor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  amount numeric(12,2) NOT NULL CHECK (amount > 0),
  currency text NOT NULL DEFAULT 'INR',
  status public.alumni_giving_contribution_status NOT NULL DEFAULT 'pending',
  is_anonymous boolean NOT NULL DEFAULT false,
  contributor_note text,
  proof_reference text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid REFERENCES public.profiles(id),
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.alumni_giving_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_contributions FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_item_id ON public.alumni_giving_contributions(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_contributor_id ON public.alumni_giving_contributions(contributor_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_contributions_status ON public.alumni_giving_contributions(status);

-- Partial unique: only one active contribution per user per item.
CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_contributions_active_unique
  ON public.alumni_giving_contributions(giving_item_id, contributor_id)
  WHERE status IN ('pending', 'payment_submitted', 'admin_verified', 'confirmed');

-- ============================================================================
-- 5. alumni_giving_audit_events
-- Append-only financial audit trail.
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_audit_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  giving_item_id uuid REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  contribution_id uuid REFERENCES public.alumni_giving_contributions(id) ON DELETE CASCADE,
  actor_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  actor_role text,
  action_code text NOT NULL,
  action_label text NOT NULL,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  source text NOT NULL DEFAULT 'rpc',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE public.alumni_giving_audit_events ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_audit_events FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_item_id ON public.alumni_giving_audit_events(giving_item_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_contribution_id ON public.alumni_giving_audit_events(contribution_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_actor_id ON public.alumni_giving_audit_events(actor_id);
CREATE INDEX IF NOT EXISTS idx_alumni_giving_audit_events_created_at ON public.alumni_giving_audit_events(created_at);


-- === source: 20260612000000_alumni_giving_hub_rls.sql ===
-- ============================================================================
-- P0A: Alumni Giving Hub — Row-Level Security Policies
-- Branch: feature/alumni-giving-hub-p0a
-- Date: 2026-06-12
-- Scope: RLS for alumni_giving_* tables.
-- Rules:
--   - Approved alumni can view active eligible items.
--   - Pending, rejected, blocked users cannot view or contribute.
--   - Audit events are admin-read-only; no user direct writes.
--   - All mutation business logic enforced in RPCs.
-- ============================================================================


-- ============================================================================
-- 1. alumni_giving_items
-- ============================================================================

-- SELECT: active/completed/rejected/cancelled visible to approved alumni;
-- drafts visible to creator or admin.
CREATE POLICY "agi_select_eligible"
  ON public.alumni_giving_items
  FOR SELECT TO authenticated
  USING (
    status IN ('active', 'completed', 'rejected', 'cancelled')
      AND EXISTS (
        SELECT 1 FROM public.profiles p
        WHERE p.id = auth.uid()
          AND p.role = 'alumni'
          AND p.approval_status = 'approved'
          AND p.is_active = true
      )
    OR (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  );

-- INSERT: creator or admin
CREATE POLICY "agi_insert_creator_or_admin"
  ON public.alumni_giving_items
  FOR INSERT TO authenticated
  WITH CHECK (
    created_by = auth.uid()
    OR public.app_is_admin_of(auth.uid())
  );

-- UPDATE: creator (own draft) or admin
CREATE POLICY "agi_update_creator_or_admin"
  ON public.alumni_giving_items
  FOR UPDATE TO authenticated
  USING (
    (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  )
  WITH CHECK (
    (created_by = auth.uid() AND status = 'draft')
    OR public.app_is_admin_of(auth.uid())
  );

-- ============================================================================
-- 2. alumni_giving_item_links
-- ============================================================================

-- SELECT: any authenticated user (links are public metadata for widgets)
CREATE POLICY "agil_select_any"
  ON public.alumni_giving_item_links
  FOR SELECT TO authenticated
  USING (true);

-- INSERT/UPDATE/DELETE: item creator or admin
CREATE POLICY "agil_write_creator_or_admin"
  ON public.alumni_giving_item_links
  FOR ALL TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_item_links.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_item_links.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  );

-- ============================================================================
-- 3. alumni_giving_contributions
-- ============================================================================

-- SELECT own contributions
CREATE POLICY "agc_select_own"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (contributor_id = auth.uid());

-- SELECT as item creator or admin
CREATE POLICY "agc_select_item_admin"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.alumni_giving_items agi
      WHERE agi.id = alumni_giving_contributions.giving_item_id
        AND (agi.created_by = auth.uid() OR public.app_is_admin_of(auth.uid()))
    )
  );

-- SELECT as platform admin
CREATE POLICY "agc_select_platform_admin"
  ON public.alumni_giving_contributions
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- INSERT own contribution (RPC enforces eligibility rules)
CREATE POLICY "agc_insert_own"
  ON public.alumni_giving_contributions
  FOR INSERT TO authenticated
  WITH CHECK (contributor_id = auth.uid());

-- NOTE: No user UPDATE policy on alumni_giving_contributions.
-- All updates must go through RPC functions to enforce status transitions.

-- ============================================================================
-- 4. alumni_giving_audit_events
-- ============================================================================

-- SELECT: admin only
CREATE POLICY "agae_select_admin"
  ON public.alumni_giving_audit_events
  FOR SELECT TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

-- No INSERT/UPDATE/DELETE policies.
-- Audit rows are written by SECURITY DEFINER RPCs only.


-- === source: 20260612000001_alumni_giving_hub_rpc.sql ===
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
  IF v_profile.role = 'alumni' THEN
    RETURN true;
  END IF;

  -- Students: only if item explicitly allows
  IF v_profile.role = 'student' AND v_item.allow_students = true THEN
    RETURN true;
  END IF;

  -- Employers: only if item explicitly allows
  IF v_profile.role = 'employer' AND v_item.allow_employers = true THEN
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


-- === source: 20260612000004_alumni_giving_p0c_stats_and_admin_rpc.sql ===
-- ============================================================================
-- P0C: Alumni Giving Hub — List Stats and Admin Management RPCs
-- Branch: feature/alumni-giving-hub-p0c
-- Date: 2026-06-12
-- Scope:
--   - list_active_alumni_giving_items_with_stats (public list page)
--   - list_all_alumni_giving_items_with_stats (admin management)
--   - update_alumni_giving_item_status (admin state transitions)
-- Rules:
--   - No payment gateway logic.
--   - No commission logic.
--   - No data migration.
--   - All write RPCs are SECURITY DEFINER with search_path = public.
-- ============================================================================


-- ============================================================================
-- 1. list_active_alumni_giving_items_with_stats
-- Returns active items with verified/confirmed contribution aggregates.
-- Used by the public Alumni Giving landing page.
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
    agi.compliance_disclaimer,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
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
  WHERE agi.status = 'active'
    AND (agi.starts_at IS NULL OR agi.starts_at <= now())
    AND (agi.ends_at IS NULL OR agi.ends_at >= now())
  ORDER BY agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.list_active_alumni_giving_items_with_stats() TO authenticated;

-- ============================================================================
-- 2. list_all_alumni_giving_items_with_stats
-- Admin view of all items with stats and link counts.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.list_all_alumni_giving_items_with_stats()
RETURNS TABLE (
  id uuid,
  title text,
  description text,
  purpose_type public.alumni_giving_item_purpose_type,
  goal_amount numeric,
  currency text,
  payment_mode public.alumni_giving_payment_mode,
  status public.alumni_giving_item_status,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz,
  created_by uuid,
  total_raised numeric,
  verified_contributor_count bigint,
  link_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    agi.created_by,
    COALESCE(
      (SELECT SUM(c.amount) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS total_raised,
    COALESCE(
      (SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS verified_contributor_count,
    COALESCE(
      (SELECT COUNT(*) FROM public.alumni_giving_item_links l WHERE l.giving_item_id = agi.id),
      0
    ) AS link_count
  FROM public.alumni_giving_items agi
  ORDER BY agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.list_all_alumni_giving_items_with_stats() TO authenticated;

-- ============================================================================
-- 3. update_alumni_giving_item_status
-- Admin-only state transitions with validation.
-- Allowed transitions:
--   draft -> active
--   admin_review -> active
--   active -> paused
--   paused -> active
--   active -> completed
-- ============================================================================
CREATE OR REPLACE FUNCTION public.update_alumni_giving_item_status(
  p_item_id uuid,
  p_new_status text
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
  v_old_status public.alumni_giving_item_status;
  v_new_status public.alumni_giving_item_status;
BEGIN
  -- Admin check
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- Load item
  SELECT * INTO v_item FROM public.alumni_giving_items WHERE id = p_item_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Item not found';
  END IF;

  v_old_status := v_item.status;
  v_new_status := p_new_status::public.alumni_giving_item_status;

  -- Validate transition
  CASE v_old_status
    WHEN 'draft' THEN
      IF v_new_status NOT IN ('active', 'admin_review', 'rejected', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from draft to %', v_new_status;
      END IF;
    WHEN 'admin_review' THEN
      IF v_new_status NOT IN ('active', 'rejected', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from admin_review to %', v_new_status;
      END IF;
    WHEN 'active' THEN
      IF v_new_status NOT IN ('paused', 'completed', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from active to %', v_new_status;
      END IF;
    WHEN 'paused' THEN
      IF v_new_status NOT IN ('active', 'cancelled') THEN
        RAISE EXCEPTION 'Invalid transition from paused to %', v_new_status;
      END IF;
    WHEN 'completed' THEN
      RAISE EXCEPTION 'Completed items cannot change status';
    WHEN 'rejected' THEN
      RAISE EXCEPTION 'Rejected items cannot change status';
    WHEN 'cancelled' THEN
      RAISE EXCEPTION 'Cancelled items cannot change status';
    ELSE
      RAISE EXCEPTION 'Unknown current status: %', v_old_status;
  END CASE;

  -- Update
  UPDATE public.alumni_giving_items
  SET status = v_new_status,
      reviewed_by = auth.uid(),
      reviewed_at = now(),
      updated_at = now()
  WHERE id = p_item_id
  RETURNING * INTO v_item;

  -- Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, actor_id, actor_role, action_code, action_label,
    old_values, new_values, source
  ) VALUES (
    v_item.id, auth.uid(), public.get_user_role(auth.uid()),
    'item_status_updated', 'Item status updated',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', v_new_status::text),
    'rpc'
  );

  RETURN v_item;
END;
$$;

GRANT EXECUTE ON FUNCTION public.update_alumni_giving_item_status(uuid, text) TO authenticated;


-- === source: 20260612000005_alumni_giving_p0d_event_group_bridge.sql ===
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


-- === source: 20260612000006_alumni_giving_p0e_backfill_dry_run.sql ===
-- ============================================================================
-- P0E: Alumni Giving Hub — Historical Backfill Dry Run & Validation Harness
-- Branch: feature/alumni-giving-hub-p0e
-- Date: 2026-06-12
-- Scope:
--   - Add legacy reference columns to contributions table
--   - Inventory legacy data (dry-run counts)
--   - Backfill mapping logic (default dry_run = true)
--   - Validation comparison logic
-- Rules:
--   - No destructive migration.
--   - Legacy tables untouched.
--   - Real backfill defaults to dry_run = true.
--   - All RPCs SECURITY DEFINER with search_path = public.
-- ============================================================================


-- ============================================================================
-- 1. Add legacy source tracking to alumni_giving_contributions
-- ============================================================================

ALTER TABLE public.alumni_giving_contributions
  ADD COLUMN IF NOT EXISTS legacy_source_type text,
  ADD COLUMN IF NOT EXISTS legacy_source_id uuid;

CREATE UNIQUE INDEX IF NOT EXISTS idx_alumni_giving_contributions_legacy
  ON public.alumni_giving_contributions(legacy_source_type, legacy_source_id)
  WHERE legacy_source_type IS NOT NULL AND legacy_source_id IS NOT NULL;

-- ============================================================================
-- 2. inventory_legacy_alumni_giving_data()
-- Dry-run inventory of all legacy sources vs hub targets.
-- Returns a JSON summary. No inserts/updates.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.inventory_legacy_alumni_giving_data()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_event_settings_count int;
  v_event_records_count int;
  v_campaigns_count int;
  v_campaign_contributions_count int;
  v_hub_event_items int;
  v_hub_event_links int;
  v_hub_campaign_items int;
  v_hub_campaign_links int;
  v_hub_event_contributions int;
  v_hub_campaign_contributions int;
  v_missing_event_items int;
  v_missing_campaign_items int;
  v_orphan_event_links int;
  v_orphan_campaign_links int;
  v_duplicate_hub_items int;
  v_amount_mismatch_count int;
  v_invalid_fk_event_records int;
  v_invalid_fk_campaign_contributions int;
BEGIN
  SELECT count(*) INTO v_event_settings_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_event_records_count FROM public.event_payment_records;
  SELECT count(*) INTO v_campaigns_count FROM public.group_campaigns;
  SELECT count(*) INTO v_campaign_contributions_count FROM public.campaign_contributions;

  SELECT count(*) INTO v_hub_event_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_event_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_campaign_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_campaign_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_event_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_hub_campaign_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'campaign_contribution';

  SELECT count(*) INTO v_missing_event_items
  FROM public.event_payment_settings eps
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'event_payment_settings'
      AND agi.legacy_source_id = eps.event_id
  );

  SELECT count(*) INTO v_missing_campaign_items
  FROM public.group_campaigns gc
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'group_campaign'
      AND agi.legacy_source_id = gc.id
  );

  SELECT count(*) INTO v_orphan_event_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'event'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_orphan_campaign_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'group'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_duplicate_hub_items
  FROM (
    SELECT legacy_source_type, legacy_source_id
    FROM public.alumni_giving_items
    WHERE legacy_source_type IS NOT NULL
    GROUP BY legacy_source_type, legacy_source_id
    HAVING count(*) > 1
  ) dups;

  SELECT count(*) INTO v_amount_mismatch_count
  FROM public.event_payment_settings eps
  JOIN public.alumni_giving_items agi ON agi.legacy_source_type = 'event_payment_settings'
    AND agi.legacy_source_id = eps.event_id
  WHERE agi.goal_amount IS DISTINCT FROM eps.amount;

  SELECT count(*) INTO v_invalid_fk_event_records
  FROM public.event_payment_records epr
  WHERE NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = epr.event_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = epr.user_id);

  SELECT count(*) INTO v_invalid_fk_campaign_contributions
  FROM public.campaign_contributions cc
  WHERE NOT EXISTS (SELECT 1 FROM public.group_campaigns gc WHERE gc.id = cc.campaign_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = cc.contributor_id);

  v_result := jsonb_build_object(
    'legacy_sources', jsonb_build_object(
      'event_payment_settings', v_event_settings_count,
      'event_payment_records', v_event_records_count,
      'group_campaigns', v_campaigns_count,
      'campaign_contributions', v_campaign_contributions_count
    ),
    'hub_targets', jsonb_build_object(
      'event_items', v_hub_event_items,
      'event_links', v_hub_event_links,
      'campaign_items', v_hub_campaign_items,
      'campaign_links', v_hub_campaign_links,
      'event_contributions', v_hub_event_contributions,
      'campaign_contributions', v_hub_campaign_contributions
    ),
    'gaps', jsonb_build_object(
      'missing_event_items', v_missing_event_items,
      'missing_campaign_items', v_missing_campaign_items,
      'orphan_event_links', v_orphan_event_links,
      'orphan_campaign_links', v_orphan_campaign_links,
      'duplicate_hub_items', v_duplicate_hub_items,
      'amount_mismatches', v_amount_mismatch_count,
      'invalid_fk_event_records', v_invalid_fk_event_records,
      'invalid_fk_campaign_contributions', v_invalid_fk_campaign_contributions
    ),
    'dry_run', true,
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.inventory_legacy_alumni_giving_data() TO authenticated;

-- ============================================================================
-- 3. backfill_legacy_event_payments(dry_run boolean DEFAULT true)
-- Maps event_payment_settings + event_payment_records into hub.
-- dry_run = true returns planned actions without inserting.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.backfill_legacy_event_payments(
  dry_run boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_settings public.event_payment_settings%ROWTYPE;
  v_event public.events%ROWTYPE;
  v_record public.event_payment_records%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_settings IN
    SELECT * FROM public.event_payment_settings
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_event FROM public.events WHERE id = v_settings.event_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Event not found for payment setting ' || v_settings.event_id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'event_payment_settings'
        AND legacy_source_id = v_settings.event_id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_event.title, v_hub_item.title) || ' — Contribution',
              description = COALESCE(v_event.description, v_event.short_description, v_hub_item.description),
              purpose_type = 'event_fee',
              goal_amount = COALESCE(v_settings.amount, v_hub_item.goal_amount),
              currency = COALESCE(v_settings.currency, v_hub_item.currency, 'INR'),
              payment_mode = COALESCE(
                CASE 
                  WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                  ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
                END,
                v_hub_item.payment_mode, 'manual'
              ),
              manual_instructions = COALESCE(v_settings.manual_instructions, v_hub_item.manual_instructions),
              reference_label = COALESCE(v_settings.reference_label, v_hub_item.reference_label, 'Transaction Reference / UTR'),
              requires_proof = COALESCE(v_settings.requires_proof, v_hub_item.requires_proof, true),
              is_refundable = COALESCE(v_settings.is_refundable, v_hub_item.is_refundable, false),
              refund_policy = COALESCE(v_settings.refund_policy, v_hub_item.refund_policy),
              compliance_disclaimer = COALESCE(v_hub_item.compliance_disclaimer, v_default_disclaimer),
              status = CASE
                WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
                WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
                WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
                ELSE 'active'::public.alumni_giving_item_status
              END,
              starts_at = v_event.start_date,
              ends_at = v_event.end_date,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
        ELSE
          INSERT INTO public.alumni_giving_items (
            title, description, purpose_type, goal_amount, currency, payment_mode,
            manual_instructions, reference_label, requires_proof, is_refundable, refund_policy,
            compliance_disclaimer, status, starts_at, ends_at, created_by,
            legacy_source_type, legacy_source_id
          ) VALUES (
            COALESCE(v_event.title, 'Event') || ' — Contribution',
            COALESCE(v_event.description, v_event.short_description),
            'event_fee',
            v_settings.amount,
            COALESCE(v_settings.currency, 'INR'),
            COALESCE(
              CASE 
                WHEN v_settings.payment_mode::text = 'provider' THEN 'manual'::public.alumni_giving_payment_mode
                ELSE v_settings.payment_mode::text::public.alumni_giving_payment_mode
              END,
              'manual'
            ),
            v_settings.manual_instructions,
            COALESCE(v_settings.reference_label, 'Transaction Reference / UTR'),
            COALESCE(v_settings.requires_proof, true),
            COALESCE(v_settings.is_refundable, false),
            v_settings.refund_policy,
            v_default_disclaimer,
            CASE
              WHEN v_event.status = 'cancelled' THEN 'cancelled'::public.alumni_giving_item_status
              WHEN v_event.status = 'draft' THEN 'draft'::public.alumni_giving_item_status
              WHEN v_settings.payment_mode = 'none' THEN 'draft'::public.alumni_giving_item_status
              ELSE 'active'::public.alumni_giving_item_status
            END,
            v_event.start_date,
            v_event.end_date,
            auth.uid(),
            'event_payment_settings',
            v_settings.event_id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'event_payment_settings'
            AND i.legacy_source_id = v_settings.event_id
            AND l.link_type = 'event'
            AND l.linked_entity_id = v_settings.event_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'event', v_settings.event_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_record IN
        SELECT * FROM public.event_payment_records
        WHERE event_id = v_settings.event_id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'event_payment_record'
            AND legacy_source_id = v_record.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_record.user_id,
              v_record.amount,
              v_record.currency,
              CASE v_record.status
                WHEN 'not_required' THEN 'not_required'::public.alumni_giving_contribution_status
                WHEN 'pending_payment' THEN 'pending'::public.alumni_giving_contribution_status
                WHEN 'payment_submitted' THEN 'payment_submitted'::public.alumni_giving_contribution_status
                WHEN 'admin_verified' THEN 'admin_verified'::public.alumni_giving_contribution_status
                WHEN 'confirmed' THEN 'confirmed'::public.alumni_giving_contribution_status
                WHEN 'failed' THEN 'failed'::public.alumni_giving_contribution_status
                WHEN 'cancelled' THEN 'cancelled'::public.alumni_giving_contribution_status
                WHEN 'refunded' THEN 'refunded'::public.alumni_giving_contribution_status
                ELSE 'pending'::public.alumni_giving_contribution_status
              END,
              false,
              v_record.proof_reference,
              v_record.proof_upload_url,
              v_record.submitted_at,
              v_record.verified_by,
              v_record.verified_at,
              v_record.verification_notes,
              'event_payment_record',
              v_record.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Record ' || v_record.id::text || ': ' || SQLERRM);
            v_contributions_skipped := v_contributions_skipped + 1;
          END;
        END IF;
      END LOOP;

    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Setting ' || v_settings.event_id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_event_payments', 'Backfilled legacy event payments into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.backfill_legacy_event_payments(boolean) TO authenticated;

-- ============================================================================
-- 4. backfill_legacy_group_campaigns(dry_run boolean DEFAULT true)
-- Maps group_campaigns + campaign_contributions into hub.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.backfill_legacy_group_campaigns(
  dry_run boolean DEFAULT true
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_campaign public.group_campaigns%ROWTYPE;
  v_group public.groups%ROWTYPE;
  v_contribution public.campaign_contributions%ROWTYPE;
  v_hub_item public.alumni_giving_items%ROWTYPE;
  v_hub_item_id uuid;
  v_items_created int := 0;
  v_items_updated int := 0;
  v_links_created int := 0;
  v_contributions_created int := 0;
  v_contributions_skipped int := 0;
  v_errors text[] := ARRAY[]::text[];
  v_default_disclaimer text := 'This is an institution/community contribution record inside ForgeCircle. Tax benefit, 80G, FCRA, foreign contribution, and official contribution receipt support are disabled unless separately enabled and legally approved by the institution.';
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR v_campaign IN
    SELECT * FROM public.group_campaigns
    ORDER BY created_at
  LOOP
    BEGIN
      SELECT * INTO v_group FROM public.groups WHERE id = v_campaign.group_id;
      IF NOT FOUND THEN
        v_errors := array_append(v_errors, 'Group not found for campaign ' || v_campaign.id::text);
        CONTINUE;
      END IF;

      SELECT * INTO v_hub_item
      FROM public.alumni_giving_items
      WHERE legacy_source_type = 'group_campaign'
        AND legacy_source_id = v_campaign.id;

      IF FOUND THEN
        v_hub_item_id := v_hub_item.id;
        IF NOT dry_run THEN
          UPDATE public.alumni_giving_items
          SET title = COALESCE(v_campaign.title, v_hub_item.title),
              description = COALESCE(v_campaign.description, v_hub_item.description),
              purpose_type = 'group_campaign',
              goal_amount = COALESCE(v_campaign.goal_amount, v_hub_item.goal_amount),
              currency = COALESCE(v_campaign.currency, v_hub_item.currency, 'INR'),
              payment_mode = 'manual',
              compliance_disclaimer = COALESCE(v_campaign.compliance_disclaimer, v_hub_item.compliance_disclaimer, v_default_disclaimer),
              allow_anonymous = COALESCE(v_campaign.allow_anonymous, v_hub_item.allow_anonymous, false),
              status = COALESCE(v_campaign.status::text, v_hub_item.status::text)::public.alumni_giving_item_status,
              starts_at = v_campaign.starts_at,
              ends_at = v_campaign.ends_at,
              updated_at = now()
          WHERE id = v_hub_item.id
          RETURNING * INTO v_hub_item;
          v_items_updated := v_items_updated + 1;
        END IF;
      ELSE
        IF dry_run THEN
          v_items_created := v_items_created + 1;
          v_hub_item_id := NULL;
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
            COALESCE(v_campaign.status::text, 'draft')::public.alumni_giving_item_status,
            v_campaign.starts_at,
            v_campaign.ends_at,
            auth.uid(),
            'group_campaign',
            v_campaign.id
          )
          RETURNING * INTO v_hub_item;
          v_hub_item_id := v_hub_item.id;
          v_items_created := v_items_created + 1;
        END IF;
      END IF;

      IF dry_run THEN
        IF NOT EXISTS (
          SELECT 1 FROM public.alumni_giving_item_links l
          JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
          WHERE i.legacy_source_type = 'group_campaign'
            AND i.legacy_source_id = v_campaign.id
            AND l.link_type = 'group'
            AND l.linked_entity_id = v_campaign.group_id
        ) THEN
          v_links_created := v_links_created + 1;
        END IF;
      ELSE
        INSERT INTO public.alumni_giving_item_links (
          giving_item_id, link_type, linked_entity_id, is_primary, display_context
        ) VALUES (
          v_hub_item_id, 'group', v_campaign.group_id, true, 'full'
        )
        ON CONFLICT (giving_item_id, link_type, linked_entity_id) DO NOTHING;
        IF FOUND THEN
          v_links_created := v_links_created + 1;
        END IF;
      END IF;

      FOR v_contribution IN
        SELECT * FROM public.campaign_contributions
        WHERE campaign_id = v_campaign.id
        ORDER BY created_at
      LOOP
        IF EXISTS (
          SELECT 1 FROM public.alumni_giving_contributions
          WHERE legacy_source_type = 'campaign_contribution'
            AND legacy_source_id = v_contribution.id
        ) THEN
          v_contributions_skipped := v_contributions_skipped + 1;
          CONTINUE;
        END IF;

        IF dry_run THEN
          v_contributions_created := v_contributions_created + 1;
        ELSE
          BEGIN
            INSERT INTO public.alumni_giving_contributions (
              giving_item_id, contributor_id, amount, currency, status,
              is_anonymous, contributor_note, proof_reference, proof_upload_url,
              submitted_at, verified_by, verified_at, verification_notes,
              legacy_source_type, legacy_source_id
            ) VALUES (
              v_hub_item_id,
              v_contribution.contributor_id,
              v_contribution.amount,
              v_contribution.currency,
              COALESCE(v_contribution.status::text, 'pending')::public.alumni_giving_contribution_status,
              COALESCE(v_contribution.is_anonymous, false),
              v_contribution.donor_note,
              v_contribution.proof_reference,
              v_contribution.proof_upload_url,
              v_contribution.submitted_at,
              v_contribution.verified_by,
              v_contribution.verified_at,
              v_contribution.verification_notes,
              'campaign_contribution',
              v_contribution.id
            );
            v_contributions_created := v_contributions_created + 1;
          EXCEPTION WHEN OTHERS THEN
            v_errors := array_append(v_errors, 'Contribution ' || v_contribution.id::text || ': ' || SQLERRM);
            v_contributions_skipped := v_contributions_skipped + 1;
          END;
        END IF;
      END LOOP;

    EXCEPTION WHEN OTHERS THEN
      v_errors := array_append(v_errors, 'Campaign ' || v_campaign.id::text || ': ' || SQLERRM);
    END;
  END LOOP;

  IF NOT dry_run THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, actor_id, actor_role, action_code, action_label,
      new_values, source
    ) VALUES (
      NULL, auth.uid(), public.get_user_role(auth.uid()),
      'backfill_group_campaigns', 'Backfilled legacy group campaigns into hub',
      jsonb_build_object(
        'items_created', v_items_created,
        'items_updated', v_items_updated,
        'links_created', v_links_created,
        'contributions_created', v_contributions_created,
        'contributions_skipped', v_contributions_skipped,
        'errors', v_errors
      ),
      'historical_backfill'
    );
  END IF;

  RETURN jsonb_build_object(
    'dry_run', dry_run,
    'items_created', v_items_created,
    'items_updated', v_items_updated,
    'links_created', v_links_created,
    'contributions_created', v_contributions_created,
    'contributions_skipped', v_contributions_skipped,
    'errors', v_errors,
    'timestamp', now()
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.backfill_legacy_group_campaigns(boolean) TO authenticated;

-- ============================================================================
-- 5. validate_backfill_status()
-- Compares legacy vs hub counts and amounts. Always read-only.
-- ============================================================================
CREATE OR REPLACE FUNCTION public.validate_backfill_status()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_legacy_event_total numeric;
  v_legacy_event_verified numeric;
  v_legacy_campaign_total numeric;
  v_legacy_campaign_verified numeric;
  v_hub_event_total numeric;
  v_hub_event_verified numeric;
  v_hub_campaign_total numeric;
  v_hub_campaign_verified numeric;
  v_legacy_event_count int;
  v_hub_event_count int;
  v_legacy_campaign_count int;
  v_hub_campaign_count int;
  v_legacy_event_contrib_count int;
  v_hub_event_contrib_count int;
  v_legacy_campaign_contrib_count int;
  v_hub_campaign_contrib_count int;
BEGIN
  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_total
  FROM public.event_payment_records
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_event_verified
  FROM public.event_payment_records WHERE status = 'confirmed';

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_total
  FROM public.campaign_contributions
  WHERE status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(amount), 0) INTO v_legacy_campaign_verified
  FROM public.campaign_contributions WHERE status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_event_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings'
    AND c.status = 'confirmed';

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_total
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status IN ('admin_verified', 'confirmed');

  SELECT COALESCE(SUM(c.amount), 0) INTO v_hub_campaign_verified
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items i ON i.id = c.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign'
    AND c.status = 'confirmed';

  SELECT count(*) INTO v_legacy_event_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_hub_event_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_legacy_campaign_count FROM public.group_campaigns;
  SELECT count(*) INTO v_hub_campaign_count
  FROM public.alumni_giving_items WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_legacy_event_contrib_count FROM public.event_payment_records;
  SELECT count(*) INTO v_hub_event_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_legacy_campaign_contrib_count FROM public.campaign_contributions;
  SELECT count(*) INTO v_hub_campaign_contrib_count
  FROM public.alumni_giving_contributions WHERE legacy_source_type = 'campaign_contribution';

  v_result := jsonb_build_object(
    'item_counts', jsonb_build_object(
      'legacy_event_settings', v_legacy_event_count,
      'hub_event_items', v_hub_event_count,
      'legacy_campaigns', v_legacy_campaign_count,
      'hub_campaign_items', v_hub_campaign_count
    ),
    'contribution_counts', jsonb_build_object(
      'legacy_event_records', v_legacy_event_contrib_count,
      'hub_event_contributions', v_hub_event_contrib_count,
      'legacy_campaign_contributions', v_legacy_campaign_contrib_count,
      'hub_campaign_contributions', v_hub_campaign_contrib_count
    ),
    'amounts', jsonb_build_object(
      'event_total', jsonb_build_object('legacy', v_legacy_event_total, 'hub', v_hub_event_total, 'match', v_legacy_event_total = v_hub_event_total),
      'event_confirmed', jsonb_build_object('legacy', v_legacy_event_verified, 'hub', v_hub_event_verified, 'match', v_legacy_event_verified = v_hub_event_verified),
      'campaign_total', jsonb_build_object('legacy', v_legacy_campaign_total, 'hub', v_hub_campaign_total, 'match', v_legacy_campaign_total = v_hub_campaign_total),
      'campaign_confirmed', jsonb_build_object('legacy', v_legacy_campaign_verified, 'hub', v_hub_campaign_verified, 'match', v_legacy_campaign_verified = v_hub_campaign_verified)
    ),
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.validate_backfill_status() TO authenticated;


-- === source: 20260614000003_alumni_giving_batch2_performance_fix.sql ===
-- ============================================================================
-- Alumni Giving Hub — Batch 2: Performance Fixes
-- Date: 2026-06-14
-- Scope:
--   1. Create server-side get_alumni_giving_item_stats RPC
--   2. Refactor list_active_alumni_giving_items_with_stats to use CTE
--   3. Refactor list_all_alumni_giving_items_with_stats to use CTE
-- Rules:
--   - All changes are reversible.
--   - No legacy tables touched.
-- ============================================================================


-- ============================================================================
-- 1. get_alumni_giving_item_stats — Server-side aggregation
-- Replaces client-side aggregation in alumniGiving.js
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_stats(
  p_item_id uuid
)
RETURNS TABLE (
  total_raised numeric,
  contributor_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    COALESCE(SUM(c.amount), 0) AS total_raised,
    COUNT(DISTINCT c.contributor_id) AS contributor_count
  FROM public.alumni_giving_contributions c
  WHERE c.giving_item_id = p_item_id
    AND c.status IN ('admin_verified', 'confirmed');
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alumni_giving_item_stats(uuid) TO authenticated;

-- ============================================================================
-- 2. Refactor list_active_alumni_giving_items_with_stats — CTE instead of correlated subqueries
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
BEGIN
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
  ORDER BY agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.list_active_alumni_giving_items_with_stats() TO authenticated;

-- ============================================================================
-- 3. Refactor list_all_alumni_giving_items_with_stats — CTE + admin guard
-- ============================================================================

CREATE OR REPLACE FUNCTION public.list_all_alumni_giving_items_with_stats()
RETURNS TABLE (
  id uuid,
  title text,
  description text,
  purpose_type public.alumni_giving_item_purpose_type,
  goal_amount numeric,
  currency text,
  payment_mode public.alumni_giving_payment_mode,
  status public.alumni_giving_item_status,
  starts_at timestamptz,
  ends_at timestamptz,
  created_at timestamptz,
  created_by uuid,
  total_raised numeric,
  verified_contributor_count bigint,
  link_count bigint
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  WITH item_stats AS (
    SELECT
      c.giving_item_id,
      COALESCE(SUM(c.amount), 0) AS total_raised,
      COUNT(DISTINCT c.contributor_id) AS contributor_count
    FROM public.alumni_giving_contributions c
    WHERE c.status IN ('admin_verified', 'confirmed')
    GROUP BY c.giving_item_id
  ),
  link_counts AS (
    SELECT
      l.giving_item_id,
      COUNT(*) AS cnt
    FROM public.alumni_giving_item_links l
    GROUP BY l.giving_item_id
  )
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    agi.created_by,
    COALESCE(s.total_raised, 0) AS total_raised,
    COALESCE(s.contributor_count, 0) AS verified_contributor_count,
    COALESCE(lc.cnt, 0) AS link_count
  FROM public.alumni_giving_items agi
  LEFT JOIN item_stats s ON s.giving_item_id = agi.id
  LEFT JOIN link_counts lc ON lc.giving_item_id = agi.id
  ORDER BY agi.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.list_all_alumni_giving_items_with_stats() TO authenticated;


-- === source: 20260614000004_alumni_giving_batch3_completeness_fix.sql ===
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
      v_user_role = 'alumni'
      -- Students only see items that explicitly allow them
      OR (v_user_role = 'student' AND agi.allow_students = true)
      -- Employers only see items that explicitly allow them
      OR (v_user_role = 'employer' AND agi.allow_employers = true)
      -- Admin and super_admin see everything
      OR v_user_role IN ('admin', 'super_admin')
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


-- === source: 20260614000005_alumni_giving_inventory_rpc_security_patch.sql ===
-- ============================================================================
-- Alumni Giving Hub — Inventory Legacy Data RPC Security Patch
-- Date: 2026-06-14
-- Scope: Add explicit admin guard to inventory_legacy_alumni_giving_data() RPC.
-- Reason: Defense-in-depth. Admin-only RPCs must reject non-admin callers
--         regardless of frontend route guards or RLS table policies.
-- Risk: None. The RPC is only called from admin backfill/audit contexts.
-- Rollback: Replace function with pre-patch definition (remove admin check).
-- ============================================================================


CREATE OR REPLACE FUNCTION public.inventory_legacy_alumni_giving_data()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_event_settings_count int;
  v_event_records_count int;
  v_campaigns_count int;
  v_campaign_contributions_count int;
  v_hub_event_items int;
  v_hub_event_links int;
  v_hub_campaign_items int;
  v_hub_campaign_links int;
  v_hub_event_contributions int;
  v_hub_campaign_contributions int;
  v_missing_event_items int;
  v_missing_campaign_items int;
  v_orphan_event_links int;
  v_orphan_campaign_links int;
  v_duplicate_hub_items int;
  v_amount_mismatch_count int;
  v_invalid_fk_event_records int;
  v_invalid_fk_campaign_contributions int;
BEGIN
  -- Defense-in-depth: reject non-admin callers explicitly
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT count(*) INTO v_event_settings_count FROM public.event_payment_settings;
  SELECT count(*) INTO v_event_records_count FROM public.event_payment_records;
  SELECT count(*) INTO v_campaigns_count FROM public.group_campaigns;
  SELECT count(*) INTO v_campaign_contributions_count FROM public.campaign_contributions;

  SELECT count(*) INTO v_hub_event_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_event_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'event_payment_settings';

  SELECT count(*) INTO v_hub_campaign_items
  FROM public.alumni_giving_items
  WHERE legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_campaign_links
  FROM public.alumni_giving_item_links l
  JOIN public.alumni_giving_items i ON i.id = l.giving_item_id
  WHERE i.legacy_source_type = 'group_campaign';

  SELECT count(*) INTO v_hub_event_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'event_payment_record';

  SELECT count(*) INTO v_hub_campaign_contributions
  FROM public.alumni_giving_contributions
  WHERE legacy_source_type = 'campaign_contribution';

  SELECT count(*) INTO v_missing_event_items
  FROM public.event_payment_settings eps
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'event_payment_settings'
      AND agi.legacy_source_id = eps.event_id
  );

  SELECT count(*) INTO v_missing_campaign_items
  FROM public.group_campaigns gc
  WHERE NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items agi
    WHERE agi.legacy_source_type = 'group_campaign'
      AND agi.legacy_source_id = gc.id
  );

  SELECT count(*) INTO v_orphan_event_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'event'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_orphan_campaign_links
  FROM public.alumni_giving_item_links l
  WHERE l.link_type = 'group'
    AND NOT EXISTS (
      SELECT 1 FROM public.alumni_giving_items i WHERE i.id = l.giving_item_id
    );

  SELECT count(*) INTO v_duplicate_hub_items
  FROM (
    SELECT legacy_source_type, legacy_source_id
    FROM public.alumni_giving_items
    WHERE legacy_source_type IS NOT NULL
    GROUP BY legacy_source_type, legacy_source_id
    HAVING count(*) > 1
  ) dups;

  SELECT count(*) INTO v_amount_mismatch_count
  FROM public.event_payment_settings eps
  JOIN public.alumni_giving_items agi ON agi.legacy_source_type = 'event_payment_settings'
    AND agi.legacy_source_id = eps.event_id
  WHERE agi.goal_amount IS DISTINCT FROM eps.amount;

  SELECT count(*) INTO v_invalid_fk_event_records
  FROM public.event_payment_records epr
  WHERE NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = epr.event_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = epr.user_id);

  SELECT count(*) INTO v_invalid_fk_campaign_contributions
  FROM public.campaign_contributions cc
  WHERE NOT EXISTS (SELECT 1 FROM public.group_campaigns gc WHERE gc.id = cc.campaign_id)
     OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = cc.contributor_id);

  v_result := jsonb_build_object(
    'legacy_sources', jsonb_build_object(
      'event_payment_settings', v_event_settings_count,
      'event_payment_records', v_event_records_count,
      'group_campaigns', v_campaigns_count,
      'campaign_contributions', v_campaign_contributions_count
    ),
    'hub_targets', jsonb_build_object(
      'event_items', v_hub_event_items,
      'event_links', v_hub_event_links,
      'campaign_items', v_hub_campaign_items,
      'campaign_links', v_hub_campaign_links,
      'event_contributions', v_hub_event_contributions,
      'campaign_contributions', v_hub_campaign_contributions
    ),
    'gaps', jsonb_build_object(
      'missing_event_items', v_missing_event_items,
      'missing_campaign_items', v_missing_campaign_items,
      'orphan_event_links', v_orphan_event_links,
      'orphan_campaign_links', v_orphan_campaign_links,
      'duplicate_hub_items', v_duplicate_hub_items,
      'amount_mismatches', v_amount_mismatch_count,
      'invalid_fk_event_records', v_invalid_fk_event_records,
      'invalid_fk_campaign_contributions', v_invalid_fk_campaign_contributions
    ),
    'dry_run', true,
    'timestamp', now()
  );

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.inventory_legacy_alumni_giving_data() TO authenticated;


-- === source: 20260615000000_alumni_giving_analytics_export.sql ===
-- ============================================================================
-- Alumni Giving — Analytics Export RPC
-- Date: 2026-06-15
-- Scope:
--   1. Create export_alumni_giving_analytics() RPC for admin analytics export
-- Rules:
--   - Admin only (app_is_admin_of)
--   - SECURITY DEFINER with safe search_path
--   - Returns per-item and aggregate metrics
-- ============================================================================


-- ============================================================================
-- 1. export_alumni_giving_analytics — Admin analytics export
-- Returns per-campaign metrics + overall aggregate row (item_id = NULL)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.export_alumni_giving_analytics(
  p_start_date timestamptz DEFAULT NULL,
  p_end_date timestamptz DEFAULT NULL,
  p_item_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 1000
)
RETURNS TABLE (
  item_id uuid,
  item_title text,
  purpose_type text,
  status text,
  goal_amount numeric,
  currency text,
  total_raised numeric,
  contributor_count bigint,
  avg_contribution numeric,
  confirmed_count bigint,
  verified_count bigint,
  pending_count bigint,
  failed_count bigint,
  refunded_count bigint,
  conversion_rate numeric,
  started_at timestamptz,
  ended_at timestamptz,
  days_active integer,
  is_aggregate boolean
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  WITH item_stats AS (
    SELECT
      i.id AS _item_id,
      i.title AS _item_title,
      i.purpose_type::text AS _purpose_type,
      i.status::text AS _status,
      i.goal_amount AS _goal_amount,
      i.currency AS _currency,
      i.starts_at AS _started_at,
      i.ends_at AS _ended_at,
      COALESCE(SUM(c.amount) FILTER (WHERE c.status IN ('admin_verified', 'confirmed')), 0) AS _total_raised,
      COUNT(DISTINCT c.contributor_id) FILTER (WHERE c.status IN ('admin_verified', 'confirmed')) AS _contributor_count,
      COALESCE(AVG(c.amount) FILTER (WHERE c.status IN ('admin_verified', 'confirmed')), 0) AS _avg_contribution,
      COUNT(*) FILTER (WHERE c.status = 'confirmed') AS _confirmed_count,
      COUNT(*) FILTER (WHERE c.status = 'admin_verified') AS _verified_count,
      COUNT(*) FILTER (WHERE c.status = 'pending') AS _pending_count,
      COUNT(*) FILTER (WHERE c.status = 'failed') AS _failed_count,
      COUNT(*) FILTER (WHERE c.status = 'refunded') AS _refunded_count
    FROM public.alumni_giving_items i
    LEFT JOIN public.alumni_giving_contributions c ON c.giving_item_id = i.id
    WHERE (p_item_id IS NULL OR i.id = p_item_id)
      AND (p_start_date IS NULL OR i.created_at >= p_start_date)
      AND (p_end_date IS NULL OR i.created_at <= p_end_date)
    GROUP BY i.id, i.title, i.purpose_type, i.status, i.goal_amount, i.currency, i.starts_at, i.ends_at
    ORDER BY i.created_at DESC
    LIMIT p_limit
  ),
  aggregate AS (
    SELECT
      NULL::uuid AS _item_id,
      'ALL CAMPAIGNS'::text AS _item_title,
      NULL::text AS _purpose_type,
      NULL::text AS _status,
      NULL::numeric AS _goal_amount,
      NULL::text AS _currency,
      SUM(_total_raised) AS _total_raised,
      SUM(_contributor_count) AS _contributor_count,
      AVG(_avg_contribution) AS _avg_contribution,
      SUM(_confirmed_count) AS _confirmed_count,
      SUM(_verified_count) AS _verified_count,
      SUM(_pending_count) AS _pending_count,
      SUM(_failed_count) AS _failed_count,
      SUM(_refunded_count) AS _refunded_count,
      NULL::numeric AS _conversion_rate,
      NULL::timestamptz AS _started_at,
      NULL::timestamptz AS _ended_at,
      NULL::integer AS _days_active,
      true AS _is_aggregate
    FROM item_stats
  )
  SELECT
    s._item_id AS item_id,
    s._item_title AS item_title,
    s._purpose_type AS purpose_type,
    s._status AS status,
    s._goal_amount AS goal_amount,
    s._currency AS currency,
    s._total_raised AS total_raised,
    s._contributor_count AS contributor_count,
    ROUND(s._avg_contribution, 2) AS avg_contribution,
    s._confirmed_count AS confirmed_count,
    s._verified_count AS verified_count,
    s._pending_count AS pending_count,
    s._failed_count AS failed_count,
    s._refunded_count AS refunded_count,
    CASE
      WHEN s._goal_amount > 0 THEN ROUND((s._total_raised / s._goal_amount) * 100, 2)
      ELSE NULL
    END AS conversion_rate,
    s._started_at AS started_at,
    s._ended_at AS ended_at,
    CASE
      WHEN s._started_at IS NOT NULL THEN GREATEST(0, EXTRACT(DAY FROM COALESCE(s._ended_at, NOW()) - s._started_at)::integer)
      ELSE NULL
    END AS days_active,
    false AS is_aggregate
  FROM item_stats s
  UNION ALL
  SELECT
    a._item_id,
    a._item_title,
    a._purpose_type,
    a._status,
    a._goal_amount,
    a._currency,
    a._total_raised,
    a._contributor_count,
    ROUND(a._avg_contribution, 2),
    a._confirmed_count,
    a._verified_count,
    a._pending_count,
    a._failed_count,
    a._refunded_count,
    a._conversion_rate,
    a._started_at,
    a._ended_at,
    a._days_active,
    a._is_aggregate
  FROM aggregate a
  ORDER BY is_aggregate DESC, item_id NULLS LAST;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_analytics(timestamptz, timestamptz, uuid, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_analytics(timestamptz, timestamptz, uuid, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.export_alumni_giving_analytics(timestamptz, timestamptz, uuid, integer) TO authenticated;


-- === source: 20260615000001_alumni_giving_enterprise_readiness.sql ===
-- ============================================================================
-- Alumni Giving — Enterprise Readiness & Tier Enforcement
-- Date: 2026-06-15
-- Scope:
--   1. Add plan/tier column to profiles
--   2. Create user_subscriptions table
--   3. Add get_user_plan() helper
--   4. Secure get_alumni_giving_item_by_id RPC
--   5. Add export_alumni_giving_audit_events RPC (SIEM / GDPR export)
--   6. Seed new Alumni Giving enterprise feature flags
-- Rules:
--   - All changes reversible (ALTER ADD COLUMN, CREATE TABLE IF NOT EXISTS)
--   - No legacy table modifications
--   - RPCs are SECURITY DEFINER with safe search_path
-- ============================================================================


-- ============================================================================
-- 1. Add plan column to profiles
-- ============================================================================

ALTER TABLE public.profiles
ADD COLUMN IF NOT EXISTS plan TEXT DEFAULT 'starter'
  CHECK (plan IN ('starter', 'plus', 'enterprise', 'employer_pro'));

-- Migration-safe default: all existing users = 'starter'
UPDATE public.profiles SET plan = 'starter' WHERE plan IS NULL;

-- ============================================================================
-- 2. Create user_subscriptions table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.user_subscriptions (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  plan TEXT NOT NULL DEFAULT 'starter',
  add_ons JSONB NOT NULL DEFAULT '[]'::jsonb, -- e.g. ["ai_pack", "giving_pack"]
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'cancelled', 'past_due', 'trialing')),
  trial_ends_at TIMESTAMPTZ,
  current_period_start TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  current_period_end TIMESTAMPTZ,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  UNIQUE (user_id, plan)
);

ALTER TABLE public.user_subscriptions ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.user_subscriptions FORCE ROW LEVEL SECURITY;

CREATE POLICY "user_subscriptions_self_all"
  ON public.user_subscriptions
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "user_subscriptions_admin_read"
  ON public.user_subscriptions
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

CREATE INDEX idx_user_subscriptions_user_id ON public.user_subscriptions(user_id);
CREATE INDEX idx_user_subscriptions_status ON public.user_subscriptions(status);

-- ============================================================================
-- 3. get_user_plan() helper
-- Returns the highest plan: active subscription > profile.plan > 'starter'
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_user_plan(p_user_id uuid DEFAULT auth.uid())
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT plan FROM public.user_subscriptions
     WHERE user_id = p_user_id AND status = 'active'
     ORDER BY current_period_end DESC NULLS LAST
     LIMIT 1),
    (SELECT plan FROM public.profiles WHERE id = p_user_id),
    'starter'
  );
$$;

REVOKE EXECUTE ON FUNCTION public.get_user_plan(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_user_plan(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_plan(uuid) TO authenticated;

-- Convenience overload (no-arg)
CREATE OR REPLACE FUNCTION public.get_user_plan()
RETURNS TEXT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
  SELECT public.get_user_plan(auth.uid());
$$;

REVOKE EXECUTE ON FUNCTION public.get_user_plan() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_user_plan() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_user_plan() TO authenticated;

-- ============================================================================
-- 4. Secure get_alumni_giving_item_by_id RPC
-- Replaces frontend direct table access select('*')
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_alumni_giving_item_by_id(
  p_item_id uuid
)
RETURNS public.alumni_giving_items
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_item public.alumni_giving_items%ROWTYPE;
BEGIN
  SELECT * INTO v_item
  FROM public.alumni_giving_items
  WHERE id = p_item_id;

  IF NOT FOUND THEN
    RETURN NULL;
  END IF;

  -- Non-admin can only view active/completed/rejected/cancelled items
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    IF v_item.status NOT IN ('active', 'completed', 'rejected', 'cancelled') THEN
      RETURN NULL;
    END IF;
  END IF;

  RETURN v_item;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_item_by_id(uuid) TO authenticated;

-- ============================================================================
-- 5. export_alumni_giving_audit_events RPC
-- Enterprise / SIEM / GDPR export of audit trail.
-- Admin only. Supports date range + item filter.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.export_alumni_giving_audit_events(
  p_start_date timestamptz DEFAULT NULL,
  p_end_date timestamptz DEFAULT NULL,
  p_item_id uuid DEFAULT NULL,
  p_limit integer DEFAULT 1000
)
RETURNS TABLE (
  audit_id uuid,
  giving_item_id uuid,
  contribution_id uuid,
  actor_id uuid,
  actor_role text,
  action_code text,
  action_label text,
  old_values jsonb,
  new_values jsonb,
  metadata jsonb,
  source text,
  created_at timestamptz
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    ae.id AS audit_id,
    ae.giving_item_id,
    ae.contribution_id,
    ae.actor_id,
    ae.actor_role,
    ae.action_code,
    ae.action_label,
    ae.old_values,
    ae.new_values,
    ae.metadata,
    ae.source,
    ae.created_at
  FROM public.alumni_giving_audit_events ae
  WHERE (p_item_id IS NULL OR ae.giving_item_id = p_item_id)
    AND (p_start_date IS NULL OR ae.created_at >= p_start_date)
    AND (p_end_date IS NULL OR ae.created_at <= p_end_date)
  ORDER BY ae.created_at DESC
  LIMIT p_limit;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.export_alumni_giving_audit_events(timestamptz, timestamptz, uuid, integer) TO authenticated;

-- ============================================================================
-- 6. Seed new Alumni Giving enterprise feature flags
-- ============================================================================

INSERT INTO public.feature_flags (key, enabled, description)
VALUES
  ('alumni_giving_analytics_export_enabled', false, 'Enable CSV/JSON export of giving analytics for admins'),
  ('alumni_giving_audit_siem_export_enabled', false, 'Enable SIEM-compatible export of Alumni Giving audit events'),
  ('alumni_giving_recurring_enabled', false, 'Enable recurring contribution scheduling'),
  ('alumni_giving_white_label_enabled', false, 'Enable white-label branding on giving pages')
ON CONFLICT (key) DO NOTHING;


-- === source: 20260615000002_alumni_giving_leaderboard.sql ===
-- ============================================================================
-- Alumni Giving — Public Leaderboard (Anonymized)
-- Date: 2026-06-15
-- Scope:
--   1. get_alumni_giving_leaderboard() RPC
-- Returns anonymized aggregate data: top campaigns by total raised.
-- Rules:
--   - No PII exposed
--   - Public read (no auth required, but we keep it authenticated for consistency)
--   - SECURITY DEFINER with safe search_path
-- ============================================================================


CREATE OR REPLACE FUNCTION public.get_alumni_giving_leaderboard(
  p_limit integer DEFAULT 20
)
RETURNS TABLE (
  rank bigint,
  giving_item_id uuid,
  item_title text,
  purpose_type text,
  goal_amount numeric,
  currency text,
  total_raised numeric,
  contributor_count bigint,
  pct_complete numeric,
  days_active integer
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN QUERY
  SELECT
    ROW_NUMBER() OVER (ORDER BY COALESCE(SUM(c.amount), 0) DESC) AS rank,
    i.id AS giving_item_id,
    i.title AS item_title,
    i.purpose_type::text,
    i.goal_amount,
    i.currency,
    COALESCE(SUM(c.amount), 0) AS total_raised,
    COUNT(DISTINCT c.contributor_id) AS contributor_count,
    CASE
      WHEN i.goal_amount > 0 THEN ROUND((COALESCE(SUM(c.amount), 0) / i.goal_amount) * 100, 2)
      ELSE NULL
    END AS pct_complete,
    CASE
      WHEN i.starts_at IS NOT NULL THEN GREATEST(0, EXTRACT(DAY FROM COALESCE(i.ends_at, NOW()) - i.starts_at)::integer)
      ELSE NULL
    END AS days_active
  FROM public.alumni_giving_items i
  LEFT JOIN public.alumni_giving_contributions c
    ON c.giving_item_id = i.id AND c.status IN ('admin_verified', 'confirmed')
  WHERE i.status = 'active'
  GROUP BY i.id, i.title, i.purpose_type, i.goal_amount, i.currency, i.starts_at, i.ends_at
  HAVING COALESCE(SUM(c.amount), 0) > 0
  ORDER BY total_raised DESC
  LIMIT p_limit;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_leaderboard(integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_alumni_giving_leaderboard(integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_alumni_giving_leaderboard(integer) TO authenticated;


-- === source: 20260615000004_alumni_giving_recurring_schedules.sql ===
-- ============================================================================
-- Alumni Giving — Recurring Contribution Schedules (Reminder Model)
-- Date: 2026-06-15
-- Scope:
--   1. Create alumni_giving_recurring_schedules table
--   2. Add RLS policies
--   3. Add RPCs: create, list, cancel
-- Rules:
--   - No auto-charging; this is a reminder + one-click resubmit model
--   - Max 5 active schedules per user to prevent abuse
--   - SECURITY DEFINER RPCs with safe search_path
-- ============================================================================


-- ============================================================================
-- 1. Recurring schedules table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.alumni_giving_recurring_schedules (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  giving_item_id UUID NOT NULL REFERENCES public.alumni_giving_items(id) ON DELETE CASCADE,
  amount NUMERIC(12,2) NOT NULL CHECK (amount > 0),
  currency TEXT NOT NULL DEFAULT 'INR',
  frequency TEXT NOT NULL DEFAULT 'monthly' CHECK (frequency IN ('weekly', 'monthly', 'quarterly', 'yearly')),
  status TEXT NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'paused', 'cancelled', 'completed')),
  start_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  end_date TIMESTAMPTZ,
  next_reminder_date TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  reminder_count INTEGER NOT NULL DEFAULT 0,
  max_reminders INTEGER DEFAULT 12,
  created_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW()
);

ALTER TABLE public.alumni_giving_recurring_schedules ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.alumni_giving_recurring_schedules FORCE ROW LEVEL SECURITY;

CREATE POLICY "recurring_schedules_self_all"
  ON public.alumni_giving_recurring_schedules
  FOR ALL
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "recurring_schedules_admin_read"
  ON public.alumni_giving_recurring_schedules
  FOR SELECT
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()));

CREATE INDEX idx_recurring_schedules_user_id ON public.alumni_giving_recurring_schedules(user_id);
CREATE INDEX idx_recurring_schedules_item_id ON public.alumni_giving_recurring_schedules(giving_item_id);
CREATE INDEX idx_recurring_schedules_status ON public.alumni_giving_recurring_schedules(status);
CREATE INDEX idx_recurring_schedules_next_reminder ON public.alumni_giving_recurring_schedules(next_reminder_date)
  WHERE status = 'active';

-- ============================================================================
-- 2. RPC: create_recurring_schedule
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_recurring_schedule(
  p_giving_item_id uuid,
  p_amount numeric,
  p_currency text DEFAULT 'INR',
  p_frequency text DEFAULT 'monthly',
  p_end_date timestamptz DEFAULT NULL,
  p_max_reminders integer DEFAULT 12
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
  v_active_count integer;
BEGIN
  -- Rate limit: max 5 active schedules per user
  SELECT COUNT(*) INTO v_active_count
  FROM public.alumni_giving_recurring_schedules
  WHERE user_id = auth.uid() AND status = 'active';

  IF v_active_count >= 5 THEN
    RAISE EXCEPTION 'Maximum of 5 active recurring schedules reached';
  END IF;

  -- Validate item exists and is active
  IF NOT EXISTS (
    SELECT 1 FROM public.alumni_giving_items
    WHERE id = p_giving_item_id AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'Giving item not found or not active';
  END IF;

  -- Check for duplicate active schedule on same item
  IF EXISTS (
    SELECT 1 FROM public.alumni_giving_recurring_schedules
    WHERE user_id = auth.uid()
      AND giving_item_id = p_giving_item_id
      AND status = 'active'
  ) THEN
    RAISE EXCEPTION 'Active recurring schedule already exists for this item';
  END IF;

  INSERT INTO public.alumni_giving_recurring_schedules (
    user_id,
    giving_item_id,
    amount,
    currency,
    frequency,
    status,
    start_date,
    end_date,
    next_reminder_date,
    max_reminders
  ) VALUES (
    auth.uid(),
    p_giving_item_id,
    p_amount,
    COALESCE(p_currency, 'INR'),
    COALESCE(p_frequency, 'monthly'),
    'active',
    NOW(),
    p_end_date,
    CASE COALESCE(p_frequency, 'monthly')
      WHEN 'weekly' THEN NOW() + INTERVAL '1 week'
      WHEN 'monthly' THEN NOW() + INTERVAL '1 month'
      WHEN 'quarterly' THEN NOW() + INTERVAL '3 months'
      WHEN 'yearly' THEN NOW() + INTERVAL '1 year'
    END,
    COALESCE(p_max_reminders, 12)
  )
  RETURNING * INTO v_schedule;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) FROM anon;
GRANT EXECUTE ON FUNCTION public.create_recurring_schedule(uuid, numeric, text, text, timestamptz, integer) TO authenticated;

-- ============================================================================
-- 3. RPC: get_my_recurring_schedules
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_my_recurring_schedules()
RETURNS TABLE (
  schedule_id uuid,
  giving_item_id uuid,
  item_title text,
  item_purpose_type text,
  amount numeric,
  currency text,
  frequency text,
  status text,
  start_date timestamptz,
  end_date timestamptz,
  next_reminder_date timestamptz,
  reminder_count integer,
  max_reminders integer,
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
    rs.id AS schedule_id,
    rs.giving_item_id,
    i.title AS item_title,
    i.purpose_type::text AS item_purpose_type,
    rs.amount,
    rs.currency,
    rs.frequency,
    rs.status,
    rs.start_date,
    rs.end_date,
    rs.next_reminder_date,
    rs.reminder_count,
    rs.max_reminders,
    rs.created_at
  FROM public.alumni_giving_recurring_schedules rs
  JOIN public.alumni_giving_items i ON i.id = rs.giving_item_id
  WHERE rs.user_id = auth.uid()
  ORDER BY rs.next_reminder_date ASC;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.get_my_recurring_schedules() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_my_recurring_schedules() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_my_recurring_schedules() TO authenticated;

-- ============================================================================
-- 4. RPC: cancel_recurring_schedule
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cancel_recurring_schedule(
  p_schedule_id uuid
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
BEGIN
  UPDATE public.alumni_giving_recurring_schedules
  SET status = 'cancelled',
      updated_at = NOW()
  WHERE id = p_schedule_id
    AND user_id = auth.uid()
    AND status = 'active'
  RETURNING * INTO v_schedule;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Schedule not found, not active, or not owned by you';
  END IF;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.cancel_recurring_schedule(uuid) TO authenticated;

-- ============================================================================
-- 5. RPC: advance_recurring_schedule (mark reminder sent, update next date)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.advance_recurring_schedule(
  p_schedule_id uuid
)
RETURNS public.alumni_giving_recurring_schedules
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_schedule public.alumni_giving_recurring_schedules%ROWTYPE;
  v_next_date timestamptz;
BEGIN
  SELECT * INTO v_schedule
  FROM public.alumni_giving_recurring_schedules
  WHERE id = p_schedule_id
    AND user_id = auth.uid()
    AND status = 'active';

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Schedule not found, not active, or not owned by you';
  END IF;

  -- Calculate next reminder date
  v_next_date := CASE v_schedule.frequency
    WHEN 'weekly' THEN v_schedule.next_reminder_date + INTERVAL '1 week'
    WHEN 'monthly' THEN v_schedule.next_reminder_date + INTERVAL '1 month'
    WHEN 'quarterly' THEN v_schedule.next_reminder_date + INTERVAL '3 months'
    WHEN 'yearly' THEN v_schedule.next_reminder_date + INTERVAL '1 year'
  END;

  -- Check if we've reached max reminders or end date
  IF v_schedule.reminder_count + 1 >= v_schedule.max_reminders
     OR (v_schedule.end_date IS NOT NULL AND v_next_date > v_schedule.end_date) THEN
    UPDATE public.alumni_giving_recurring_schedules
    SET status = 'completed',
        reminder_count = reminder_count + 1,
        updated_at = NOW()
    WHERE id = p_schedule_id
    RETURNING * INTO v_schedule;
  ELSE
    UPDATE public.alumni_giving_recurring_schedules
    SET next_reminder_date = v_next_date,
        reminder_count = reminder_count + 1,
        updated_at = NOW()
    WHERE id = p_schedule_id
    RETURNING * INTO v_schedule;
  END IF;

  RETURN v_schedule;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.advance_recurring_schedule(uuid) TO authenticated;


-- === source: 20260615000005_alumni_giving_white_label.sql ===
-- ============================================================================
-- Alumni Giving — White-Label Branding
-- Date: 2026-06-15
-- Scope:
--   1. Create institution_settings table with org_branding JSONB
--   2. Add RLS policies
--   3. Add RPCs: get_org_branding, update_org_branding (admin-only)
-- Rules:
--   - Admin-only write
--   - Public read (branding is not sensitive)
--   - SECURITY DEFINER RPCs with safe search_path
-- ============================================================================


-- ============================================================================
-- 1. Institution settings table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.institution_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_name TEXT DEFAULT 'Alumni Association',
  org_branding JSONB NOT NULL DEFAULT '{}'::jsonb,
  -- org_branding schema:
  -- {
  --   "primaryColor": "#2563eb",
  --   "secondaryColor": "#1e40af",
  --   "logoUrl": "https://...",
  --   "faviconUrl": "https://...",
  --   "customCss": "...",
  --   "footerText": "..."
  -- }
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_by UUID REFERENCES public.profiles(id)
);

-- Insert default row if empty
INSERT INTO public.institution_settings (institution_name, org_branding)
SELECT 'Alumni Association', '{}'::jsonb
WHERE NOT EXISTS (SELECT 1 FROM public.institution_settings);

ALTER TABLE public.institution_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institution_settings FORCE ROW LEVEL SECURITY;

CREATE POLICY "institution_settings_public_read"
  ON public.institution_settings
  FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "institution_settings_admin_write"
  ON public.institution_settings
  FOR ALL
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()))
  WITH CHECK (public.app_is_admin_of(auth.uid()));

-- ============================================================================
-- 2. RPC: get_org_branding
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_org_branding()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT org_branding FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1),
    '{}'::jsonb
  );
$$;

REVOKE EXECUTE ON FUNCTION public.get_org_branding() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_org_branding() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_org_branding() TO authenticated;

-- ============================================================================
-- 3. RPC: update_org_branding
-- Admin only. Sanitizes input.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_org_branding(
  p_org_branding jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_allowed_keys text[] := ARRAY['primaryColor', 'secondaryColor', 'logoUrl', 'faviconUrl', 'customCss', 'footerText'];
  v_key text;
  v_sanitized jsonb := '{}'::jsonb;
  v_existing record;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- Sanitize: only allowed keys, strip dangerous CSS/JS
  FOR v_key IN SELECT jsonb_object_keys(p_org_branding) LOOP
    IF v_key = ANY(v_allowed_keys) THEN
      IF v_key = 'customCss' THEN
        -- Strip <script> tags and javascript: URLs
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(regexp_replace(
          regexp_replace(p_org_branding->>v_key, '<script[^>]*>.*?</script>', '', 'gi'),
          'javascript:', '', 'gi'
        )));
      ELSE
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(p_org_branding->>v_key));
      END IF;
    END IF;
  END LOOP;

  SELECT * INTO v_existing FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1;

  IF FOUND THEN
    UPDATE public.institution_settings
    SET org_branding = v_sanitized,
        updated_at = NOW(),
        updated_by = auth.uid()
    WHERE id = v_existing.id;
  ELSE
    INSERT INTO public.institution_settings (institution_name, org_branding, updated_by)
    VALUES ('Alumni Association', v_sanitized, auth.uid());
  END IF;

  RETURN v_sanitized;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.update_org_branding(jsonb) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.update_org_branding(jsonb) FROM anon;
GRANT EXECUTE ON FUNCTION public.update_org_branding(jsonb) TO authenticated;


-- === Tenant isolation (current_tenant_id) ===
ALTER TABLE public.alumni_giving_items ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_ag_items_tenant ON public.alumni_giving_items(tenant_id);
DROP POLICY IF EXISTS "alumni_giving_items_tenant_isolation" ON public.alumni_giving_items;
CREATE POLICY "alumni_giving_items_tenant_isolation" ON public.alumni_giving_items AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.alumni_giving_items FROM PUBLIC;
REVOKE ALL ON public.alumni_giving_items FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alumni_giving_items TO authenticated;

ALTER TABLE public.alumni_giving_item_links ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_ag_item_links_tenant ON public.alumni_giving_item_links(tenant_id);
DROP POLICY IF EXISTS "alumni_giving_item_links_tenant_isolation" ON public.alumni_giving_item_links;
CREATE POLICY "alumni_giving_item_links_tenant_isolation" ON public.alumni_giving_item_links AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.alumni_giving_item_links FROM PUBLIC;
REVOKE ALL ON public.alumni_giving_item_links FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alumni_giving_item_links TO authenticated;

ALTER TABLE public.alumni_giving_contributions ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_ag_contributions_tenant ON public.alumni_giving_contributions(tenant_id);
DROP POLICY IF EXISTS "alumni_giving_contributions_tenant_isolation" ON public.alumni_giving_contributions;
CREATE POLICY "alumni_giving_contributions_tenant_isolation" ON public.alumni_giving_contributions AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.alumni_giving_contributions FROM PUBLIC;
REVOKE ALL ON public.alumni_giving_contributions FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alumni_giving_contributions TO authenticated;

ALTER TABLE public.alumni_giving_audit_events ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_ag_audit_events_tenant ON public.alumni_giving_audit_events(tenant_id);
DROP POLICY IF EXISTS "alumni_giving_audit_events_tenant_isolation" ON public.alumni_giving_audit_events;
CREATE POLICY "alumni_giving_audit_events_tenant_isolation" ON public.alumni_giving_audit_events AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.alumni_giving_audit_events FROM PUBLIC;
REVOKE ALL ON public.alumni_giving_audit_events FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alumni_giving_audit_events TO authenticated;

ALTER TABLE public.alumni_giving_recurring_schedules ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_ag_recurring_schedules_tenant ON public.alumni_giving_recurring_schedules(tenant_id);
DROP POLICY IF EXISTS "alumni_giving_recurring_schedules_tenant_isolation" ON public.alumni_giving_recurring_schedules;
CREATE POLICY "alumni_giving_recurring_schedules_tenant_isolation" ON public.alumni_giving_recurring_schedules AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.alumni_giving_recurring_schedules FROM PUBLIC;
REVOKE ALL ON public.alumni_giving_recurring_schedules FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.alumni_giving_recurring_schedules TO authenticated;

ALTER TABLE public.institution_settings ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_institution_settings_tenant ON public.institution_settings(tenant_id);
DROP POLICY IF EXISTS "institution_settings_tenant_isolation" ON public.institution_settings;
CREATE POLICY "institution_settings_tenant_isolation" ON public.institution_settings AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.institution_settings FROM PUBLIC;
REVOKE ALL ON public.institution_settings FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.institution_settings TO authenticated;

ALTER TABLE public.user_subscriptions ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT current_tenant_id();
CREATE INDEX IF NOT EXISTS idx_user_subscriptions_tenant ON public.user_subscriptions(tenant_id);
DROP POLICY IF EXISTS "user_subscriptions_tenant_isolation" ON public.user_subscriptions;
CREATE POLICY "user_subscriptions_tenant_isolation" ON public.user_subscriptions AS RESTRICTIVE FOR ALL TO authenticated USING (tenant_id = (SELECT current_tenant_id()));
REVOKE ALL ON public.user_subscriptions FROM PUBLIC;
REVOKE ALL ON public.user_subscriptions FROM anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.user_subscriptions TO authenticated;


-- === Feature flags ===
INSERT INTO public.feature_flags (key, enabled, description) VALUES
('alumni_giving_enabled', true, 'Enable the Alumni Giving hub'),
('alumni_giving_recurring_enabled', false, 'Enable recurring contribution scheduling'),
('alumni_giving_analytics_export_enabled', false, 'Enable giving analytics export'),
('alumni_giving_audit_siem_export_enabled', false, 'Enable audit SIEM export'),
('alumni_giving_white_label_enabled', false, 'Enable white-label branding')
ON CONFLICT (key) DO UPDATE SET enabled = EXCLUDED.enabled, description = EXCLUDED.description;

-- === Function grants ===
DO $$
DECLARE r record;
BEGIN
  FOR r IN
    SELECT p.oid, p.proname, pg_get_function_identity_arguments(p.oid) AS args
    FROM pg_proc p
    JOIN pg_namespace n ON n.oid = p.pronamespace
    WHERE n.nspname = 'public'
      AND p.proname IN (
        'can_user_contribute_to_item',
        'create_alumni_giving_item',
        'get_alumni_giving_items_for_entity',
        'submit_alumni_giving_contribution',
        'verify_alumni_giving_contribution',
        'confirm_alumni_giving_contribution',
        'get_my_alumni_giving_contributions',
        'get_alumni_giving_admin_queue',
        'list_active_alumni_giving_items_with_stats',
        'list_all_alumni_giving_items_with_stats',
        'update_alumni_giving_item_status',
        'ensure_alumni_giving_item_for_event_payment',
        'ensure_alumni_giving_item_for_group_campaign',
        'inventory_legacy_alumni_giving_data',
        'backfill_legacy_event_payments',
        'backfill_legacy_group_campaigns',
        'validate_backfill_status',
        'get_alumni_giving_item_stats',
        'get_alumni_giving_item_by_id',
        'export_alumni_giving_audit_events',
        'export_alumni_giving_analytics',
        'get_alumni_giving_leaderboard',
        'create_recurring_schedule',
        'get_my_recurring_schedules',
        'cancel_recurring_schedule',
        'advance_recurring_schedule',
        'get_org_branding',
        'update_org_branding',
        'get_user_plan'
      )
  LOOP
    EXECUTE format('REVOKE ALL ON FUNCTION public.%I(%s) FROM PUBLIC, anon', r.proname, r.args);
    EXECUTE format('GRANT EXECUTE ON FUNCTION public.%I(%s) TO authenticated', r.proname, r.args);
  END LOOP;
END $$;

COMMIT;
