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

BEGIN;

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

COMMIT;
