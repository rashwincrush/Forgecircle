-- P0 Fix: Replace direct frontend .update() on profiles with secure RPC
-- Date: 2026-06-14
-- Issue: adminForceMentorUnavailable() in frontend/services/mentorship.ts did a direct
--         supabase.from('profiles').update() bypassing all RPC guards and audit logging.
-- Fix: Create SECURITY DEFINER RPC that checks admin role, updates availability,
--       and writes to mentorship_audit_log.

CREATE OR REPLACE FUNCTION public.admin_force_mentor_unavailable(
  p_user_id UUID
)
RETURNS VOID
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_role TEXT;
BEGIN
  -- Get current user role from JWT app_metadata
  SELECT COALESCE(
    auth.jwt()->'app_metadata'->>'role',
    auth.jwt()->>'role'
  ) INTO v_role;

  -- Admin guard
  IF v_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Forbidden: admin role required'
      USING ERRCODE = 'insufficient_privilege';
  END IF;

  -- Update availability flag
  UPDATE public.profiles
  SET is_available_for_mentorship = false,
      updated_at = NOW()
  WHERE id = p_user_id;

  -- Audit log
  INSERT INTO public.mentorship_audit_log (
    actor_id,
    actor_role,
    entity_type,
    entity_id,
    action,
    old_status,
    new_status,
    reason,
    metadata
  ) VALUES (
    v_current_user_id,
    v_role,
    'mentor_profile',
    p_user_id,
    'availability_changed',
    'available',
    'unavailable',
    'Admin emergency override via admin_force_mentor_unavailable RPC',
    jsonb_build_object('forced_by_admin', v_current_user_id)
  );
END;
$$;

-- Grant execute to authenticated users (the RPC itself checks admin role)
GRANT EXECUTE ON FUNCTION public.admin_force_mentor_unavailable(UUID) TO authenticated;
