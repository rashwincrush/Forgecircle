-- ============================================================================
-- NEWS MODULE GAP FIXES
-- Date: 2026-06-15
-- Fixes:
--   1. Auto-sync news.view_count from news_views inserts
--   2. Auto-update news.updated_at on any modification
--   3. Audit logging for news CRUD operations
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) VIEW COUNT SYNC: Increment news.view_count when news_views row inserted
-- ============================================================================

CREATE OR REPLACE FUNCTION public.trg_news_count_views()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $$
BEGIN
  UPDATE public.news
  SET view_count = COALESCE(view_count, 0) + 1
  WHERE id = NEW.news_id;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_count_views ON public.news_views;
CREATE TRIGGER trg_news_count_views
  AFTER INSERT ON public.news_views
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_news_count_views();

COMMENT ON FUNCTION public.trg_news_count_views() IS 'Increments news.view_count when a user views an article';

-- ============================================================================
-- 2) AUTO-TOUCH updated_at ON news TABLE
-- ============================================================================

DROP TRIGGER IF EXISTS trg_news_touch ON public.news;
CREATE TRIGGER trg_news_touch
  BEFORE UPDATE ON public.news
  FOR EACH ROW
  EXECUTE FUNCTION public._touch_updated_at();

-- ============================================================================
-- 3) AUDIT LOGGING FOR NEWS CRUD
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

ALTER TABLE public.news_audit_log ENABLE ROW LEVEL SECURITY;

-- Audit log: admins can read all; users can only read their own actions
DROP POLICY IF EXISTS news_audit_log_select ON public.news_audit_log;
CREATE POLICY news_audit_log_select
ON public.news_audit_log
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  actor_id = auth.uid()
  OR is_platform_admin(auth.uid())
);

-- Audit log: insert is unrestricted (trigger-driven, trusted context)
DROP POLICY IF EXISTS news_audit_log_insert ON public.news_audit_log;
CREATE POLICY news_audit_log_insert
ON public.news_audit_log
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (actor_id = auth.uid());

-- Audit trigger function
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

COMMENT ON FUNCTION public.trg_news_audit() IS 'Logs all news CRUD operations to news_audit_log';

COMMIT;
