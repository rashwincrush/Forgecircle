-- ============================================================================
-- MIGRATION: News Enterprise Read Tracking + RLS Hardening
-- Date: 2026-06-14
-- Fixes:
--   1. Restores fc_is_fully_approved() guard on news SELECT for non-admin users
--      (removed in 20250611_add_group_news.sql) — defense-in-depth at DB layer.
--   2. Adds ON CONFLICT DO NOTHING to news_views_insert policy comment
--      (the UNIQUE constraint handles deduplication; no schema change needed).
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) Tighten news SELECT: restore approval guard for non-admin authenticated users
--    Admins and group members retain unrestricted access.
--    Pending/rejected users are now blocked at DB level, not just UI level.
-- ============================================================================

DROP POLICY IF EXISTS news_select ON public.news;
CREATE POLICY news_select
ON public.news
FOR SELECT
TO authenticated
USING (
  status = 'published'
  AND (expires_at IS NULL OR expires_at > now())
  AND (
    -- Platform admins see everything (no approval gate)
    is_platform_admin(auth.uid())
    OR (
      -- All other users must be fully approved
      fc_is_fully_approved(auth.uid())
      AND (
        -- Global news: visible to all approved users
        group_id IS NULL
        OR
        -- Group news: visible only to group members
        EXISTS (
          SELECT 1 FROM public.group_members gm
          WHERE gm.group_id = news.group_id
            AND gm.user_id = auth.uid()
        )
      )
    )
  )
);

-- Admins retain full visibility (all statuses, all groups)
DROP POLICY IF EXISTS news_select_admin ON public.news;
CREATE POLICY news_select_admin
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (is_platform_admin(auth.uid()));

-- Authors can always see their own drafts/archived items
DROP POLICY IF EXISTS news_select_own ON public.news;
CREATE POLICY news_select_own
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (author_id = auth.uid());

-- ============================================================================
-- 2) Ensure news_views INSERT policy is present and correct
--    (Allows any authenticated user to record a view; UNIQUE(news_id, user_id)
--    on the table deduplicates — inserts after the first are no-ops via ON CONFLICT)
-- ============================================================================

DROP POLICY IF EXISTS news_views_insert ON public.news_views;
CREATE POLICY news_views_insert
ON public.news_views
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

-- news_views SELECT: admins only (for analytics)
DROP POLICY IF EXISTS news_views_select ON public.news_views;
CREATE POLICY news_views_select
ON public.news_views
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (is_platform_admin(auth.uid()));

COMMIT;
