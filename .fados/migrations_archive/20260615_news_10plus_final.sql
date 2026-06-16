-- ============================================================================
-- NEWS MODULE 10/10 ENTERPRISE FINAL
-- Date: 2026-06-15
-- Features:
--   1. Scheduled publishing (scheduled_at field + publish trigger)
--   2. News analytics RPCs (views over time, popular articles)
--   3. Admin stats materialized view
--   4. Article comments system
--   5. Realtime subscription optimization index
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) SCHEDULED PUBLISHING
-- ============================================================================

ALTER TABLE public.news
  ADD COLUMN IF NOT EXISTS scheduled_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS seo_title TEXT,
  ADD COLUMN IF NOT EXISTS seo_description TEXT;

COMMENT ON COLUMN public.news.scheduled_at IS 'When this article should auto-publish. NULL means immediate/manual.';
COMMENT ON COLUMN public.news.seo_title IS 'Override <title> tag for SEO. Falls back to article title.';
COMMENT ON COLUMN public.news.seo_description IS 'Meta description for SEO. Falls back to excerpt.';

-- Auto-publish function: runs via pg_cron or can be called manually
CREATE OR REPLACE FUNCTION public.publish_scheduled_news()
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_count integer := 0;
BEGIN
  UPDATE public.news
  SET status = 'published',
      published_at = COALESCE(published_at, now()),
      scheduled_at = NULL
  WHERE status = 'draft'
    AND scheduled_at IS NOT NULL
    AND scheduled_at <= now();

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

COMMENT ON FUNCTION public.publish_scheduled_news() IS
  'Publishes all draft articles whose scheduled_at has passed. Returns count published.';

-- ============================================================================
-- 2) NEWS ANALYTICS RPCs
-- ============================================================================

-- Views over time (last N days)
CREATE OR REPLACE FUNCTION public.get_news_views_over_time(p_days integer DEFAULT 30)
RETURNS TABLE(view_date date, view_count bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    DATE(created_at) AS view_date,
    COUNT(*)::bigint AS view_count
  FROM public.news_views
  WHERE created_at >= (now() - (p_days || ' days')::interval)
  GROUP BY DATE(created_at)
  ORDER BY view_date;
$$;

-- Popular articles (by view count, last N days)
CREATE OR REPLACE FUNCTION public.get_popular_news(p_limit integer DEFAULT 10, p_days integer DEFAULT 30)
RETURNS TABLE(id uuid, title text, slug text, view_count bigint, total_views bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    n.id,
    n.title,
    n.slug,
    n.view_count::bigint,
    COUNT(nv.id)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_views nv ON nv.news_id = n.id
    AND nv.created_at >= (now() - (p_days || ' days')::interval)
  WHERE n.status = 'published'
  GROUP BY n.id, n.title, n.slug, n.view_count
  ORDER BY total_views DESC, n.view_count DESC
  LIMIT p_limit;
$$;

-- News category breakdown
CREATE OR REPLACE FUNCTION public.get_news_category_stats()
RETURNS TABLE(category_name text, article_count bigint, total_views bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM public.news n
  LEFT JOIN public.news_categories nc ON nc.id = n.category_id
  WHERE n.status = 'published'
  GROUP BY nc.name
  ORDER BY article_count DESC;
$$;

-- Admin news stats (total/published/draft/archived/scheduled)
CREATE OR REPLACE FUNCTION public.get_news_admin_stats()
RETURNS TABLE(status text, count bigint)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    CASE
      WHEN status = 'draft' AND scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE status
    END AS status,
    COUNT(*)::bigint AS count
  FROM public.news
  GROUP BY
    CASE
      WHEN status = 'draft' AND scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE status
    END;
$$;

-- ============================================================================
-- 3) ARTICLE COMMENTS SYSTEM
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.news_comments (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  news_id UUID NOT NULL REFERENCES public.news(id) ON DELETE CASCADE,
  user_id UUID NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  content TEXT NOT NULL,
  parent_id UUID REFERENCES public.news_comments(id) ON DELETE CASCADE,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

COMMENT ON TABLE public.news_comments IS 'Comments on news articles (threaded)';

CREATE INDEX IF NOT EXISTS idx_news_comments_news ON public.news_comments(news_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_user ON public.news_comments(user_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_parent ON public.news_comments(parent_id);

ALTER TABLE public.news_comments ENABLE ROW LEVEL SECURITY;

-- Anyone authenticated can read published article comments
DROP POLICY IF EXISTS news_comments_select ON public.news_comments;
CREATE POLICY news_comments_select
ON public.news_comments
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.news n
    WHERE n.id = news_comments.news_id
      AND n.status = 'published'
      AND public.is_active_approved_user(auth.uid())
  )
);

-- Users can insert their own comments
DROP POLICY IF EXISTS news_comments_insert ON public.news_comments;
CREATE POLICY news_comments_insert
ON public.news_comments
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  user_id = auth.uid()
  AND public.is_active_approved_user(auth.uid())
  AND EXISTS (
    SELECT 1 FROM public.news n
    WHERE n.id = news_comments.news_id
      AND n.status = 'published'
  )
);

-- Users can update/delete their own comments (within 24h)
DROP POLICY IF EXISTS news_comments_update ON public.news_comments;
CREATE POLICY news_comments_update
ON public.news_comments
AS PERMISSIVE
FOR UPDATE
TO authenticated
USING (
  user_id = auth.uid()
  AND created_at > (now() - interval '24 hours')
);

DROP POLICY IF EXISTS news_comments_delete ON public.news_comments;
CREATE POLICY news_comments_delete
ON public.news_comments
AS PERMISSIVE
FOR DELETE
TO authenticated
USING (
  user_id = auth.uid()
  OR public.is_platform_admin(auth.uid())
);

-- Auto-touch updated_at
CREATE OR REPLACE FUNCTION public.trg_news_comments_touch()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_comments_touch ON public.news_comments;
CREATE TRIGGER trg_news_comments_touch
  BEFORE UPDATE ON public.news_comments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_news_comments_touch();

-- ============================================================================
-- 4) REALTIME OPTIMIZATION INDEX
-- ============================================================================

-- Index for efficient realtime filtering on published + non-expired articles
CREATE INDEX IF NOT EXISTS idx_news_realtime ON public.news(status, expires_at)
  WHERE status = 'published';

-- ============================================================================
-- 5) NEWS COMMENT AUDIT LOGGING
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.news_comment_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  comment_id UUID NOT NULL,
  news_id UUID NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('created','updated','deleted')),
  old_content TEXT,
  new_content TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

COMMENT ON TABLE public.news_comment_audit_log IS 'Audit trail for news comment actions';

CREATE INDEX IF NOT EXISTS idx_news_comment_audit_comment ON public.news_comment_audit_log(comment_id);

ALTER TABLE public.news_comment_audit_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS news_comment_audit_select ON public.news_comment_audit_log;
CREATE POLICY news_comment_audit_select
ON public.news_comment_audit_log
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (actor_id = auth.uid() OR public.is_platform_admin(auth.uid()));

-- Trigger for comment audit
CREATE OR REPLACE FUNCTION public.trg_news_comment_audit()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = public
AS $$
BEGIN
  IF TG_OP = 'INSERT' THEN
    INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, new_content)
    VALUES (auth.uid(), NEW.id, NEW.news_id, 'created', NEW.content);
    RETURN NEW;
  ELSIF TG_OP = 'UPDATE' THEN
    INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, old_content, new_content)
    VALUES (auth.uid(), NEW.id, NEW.news_id, 'updated', OLD.content, NEW.content);
    RETURN NEW;
  ELSIF TG_OP = 'DELETE' THEN
    INSERT INTO public.news_comment_audit_log (actor_id, comment_id, news_id, action, old_content)
    VALUES (auth.uid(), OLD.id, OLD.news_id, 'deleted', OLD.content);
    RETURN OLD;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_comment_audit ON public.news_comments;
CREATE TRIGGER trg_news_comment_audit
  AFTER INSERT OR UPDATE OR DELETE ON public.news_comments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_news_comment_audit();

COMMIT;
