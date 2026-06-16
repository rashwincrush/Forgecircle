-- ============================================================================
-- NEWS MODULE ANALYTICS EXPORT + COMMENT RATE LIMITING
-- Date: 2026-06-16
-- Features:
--   1. News analytics export RPC (JSON/CSV ready)
--   2. Comment rate limiting helper
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) NEWS ANALYTICS EXPORT RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.export_news_analytics(
  p_format TEXT DEFAULT 'json',
  p_days INTEGER DEFAULT 30
)
RETURNS TABLE(
  id UUID,
  title TEXT,
  slug TEXT,
  status TEXT,
  view_count BIGINT,
  total_views BIGINT,
  comment_count BIGINT,
  category_name TEXT,
  published_at TIMESTAMPTZ,
  created_at TIMESTAMPTZ
)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    n.id,
    n.title,
    n.slug,
    n.status,
    COALESCE(n.view_count, 0)::bigint AS view_count,
    COUNT(DISTINCT nv.id)::bigint AS total_views,
    COUNT(DISTINCT nc.id)::bigint AS comment_count,
    COALESCE(ncat.name, 'Uncategorized') AS category_name,
    n.published_at,
    n.created_at
  FROM public.news n
  LEFT JOIN public.news_views nv ON nv.news_id = n.id
    AND nv.created_at >= (now() - (p_days || ' days')::interval)
  LEFT JOIN public.news_comments nc ON nc.news_id = n.id
  LEFT JOIN public.news_categories ncat ON ncat.id = n.category_id
  GROUP BY n.id, n.title, n.slug, n.status, n.view_count, ncat.name, n.published_at, n.created_at
  ORDER BY total_views DESC, n.view_count DESC;
$$;

COMMENT ON FUNCTION public.export_news_analytics IS
  'Export news analytics data for admin reporting. Returns aggregated view and comment counts per article.';

-- ============================================================================
-- 2) COMMENT RATE LIMITING HELPER
-- ============================================================================

CREATE OR REPLACE FUNCTION public.check_news_comment_rate_limit(p_user_id UUID DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COUNT(*) < 10
  FROM public.news_comments
  WHERE user_id = p_user_id
    AND created_at > (now() - interval '1 hour');
$$;

COMMENT ON FUNCTION public.check_news_comment_rate_limit IS
  'Returns true if user has posted fewer than 10 comments in the last hour.';

COMMIT;
