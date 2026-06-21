-- ============================================================================
-- FEATURE GAP CLOSURE: News, Group Polls, Group Resources
-- ============================================================================
-- Applied: 2026-06-08
-- Priority: HIGH — Product features missing from Alumni Tenant
-- Features:
--   1. News & Content Management (news, news_categories)
--   2. Group Polls (group_polls, group_poll_options, group_poll_votes)
--   3. Group Resources (group_resources)
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) NEWS TABLES
-- ============================================================================

-- News categories for organizing content
CREATE TABLE IF NOT EXISTS public.news_categories (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  name text NOT NULL,
  slug text NOT NULL UNIQUE,
  description text,
  created_at timestamptz DEFAULT now()
);

-- News articles/posts
CREATE TABLE IF NOT EXISTS public.news (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  title text NOT NULL,
  slug text NOT NULL,
  content text NOT NULL,
  excerpt text,
  category_id uuid REFERENCES public.news_categories(id) ON DELETE SET NULL,
  author_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  status text NOT NULL DEFAULT 'draft' CHECK (status IN ('draft', 'pending', 'published', 'archived')),
  featured boolean DEFAULT false,
  view_count integer DEFAULT 0,
  published_at timestamptz,
  expires_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE(slug)
);

-- News view log (for deduplicated view counting)
CREATE TABLE IF NOT EXISTS public.news_views (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  news_id uuid NOT NULL REFERENCES public.news(id) ON DELETE CASCADE,
  user_id uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ip_address text,
  viewed_at timestamptz DEFAULT now(),
  UNIQUE(news_id, user_id)
);

-- ============================================================================
-- 2) GROUP POLLS TABLES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.group_polls (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES public.groups(id) ON DELETE CASCADE,
  created_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  question text NOT NULL,
  description text,
  status text NOT NULL DEFAULT 'active' CHECK (status IN ('active', 'closed', 'archived')),
  is_multiple_choice boolean DEFAULT false,
  ends_at timestamptz,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.group_poll_options (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  poll_id uuid NOT NULL REFERENCES public.group_polls(id) ON DELETE CASCADE,
  option_text text NOT NULL,
  sort_order integer DEFAULT 0,
  created_at timestamptz DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.group_poll_votes (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  poll_id uuid NOT NULL REFERENCES public.group_polls(id) ON DELETE CASCADE,
  option_id uuid NOT NULL REFERENCES public.group_poll_options(id) ON DELETE CASCADE,
  voter_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  UNIQUE(poll_id, voter_id)
);

-- ============================================================================
-- 3) GROUP RESOURCES TABLES
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.group_resources (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id uuid NOT NULL REFERENCES public.groups(id) ON DELETE CASCADE,
  uploaded_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  title text NOT NULL,
  description text,
  resource_type text NOT NULL DEFAULT 'link' CHECK (resource_type IN ('link', 'document', 'image', 'video', 'other')),
  url text,
  storage_path text,
  storage_bucket text DEFAULT 'group-resources',
  file_size integer,
  mime_type text,
  is_pinned boolean DEFAULT false,
  pin_order integer DEFAULT 0,
  download_count integer DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now()
);

-- ============================================================================
-- 4) INDEXES
-- ============================================================================

-- News indexes
CREATE INDEX IF NOT EXISTS idx_news_status ON public.news(status);
CREATE INDEX IF NOT EXISTS idx_news_category ON public.news(category_id);
CREATE INDEX IF NOT EXISTS idx_news_author ON public.news(author_id);
CREATE INDEX IF NOT EXISTS idx_news_featured ON public.news(featured) WHERE featured = true;
CREATE INDEX IF NOT EXISTS idx_news_published ON public.news(published_at) WHERE status = 'published';
CREATE INDEX IF NOT EXISTS idx_news_views_news ON public.news_views(news_id);

-- Poll indexes
CREATE INDEX IF NOT EXISTS idx_group_polls_group ON public.group_polls(group_id);
CREATE INDEX IF NOT EXISTS idx_group_polls_status ON public.group_polls(status);
CREATE INDEX IF NOT EXISTS idx_poll_options_poll ON public.group_poll_options(poll_id);
CREATE INDEX IF NOT EXISTS idx_poll_votes_poll ON public.group_poll_votes(poll_id);
CREATE INDEX IF NOT EXISTS idx_poll_votes_voter ON public.group_poll_votes(voter_id);
CREATE INDEX IF NOT EXISTS idx_poll_votes_option ON public.group_poll_votes(option_id);

-- Resource indexes
CREATE INDEX IF NOT EXISTS idx_group_resources_group ON public.group_resources(group_id);
CREATE INDEX IF NOT EXISTS idx_group_resources_pinned ON public.group_resources(is_pinned) WHERE is_pinned = true;
CREATE INDEX IF NOT EXISTS idx_group_resources_type ON public.group_resources(resource_type);

-- ============================================================================
-- 5) ENABLE ROW LEVEL SECURITY
-- ============================================================================

ALTER TABLE public.news_categories ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.news_views ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_polls ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_poll_options ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_poll_votes ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.group_resources ENABLE ROW LEVEL SECURITY;

-- ============================================================================
-- 6) RLS POLICIES — NEWS
-- ============================================================================

-- News categories: readable by all authenticated, writable by admins
DROP POLICY IF EXISTS news_categories_select ON public.news_categories;
CREATE POLICY news_categories_select
ON public.news_categories
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (true);

DROP POLICY IF EXISTS news_categories_admin ON public.news_categories;
CREATE POLICY news_categories_admin
ON public.news_categories
AS PERMISSIVE
FOR ALL
TO authenticated
USING (is_platform_admin(auth.uid()))
WITH CHECK (is_platform_admin(auth.uid()));

-- News: published visible to approved users; draft/pending only to author/admin
DROP POLICY IF EXISTS news_select_published ON public.news;
CREATE POLICY news_select_published
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  status = 'published'
  AND fc_is_fully_approved(auth.uid())
  AND (expires_at IS NULL OR expires_at > now())
);

DROP POLICY IF EXISTS news_select_own ON public.news;
CREATE POLICY news_select_own
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (author_id = auth.uid());

DROP POLICY IF EXISTS news_select_admin ON public.news;
CREATE POLICY news_select_admin
ON public.news
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (is_platform_admin(auth.uid()));

-- News: insert (author becomes current user)
DROP POLICY IF EXISTS news_insert ON public.news;
CREATE POLICY news_insert
ON public.news
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  author_id = auth.uid()
  AND fc_is_fully_approved(auth.uid())
);

-- News: update (own or admin)
DROP POLICY IF EXISTS news_update ON public.news;
CREATE POLICY news_update
ON public.news
AS PERMISSIVE
FOR UPDATE
TO authenticated
USING (author_id = auth.uid() OR is_platform_admin(auth.uid()))
WITH CHECK (author_id = auth.uid() OR is_platform_admin(auth.uid()));

-- News: delete (own or admin)
DROP POLICY IF EXISTS news_delete ON public.news;
CREATE POLICY news_delete
ON public.news
AS PERMISSIVE
FOR DELETE
TO authenticated
USING (author_id = auth.uid() OR is_platform_admin(auth.uid()));

-- News views: insert only (deduplicated via UNIQUE)
DROP POLICY IF EXISTS news_views_insert ON public.news_views;
CREATE POLICY news_views_insert
ON public.news_views
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (user_id = auth.uid());

DROP POLICY IF EXISTS news_views_select ON public.news_views;
CREATE POLICY news_views_select
ON public.news_views
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (is_platform_admin(auth.uid()));

-- ============================================================================
-- 7) RLS POLICIES — GROUP POLLS
-- ============================================================================

-- Polls: visible to group members
DROP POLICY IF EXISTS group_polls_select ON public.group_polls;
CREATE POLICY group_polls_select
ON public.group_polls
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = group_polls.group_id
      AND gm.user_id = auth.uid()
  )
  OR is_platform_admin(auth.uid())
);

-- Polls: insert by group members
DROP POLICY IF EXISTS group_polls_insert ON public.group_polls;
CREATE POLICY group_polls_insert
ON public.group_polls
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  created_by = auth.uid()
  AND EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = group_polls.group_id
      AND gm.user_id = auth.uid()
  )
);

-- Polls: update by creator or group admin
DROP POLICY IF EXISTS group_polls_update ON public.group_polls;
CREATE POLICY group_polls_update
ON public.group_polls
AS PERMISSIVE
FOR UPDATE
TO authenticated
USING (
  created_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
)
WITH CHECK (
  created_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
);

-- Polls: delete by creator or group admin
DROP POLICY IF EXISTS group_polls_delete ON public.group_polls;
CREATE POLICY group_polls_delete
ON public.group_polls
AS PERMISSIVE
FOR DELETE
TO authenticated
USING (
  created_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
);

-- Poll options: visible to group members
DROP POLICY IF EXISTS poll_options_select ON public.group_poll_options;
CREATE POLICY poll_options_select
ON public.group_poll_options
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.group_polls gp
    JOIN public.group_members gm ON gm.group_id = gp.group_id
    WHERE gp.id = poll_id AND gm.user_id = auth.uid()
  )
  OR is_platform_admin(auth.uid())
);

-- Poll options: insert by poll creator
DROP POLICY IF EXISTS poll_options_insert ON public.group_poll_options;
CREATE POLICY poll_options_insert
ON public.group_poll_options
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1 FROM public.group_polls gp
    WHERE gp.id = poll_id AND gp.created_by = auth.uid()
  )
  OR is_platform_admin(auth.uid())
);

-- Poll votes: insert by group members (one per poll)
DROP POLICY IF EXISTS poll_votes_insert ON public.group_poll_votes;
CREATE POLICY poll_votes_insert
ON public.group_poll_votes
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  voter_id = auth.uid()
  AND EXISTS (
    SELECT 1 FROM public.group_polls gp
    JOIN public.group_members gm ON gm.group_id = gp.group_id
    WHERE gp.id = poll_id AND gm.user_id = auth.uid()
  )
);

-- Poll votes: visible to group members
DROP POLICY IF EXISTS poll_votes_select ON public.group_poll_votes;
CREATE POLICY poll_votes_select
ON public.group_poll_votes
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.group_polls gp
    JOIN public.group_members gm ON gm.group_id = gp.group_id
    WHERE gp.id = poll_id AND gm.user_id = auth.uid()
  )
  OR is_platform_admin(auth.uid())
);

-- ============================================================================
-- 8) RLS POLICIES — GROUP RESOURCES
-- ============================================================================

-- Resources: visible to group members
DROP POLICY IF EXISTS group_resources_select ON public.group_resources;
CREATE POLICY group_resources_select
ON public.group_resources
AS PERMISSIVE
FOR SELECT
TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = group_resources.group_id
      AND gm.user_id = auth.uid()
  )
  OR is_platform_admin(auth.uid())
);

-- Resources: insert by group members
DROP POLICY IF EXISTS group_resources_insert ON public.group_resources;
CREATE POLICY group_resources_insert
ON public.group_resources
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  uploaded_by = auth.uid()
  AND EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = group_resources.group_id
      AND gm.user_id = auth.uid()
  )
);

-- Resources: update by uploader or group admin
DROP POLICY IF EXISTS group_resources_update ON public.group_resources;
CREATE POLICY group_resources_update
ON public.group_resources
AS PERMISSIVE
FOR UPDATE
TO authenticated
USING (
  uploaded_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
)
WITH CHECK (
  uploaded_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
);

-- Resources: delete by uploader or group admin
DROP POLICY IF EXISTS group_resources_delete ON public.group_resources;
CREATE POLICY group_resources_delete
ON public.group_resources
AS PERMISSIVE
FOR DELETE
TO authenticated
USING (
  uploaded_by = auth.uid()
  OR is_group_admin(group_id, auth.uid())
  OR is_platform_admin(auth.uid())
);

COMMIT;

-- ============================================================================
-- POST-DEPLOYMENT VALIDATION
-- ============================================================================

-- Verify tables exist:
-- SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename IN ('news','news_categories','group_polls','group_poll_options','group_poll_votes','group_resources');

-- Verify RLS enabled:
-- SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public' AND tablename IN ('news','group_polls','group_resources');

-- Verify policies:
-- SELECT tablename, policyname, permissive, roles, cmd, qual, with_check
-- FROM pg_policies
-- WHERE schemaname = 'public' AND tablename IN ('news','group_polls','group_resources')
-- ORDER BY tablename, policyname;
