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

BEGIN;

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

COMMIT;
