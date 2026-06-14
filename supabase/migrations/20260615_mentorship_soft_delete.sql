-- P2 Fix: Add soft delete support to mentorship core tables
-- Date: 2026-06-14
-- Issue: No soft delete mechanism meant permanent data loss on deletion and GDPR/compliance risk.
-- Fix: Add is_deleted, deleted_at, deleted_by columns to core tables and update RLS to filter them.

-- mentorship_requests soft delete
ALTER TABLE public.mentorship_requests
  ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS deleted_by UUID DEFAULT NULL REFERENCES public.profiles(id) ON DELETE SET NULL;

-- mentorship_relationships soft delete
ALTER TABLE public.mentorship_relationships
  ADD COLUMN IF NOT EXISTS is_deleted BOOLEAN NOT NULL DEFAULT FALSE,
  ADD COLUMN IF NOT EXISTS deleted_at TIMESTAMPTZ DEFAULT NULL,
  ADD COLUMN IF NOT EXISTS deleted_by UUID DEFAULT NULL REFERENCES public.profiles(id) ON DELETE SET NULL;

-- Update existing RLS policies to exclude soft-deleted rows

-- mentorship_requests: extend SELECT policy
DROP POLICY IF EXISTS "mentorship_requests_parties_select" ON public.mentorship_requests;
CREATE POLICY "mentorship_requests_parties_select"
  ON public.mentorship_requests
  FOR SELECT
  TO authenticated
  USING (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  );

-- mentorship_requests: extend UPDATE policy
DROP POLICY IF EXISTS "mentorship_requests_parties_update" ON public.mentorship_requests;
CREATE POLICY "mentorship_requests_parties_update"
  ON public.mentorship_requests
  FOR UPDATE
  TO authenticated
  USING (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  )
  WITH CHECK (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  );

-- mentorship_relationships: extend SELECT policy
DROP POLICY IF EXISTS "mentorship_relationships_parties_select" ON public.mentorship_relationships;
CREATE POLICY "mentorship_relationships_parties_select"
  ON public.mentorship_relationships
  FOR SELECT
  TO authenticated
  USING (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  );

-- mentorship_relationships: extend UPDATE policy
DROP POLICY IF EXISTS "mentorship_relationships_parties_update" ON public.mentorship_relationships;
CREATE POLICY "mentorship_relationships_parties_update"
  ON public.mentorship_relationships
  FOR UPDATE
  TO authenticated
  USING (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  )
  WITH CHECK (
    is_deleted = FALSE
    AND (
      mentor_id = auth.uid()
      OR mentee_id = auth.uid()
      OR public.is_site_admin()
    )
  );

-- Create soft-delete RPC (admin-only hard delete remains blocked at RLS level)
CREATE OR REPLACE FUNCTION public.mentorship_soft_delete_request(
  p_request_id UUID,
  p_reason TEXT DEFAULT NULL
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id UUID := auth.uid();
  v_req RECORD;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'not_authenticated';
  END IF;

  SELECT * INTO v_req FROM public.mentorship_requests WHERE id = p_request_id;
  IF v_req IS NULL THEN
    RAISE EXCEPTION 'request_not_found';
  END IF;

  -- Only parties or admin can soft-delete
  IF v_req.mentor_id <> v_user_id AND v_req.mentee_id <> v_user_id AND NOT public.is_site_admin() THEN
    RAISE EXCEPTION 'not_authorized';
  END IF;

  UPDATE public.mentorship_requests
  SET is_deleted = TRUE,
      deleted_at = NOW(),
      deleted_by = v_user_id
  WHERE id = p_request_id;

  -- Audit log
  INSERT INTO public.mentorship_audit_log (
    actor_id, actor_role, entity_type, entity_id, action, old_status, new_status, reason
  ) VALUES (
    v_user_id,
    COALESCE((SELECT role FROM public.profiles WHERE id = v_user_id), 'user'),
    'mentorship_request',
    p_request_id,
    'deleted',
    v_req.status,
    'deleted',
    COALESCE(p_reason, 'Soft deleted by user')
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.mentorship_soft_delete_request(UUID, TEXT) TO authenticated;
