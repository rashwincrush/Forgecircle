-- ============================================================================
-- FEATURE: Group-specific Announcements (News)
-- ============================================================================
-- Adds group-scoped news so group admins can post announcements
-- visible only to their group members, alongside global news.
-- ============================================================================

BEGIN;

-- 1) Add group_id to news table (nullable; NULL = global/institutional news)
ALTER TABLE public.news
  ADD COLUMN IF NOT EXISTS group_id uuid REFERENCES public.groups(id) ON DELETE CASCADE;

-- 2) Indexes for performance
CREATE INDEX IF NOT EXISTS idx_news_group_id ON public.news(group_id) WHERE group_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_news_group_status ON public.news(group_id, status) WHERE group_id IS NOT NULL;

-- 3) Enable RLS on news if not already enabled
ALTER TABLE public.news ENABLE ROW LEVEL SECURITY;

-- 4) RLS Policies

-- Select: anyone can see published global news; group members can see published group news
DROP POLICY IF EXISTS news_select ON public.news;
CREATE POLICY news_select
ON public.news
FOR SELECT
TO authenticated
USING (
  status = 'published'
  AND (
    -- Global news (no group) visible to all authenticated users
    group_id IS NULL
    OR
    -- Group news visible only to members of that group
    EXISTS (
      SELECT 1 FROM public.group_members gm
      WHERE gm.group_id = news.group_id
        AND gm.user_id = auth.uid()
    )
    OR is_platform_admin(auth.uid())
  )
);

-- Insert: platform admins can insert global news; group admins can insert group news
DROP POLICY IF EXISTS news_insert ON public.news;
CREATE POLICY news_insert
ON public.news
FOR INSERT
TO authenticated
WITH CHECK (
  -- Global news: platform admin only
  (group_id IS NULL AND is_platform_admin(auth.uid()))
  OR
  -- Group news: group admin or platform admin
  (group_id IS NOT NULL AND (
    is_group_admin(news.group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  ))
);

-- Update: platform admins can update global news; group admins can update their group's news
DROP POLICY IF EXISTS news_update ON public.news;
CREATE POLICY news_update
ON public.news
FOR UPDATE
TO authenticated
USING (
  (group_id IS NULL AND is_platform_admin(auth.uid()))
  OR
  (group_id IS NOT NULL AND (
    is_group_admin(news.group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  ))
)
WITH CHECK (
  (group_id IS NULL AND is_platform_admin(auth.uid()))
  OR
  (group_id IS NOT NULL AND (
    is_group_admin(news.group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  ))
);

-- Delete: same rules as update
DROP POLICY IF EXISTS news_delete ON public.news;
CREATE POLICY news_delete
ON public.news
FOR DELETE
TO authenticated
USING (
  (group_id IS NULL AND is_platform_admin(auth.uid()))
  OR
  (group_id IS NOT NULL AND (
    is_group_admin(news.group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  ))
);

COMMIT;
