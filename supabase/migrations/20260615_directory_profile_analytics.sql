-- Migration: Directory Profile Analytics
-- Date: 2026-06-15
-- Purpose: Track "who viewed my profile" and engagement metrics.

-- ============================================================================
-- 1. PROFILE VIEWS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.profile_views (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  viewer_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  viewed_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  source text DEFAULT 'directory', -- 'directory', 'search', 'connection', 'share'
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_profile_views_viewed ON public.profile_views(viewed_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_profile_views_viewer ON public.profile_views(viewer_id, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_profile_views_unique_daily ON public.profile_views(viewer_id, viewed_id, date_trunc('day', created_at));

ALTER TABLE public.profile_views ENABLE ROW LEVEL SECURITY;

CREATE POLICY "profile_views_select_as_viewed"
  ON public.profile_views
  FOR SELECT
  TO authenticated
  USING (viewed_id = auth.uid() OR public.app_is_admin());

CREATE POLICY "profile_views_insert_own"
  ON public.profile_views
  FOR INSERT
  TO authenticated
  WITH CHECK (viewer_id = auth.uid());

-- ============================================================================
-- 2. PROFILE VIEW COUNT RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_profile_view_stats(p_profile_id uuid)
RETURNS TABLE(
  total_views bigint,
  unique_viewers bigint,
  views_this_week bigint,
  views_this_month bigint,
  top_sources jsonb
)
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
  SELECT
    COUNT(*)::bigint AS total_views,
    COUNT(DISTINCT viewer_id)::bigint AS unique_viewers,
    COUNT(*) FILTER (WHERE created_at >= now() - interval '7 days')::bigint AS views_this_week,
    COUNT(*) FILTER (WHERE created_at >= now() - interval '30 days')::bigint AS views_this_month,
    jsonb_object_agg(source, cnt) FILTER (WHERE source IS NOT NULL) AS top_sources
  FROM (
    SELECT source, COUNT(*) AS cnt
    FROM public.profile_views
    WHERE viewed_id = p_profile_id
    GROUP BY source
  ) sub,
  LATERAL (
    SELECT COUNT(*) AS total FROM public.profile_views WHERE viewed_id = p_profile_id
  ) t
  WHERE p_profile_id = p_profile_id;
$$;

-- ============================================================================
-- 3. LOG PROFILE VIEW RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.log_profile_view(p_viewed_id uuid, p_source text DEFAULT 'directory')
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_viewer uuid := auth.uid();
BEGIN
  IF v_viewer IS NULL OR v_viewer = p_viewed_id THEN
    RETURN;
  END IF;

  -- Deduplicate: one view per viewer per day
  INSERT INTO public.profile_views (viewer_id, viewed_id, source)
  VALUES (v_viewer, p_viewed_id, p_source)
  ON CONFLICT ON CONSTRAINT idx_profile_views_unique_daily DO NOTHING;
END;
$$;

-- ============================================================================
-- 4. GRANTS
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.get_profile_view_stats(uuid) FROM anon;
GRANT EXECUTE ON FUNCTION public.get_profile_view_stats(uuid) TO authenticated;

REVOKE EXECUTE ON FUNCTION public.log_profile_view(uuid, text) FROM anon;
GRANT EXECUTE ON FUNCTION public.log_profile_view(uuid, text) TO authenticated;
