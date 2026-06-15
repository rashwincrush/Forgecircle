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

BEGIN;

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

COMMIT;
