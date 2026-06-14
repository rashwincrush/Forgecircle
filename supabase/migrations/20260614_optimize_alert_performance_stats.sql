-- ============================================================================
-- PERFORMANCE OPTIMIZATION: Alert Performance Stats
-- Date: 2026-06-14
-- Problem: get_alert_performance_stats does LEFT JOIN with complex subqueries
--          on every page load, which degrades as job_alerts and jobs tables grow.
-- Solution: Materialized view refreshed on a schedule + RPC simplified to query it.
-- Personas: @DatabaseRLS + @SaaSArchitect
-- ============================================================================

-- ============================================================================
-- 1. Materialized View: alert_performance_stats_mv
-- ============================================================================
CREATE MATERIALIZED VIEW IF NOT EXISTS public.alert_performance_stats_mv AS
SELECT
  ja.user_id,
  ja.id AS alert_id,
  COUNT(j.id)::BIGINT AS total_jobs,
  COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
  ROUND(AVG(
    CASE
      WHEN j.id IS NOT NULL THEN
        COALESCE(
          (
            SELECT COUNT(*) * 20
            FROM UNNEST(ja.keywords) AS alert_keyword
            WHERE alert_keyword ILIKE ANY(
              SELECT '%' || keyword || '%'
              FROM UNNEST(
                ARRAY[
                  COALESCE(j.title, ''),
                  COALESCE(j.description, ''),
                  COALESCE(j.company_name, ''),
                  COALESCE(j.industry, '')
                ]
              ) AS keyword
              WHERE keyword != ''
            )
          ),
          0
        )
      ELSE 0
    END
  ), 0)::NUMERIC AS avg_match_score
FROM job_alerts ja
LEFT JOIN jobs j ON (
  (ja.keywords IS NULL OR ja.keywords = '{}' OR
   EXISTS (
     SELECT 1 FROM UNNEST(ja.keywords) k
     WHERE j.title ILIKE '%' || k || '%'
        OR j.description ILIKE '%' || k || '%'
   )
  )
  AND (ja.location IS NULL OR ja.location = '' OR
       j.location ILIKE '%' || ja.location || '%'
  )
  AND (ja.job_type IS NULL OR ja.job_type = '' OR
       j.job_type = ja.job_type
  )
  AND j.status = 'approved'
  AND j.is_active = true
  AND j.created_at >= ja.created_at
)
WHERE ja.is_active = true
GROUP BY ja.user_id, ja.id;

-- ============================================================================
-- 2. Indexes on Materialized View
-- ============================================================================
CREATE UNIQUE INDEX IF NOT EXISTS idx_alert_perf_mv_user_alert
  ON public.alert_performance_stats_mv (user_id, alert_id);

CREATE INDEX IF NOT EXISTS idx_alert_perf_mv_user_id
  ON public.alert_performance_stats_mv (user_id);

-- ============================================================================
-- 3. Refresh Function (can be called via cron or pg_cron)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.refresh_alert_performance_stats()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  REFRESH MATERIALIZED VIEW CONCURRENTLY public.alert_performance_stats_mv;
END;
$$;

GRANT EXECUTE ON FUNCTION public.refresh_alert_performance_stats() TO authenticated;
GRANT EXECUTE ON FUNCTION public.refresh_alert_performance_stats() TO service_role;

-- ============================================================================
-- 4. Optimized RPC (falls back to dynamic query if MV stale or missing)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_alert_performance_stats(p_user_id UUID)
RETURNS TABLE (
  alert_id UUID,
  total_jobs BIGINT,
  jobs_this_week BIGINT,
  avg_match_score NUMERIC
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Try materialized view first for performance
  RETURN QUERY
  SELECT
    mv.alert_id,
    mv.total_jobs,
    mv.jobs_this_week,
    mv.avg_match_score
  FROM public.alert_performance_stats_mv mv
  WHERE mv.user_id = p_user_id;

  -- If no rows from MV, fall back to dynamic query (handles stale MV or new alerts)
  IF NOT FOUND THEN
    RETURN QUERY
    SELECT
      ja.id AS alert_id,
      COUNT(j.id)::BIGINT AS total_jobs,
      COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
      ROUND(AVG(
        CASE
          WHEN j.id IS NOT NULL THEN
            COALESCE(
              (
                SELECT COUNT(*) * 20
                FROM UNNEST(ja.keywords) AS alert_keyword
                WHERE alert_keyword ILIKE ANY(
                  SELECT '%' || keyword || '%'
                  FROM UNNEST(
                    ARRAY[
                      COALESCE(j.title, ''),
                      COALESCE(j.description, ''),
                      COALESCE(j.company_name, ''),
                      COALESCE(j.industry, '')
                    ]
                  ) AS keyword
                  WHERE keyword != ''
                )
              ),
              0
            )
          ELSE 0
        END
      ), 0)::NUMERIC AS avg_match_score
    FROM job_alerts ja
    LEFT JOIN jobs j ON (
      (ja.keywords IS NULL OR ja.keywords = '{}' OR
       EXISTS (
         SELECT 1 FROM UNNEST(ja.keywords) k
         WHERE j.title ILIKE '%' || k || '%'
            OR j.description ILIKE '%' || k || '%'
       )
      )
      AND (ja.location IS NULL OR ja.location = '' OR
           j.location ILIKE '%' || ja.location || '%'
      )
      AND (ja.job_type IS NULL OR ja.job_type = '' OR
           j.job_type = ja.job_type
      )
      AND j.status = 'approved'
      AND j.is_active = true
      AND j.created_at >= ja.created_at
    )
    WHERE ja.user_id = p_user_id
      AND ja.is_active = true
    GROUP BY ja.id;
  END IF;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alert_performance_stats(UUID) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_alert_performance_stats(UUID) TO service_role;

-- ============================================================================
-- 5. Cron Schedule (refresh every 15 minutes)
-- ============================================================================
-- NOTE: Requires pg_cron extension. Run this manually if pg_cron is available:
-- SELECT cron.schedule('refresh-alert-stats', '*/15 * * * *', 'SELECT public.refresh_alert_performance_stats();');
--
-- If pg_cron is NOT available, set up a cron job in your hosting environment
-- or call refresh_alert_performance_stats() after job creation/approval.

COMMENT ON MATERIALIZED VIEW public.alert_performance_stats_mv IS
  'Pre-computed job alert performance stats. Refresh with REFRESH MATERIALIZED VIEW CONCURRENTLY.';
