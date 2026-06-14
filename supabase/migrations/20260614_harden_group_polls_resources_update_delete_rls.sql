-- ============================================================================
-- RLS HARDENING: Add UPDATE/DELETE policies for group_polls & group_resources
-- ============================================================================
-- Context: INSERT policies were hardened on 2024-06-10, but UPDATE and DELETE
-- were left with default permissive behavior. This migration restricts
-- UPDATE/DELETE to the creator/uploader, group admin, or platform admin.
--
-- Changes:
--   1. group_polls_update: creator/group-admin/platform-admin only
--   2. group_polls_delete: creator/group-admin/platform-admin only
--   3. group_resources_update: uploader/group-admin/platform-admin only
--   4. group_resources_delete: uploader/group-admin/platform-admin only
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1) group_polls UPDATE
-- ============================================================================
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

-- ============================================================================
-- 2) group_polls DELETE
-- ============================================================================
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

-- ============================================================================
-- 3) group_resources UPDATE
-- ============================================================================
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

-- ============================================================================
-- 4) group_resources DELETE
-- ============================================================================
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
