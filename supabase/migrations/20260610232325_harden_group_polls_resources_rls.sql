-- ============================================================================
-- RLS HARDENING: Restrict group polls & resources creation to admin/owner only
-- ============================================================================
-- Context: Group owners and admins should be the only ones who can create
-- polls, resources, and announcements within their groups. Regular members
-- should be able to view, vote, and download, but not create.
--
-- Changes:
--   1. group_polls_insert: members -> admin/owner only
--   2. group_resources_insert: members -> admin/owner only
--   3. Add block_deleted restrictive policies for completeness
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) HARDEN group_polls INSERT
-- ============================================================================

DROP POLICY IF EXISTS group_polls_insert ON public.group_polls;

CREATE POLICY group_polls_insert
ON public.group_polls
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  created_by = auth.uid()
  AND (
    is_group_admin(group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  )
);

-- ============================================================================
-- 2) HARDEN group_resources INSERT
-- ============================================================================

DROP POLICY IF EXISTS group_resources_insert ON public.group_resources;

CREATE POLICY group_resources_insert
ON public.group_resources
AS PERMISSIVE
FOR INSERT
TO authenticated
WITH CHECK (
  uploaded_by = auth.uid()
  AND (
    is_group_admin(group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  )
);

-- ============================================================================
-- 3) ADD block_deleted restrictive policies (completeness)
-- ============================================================================

-- Deleted/inactive users cannot create polls
DROP POLICY IF EXISTS block_deleted_on_group_polls_ins ON public.group_polls;
CREATE POLICY block_deleted_on_group_polls_ins
ON public.group_polls
AS RESTRICTIVE
FOR INSERT
TO authenticated
WITH CHECK (NOT public.app_profile_is_deleted_or_inactive());

-- Deleted/inactive users cannot create poll options
DROP POLICY IF EXISTS block_deleted_on_group_poll_options_ins ON public.group_poll_options;
CREATE POLICY block_deleted_on_group_poll_options_ins
ON public.group_poll_options
AS RESTRICTIVE
FOR INSERT
TO authenticated
WITH CHECK (NOT public.app_profile_is_deleted_or_inactive());

-- Deleted/inactive users cannot vote
DROP POLICY IF EXISTS block_deleted_on_group_poll_votes_ins ON public.group_poll_votes;
CREATE POLICY block_deleted_on_group_poll_votes_ins
ON public.group_poll_votes
AS RESTRICTIVE
FOR INSERT
TO authenticated
WITH CHECK (NOT public.app_profile_is_deleted_or_inactive());

-- Deleted/inactive users cannot upload resources
DROP POLICY IF EXISTS block_deleted_on_group_resources_ins ON public.group_resources;
CREATE POLICY block_deleted_on_group_resources_ins
ON public.group_resources
AS RESTRICTIVE
FOR INSERT
TO authenticated
WITH CHECK (NOT public.app_profile_is_deleted_or_inactive());

COMMIT;
