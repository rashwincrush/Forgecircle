-- ============================================================================
-- PRODUCTION FIX: Apply missing user-facing objects
-- Date: 2026-06-16
-- Scope: news_comments, analytics RPCs, notification analytics, audit logs
-- Method: Idempotent (IF NOT EXISTS, CREATE OR REPLACE, DROP IF EXISTS)
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) NEWS TABLE COLUMN EXTENSIONS (from 20260615_news_10plus_final.sql)
-- ============================================================================
ALTER TABLE public.news
  ADD COLUMN IF NOT EXISTS scheduled_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS seo_title TEXT,
  ADD COLUMN IF NOT EXISTS seo_description TEXT;

COMMENT ON COLUMN public.news.scheduled_at IS 'When this article should auto-publish. NULL means immediate/manual.';
COMMENT ON COLUMN public.news.seo_title IS 'Override <title> tag for SEO. Falls back to article title.';
COMMENT ON COLUMN public.news.seo_description IS 'Meta description for SEO. Falls back to excerpt.';

-- ============================================================================
-- 2) ACTIVE APPROVED USER HELPER (dependency for news_comments RLS)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.is_active_approved_user(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $function$
  SELECT public.fc_is_fully_approved(p_user_id)
    AND EXISTS (
      SELECT 1 FROM public.profiles p
      WHERE p.id = p_user_id
        AND COALESCE(p.is_deleted, false) = false
        AND COALESCE(p.is_active, true) = true
    );
$function$;

COMMENT ON FUNCTION public.is_active_approved_user() IS
  'True if user is fully approved, active, and not soft-deleted. Use in RLS instead of fc_is_fully_approved for defense-in-depth.';

-- ============================================================================
-- 3) NEWS ANALYTICS RPCs (from 20260615_news_10plus_final.sql)
-- ============================================================================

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
-- 4) ARTICLE COMMENTS SYSTEM (from 20260615_news_10plus_final.sql)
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
-- 5) NEWS COMMENT AUDIT LOG (from 20260615_news_10plus_final.sql)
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

-- ============================================================================
-- 6) NEWS AUDIT LOG (from 20260615_news_gaps_fix.sql)
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.news_audit_log (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  actor_id UUID REFERENCES public.profiles(id) ON DELETE SET NULL,
  entity_id UUID NOT NULL REFERENCES public.news(id) ON DELETE CASCADE,
  action TEXT NOT NULL CHECK (action IN ('created','updated','deleted','published','archived','featured','unfeatured')),
  old_status TEXT,
  new_status TEXT,
  old_featured BOOLEAN,
  new_featured BOOLEAN,
  metadata JSONB DEFAULT '{}',
  created_at TIMESTAMPTZ DEFAULT now()
);

COMMENT ON TABLE public.news_audit_log IS 'Audit trail for news article lifecycle events';

CREATE INDEX IF NOT EXISTS idx_news_audit_log_entity ON public.news_audit_log(entity_id);

ALTER TABLE public.news_audit_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS news_audit_log_select ON public.news_audit_log;
CREATE POLICY news_audit_log_select
ON public.news_audit_log
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  actor_id = auth.uid()
  OR public.is_platform_admin(auth.uid())
);

DROP POLICY IF EXISTS news_audit_log_insert ON public.news_audit_log;
CREATE POLICY news_audit_log_insert
ON public.news_audit_log
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (actor_id = auth.uid());

CREATE OR REPLACE FUNCTION public.trg_news_audit()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $$
DECLARE
  v_action TEXT;
  v_old_status TEXT;
  v_new_status TEXT;
  v_old_featured BOOLEAN;
  v_new_featured BOOLEAN;
BEGIN
  IF TG_OP = 'INSERT' THEN
    v_action := 'created';
    v_new_status := NEW.status;
    v_new_featured := NEW.featured;
  ELSIF TG_OP = 'UPDATE' THEN
    IF OLD.status <> NEW.status THEN
      IF NEW.status = 'published' AND OLD.status <> 'published' THEN
        v_action := 'published';
      ELSIF NEW.status = 'archived' AND OLD.status <> 'archived' THEN
        v_action := 'archived';
      ELSE
        v_action := 'updated';
      END IF;
    ELSIF OLD.featured IS DISTINCT FROM NEW.featured THEN
      v_action := CASE WHEN NEW.featured THEN 'featured' ELSE 'unfeatured' END;
    ELSE
      v_action := 'updated';
    END IF;
    v_old_status := OLD.status;
    v_new_status := NEW.status;
    v_old_featured := OLD.featured;
    v_new_featured := NEW.featured;
  ELSIF TG_OP = 'DELETE' THEN
    v_action := 'deleted';
    v_old_status := OLD.status;
    v_old_featured := OLD.featured;
  END IF;

  INSERT INTO public.news_audit_log (
    actor_id, entity_id, action,
    old_status, new_status, old_featured, new_featured,
    metadata
  ) VALUES (
    COALESCE(auth.uid(), NEW.author_id, OLD.author_id),
    COALESCE(NEW.id, OLD.id),
    v_action,
    v_old_status, v_new_status, v_old_featured, v_new_featured,
    jsonb_build_object(
      'title', COALESCE(NEW.title, OLD.title),
      'slug', COALESCE(NEW.slug, OLD.slug)
    )
  );

  IF TG_OP = 'DELETE' THEN
    RETURN OLD;
  ELSE
    RETURN NEW;
  END IF;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_audit ON public.news;
CREATE TRIGGER trg_news_audit
  AFTER INSERT OR UPDATE OR DELETE ON public.news
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_news_audit();

-- ============================================================================
-- 7) COMMENT RATE LIMITING (from 20260616_news_analytics_export.sql)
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

-- ============================================================================
-- 8) NOTIFICATION ANALYTICS RPC (from 20260616_notification_analytics_export_rpc.sql)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_notification_analytics(p_days integer DEFAULT 30)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT public.app_is_admin_of(v_user_id) INTO v_is_admin;
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  SELECT jsonb_build_object(
    'rows', coalesce(jsonb_agg(row_data), '[]'::jsonb),
    'generated_at', now()
  ) INTO v_result
  FROM (
    SELECT
      type,
      count(*)::int AS total_sent,
      count(*) FILTER (WHERE is_read = true)::int AS read_count,
      count(*) FILTER (WHERE is_read = false)::int AS unread_count,
      CASE WHEN count(*) > 0
        THEN round(100.0 * count(*) FILTER (WHERE is_read = true) / count(*), 2)
        ELSE 0
      END AS read_rate
    FROM public.notifications
    WHERE created_at >= now() - (p_days || ' days')::interval
    GROUP BY type
    ORDER BY total_sent DESC
  ) row_data;

  RETURN v_result;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_notification_analytics(integer) TO authenticated;

COMMENT ON FUNCTION public.get_notification_analytics IS
  'Admin-only analytics: notification delivery stats by type over N days. Returns JSON with rows array.';

COMMIT;
