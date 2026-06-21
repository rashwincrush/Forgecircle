-- ============================================================================
-- NEWS COMMENTS TABLE + RLS (P0-1 Fix)
-- Date: 2026-06-17
-- ============================================================================

BEGIN;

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

-- Users can update their own comments (within 24h)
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

-- Users can delete their own comments; admins can delete any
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
-- NEWS COMMENT AUDIT LOG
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

CREATE INDEX IF NOT EXISTS idx_news_comment_audit_comment ON public.news_comment_audit_log(comment_id);
CREATE INDEX IF NOT EXISTS idx_news_comment_audit_news ON public.news_comment_audit_log(news_id);

COMMIT;
