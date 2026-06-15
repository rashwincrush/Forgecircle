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

BEGIN;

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

COMMIT;
