-- ============================================================================
-- Help & Feedback OS — Batch 1A: P0 Security Patch
-- Date: 2026-06-13
-- Scope: Harden user_feedback RLS, revoke unsafe grants, add admin_update_feedback_status RPC
-- No new schema. No UI redesign. No AI.
-- ============================================================================

begin;

-- ----------------------------------------------------------------------------
-- 1. RPC: admin_update_feedback_status
-- SECURITY DEFINER. Fixed search_path. Only super_admin or admin can call.
-- Validates status enum. Returns updated row.
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.admin_update_feedback_status(
  p_feedback_id uuid,
  p_status text
)
RETURNS public.user_feedback
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_admin boolean;
  v_is_super boolean;
  v_allowed_statuses text[] := ARRAY['pending', 'in_progress', 'completed'];
  v_result public.user_feedback;
BEGIN
  -- Caller must be authenticated
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Only admins or super_admins can update feedback status
  v_is_admin := public.app_is_admin();
  v_is_super := public.is_super_admin();

  IF NOT v_is_admin AND NOT v_is_super THEN
    RAISE EXCEPTION 'forbidden: only admins can update feedback status'
      USING ERRCODE = '42501';
  END IF;

  -- Validate status value
  IF p_status IS NULL OR NOT (p_status = ANY(v_allowed_statuses)) THEN
    RAISE EXCEPTION 'invalid_status: must be one of pending, in_progress, completed'
      USING ERRCODE = '22023';
  END IF;

  -- Perform update and return updated row
  UPDATE public.user_feedback
  SET status = p_status
  WHERE id = p_feedback_id
  RETURNING * INTO v_result;

  IF v_result.id IS NULL THEN
    RAISE EXCEPTION 'not_found: feedback record does not exist'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.admin_update_feedback_status(uuid, text) OWNER TO "postgres";

COMMENT ON FUNCTION public.admin_update_feedback_status IS
  'Admin-only RPC to update user_feedback status. Validates caller is admin/super_admin and status is in allowed enum.';

-- ----------------------------------------------------------------------------
-- 2. Revoke unsafe grants on user_feedback
-- ----------------------------------------------------------------------------

REVOKE ALL ON TABLE public.user_feedback FROM "anon";
REVOKE ALL ON TABLE public.user_feedback FROM "authenticated";

-- Minimum required privileges for authenticated users:
-- SELECT: needed for RLS policy evaluation (even though current policy restricts to super_admin)
-- INSERT: needed for approved users to submit feedback
GRANT SELECT, INSERT ON TABLE public.user_feedback TO "authenticated";

-- Service_role retains full access for edge functions / service operations
GRANT ALL ON TABLE public.user_feedback TO "service_role";

-- ----------------------------------------------------------------------------
-- 3. Drop and recreate hardened RLS policies on user_feedback
-- ----------------------------------------------------------------------------

-- Drop existing policies
DROP POLICY IF EXISTS "Allow insert for all users" ON public.user_feedback;
DROP POLICY IF EXISTS "user_feedback_select_privileged" ON public.user_feedback;
DROP POLICY IF EXISTS "user_feedback_update_super_only" ON public.user_feedback;

-- INSERT: only fully approved and active (not deleted/inactive, not rejected) authenticated users
CREATE POLICY "user_feedback_insert_approved_only"
  ON public.user_feedback
  FOR INSERT
  TO authenticated
  WITH CHECK (
    auth.uid() IS NOT NULL
    AND public.fc_is_fully_approved()
    AND NOT public.app_profile_is_deleted_or_inactive()
    AND NOT public.app_profile_is_rejected()
  );

-- SELECT: super_admin only (maintains current behavior, removes hardcoded UUID)
CREATE POLICY "user_feedback_select_super_only"
  ON public.user_feedback
  FOR SELECT
  TO authenticated
  USING (public.is_super_admin());

-- UPDATE: super_admin only (maintains current behavior)
CREATE POLICY "user_feedback_update_super_only"
  ON public.user_feedback
  FOR UPDATE
  TO authenticated
  USING (public.is_super_admin())
  WITH CHECK (public.is_super_admin());

-- DELETE: super_admin only (defense-in-depth; no direct frontend delete path exists)
CREATE POLICY "user_feedback_delete_super_only"
  ON public.user_feedback
  FOR DELETE
  TO authenticated
  USING (public.is_super_admin());

-- ----------------------------------------------------------------------------
-- 4. Ensure RLS is enabled (idempotent)
-- ----------------------------------------------------------------------------

ALTER TABLE public.user_feedback ENABLE ROW LEVEL SECURITY;

-- Force RLS for table owner as well (defense-in-depth)
ALTER TABLE public.user_feedback FORCE ROW LEVEL SECURITY;

commit;
