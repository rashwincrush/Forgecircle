-- ============================================================================
-- FC-P0-1A: Self-role-change prevention hardening
-- Description: Prevents any authenticated admin from changing their own role
--              via safe_change_user_role. This closes privilege escalation where
--              an admin could promote themselves to super_admin.
-- Risk: P0 - Privilege escalation
-- Date: 2026-07-03
-- ============================================================================

BEGIN;

-- Fix safe_change_user_role to block any self-role-change.
CREATE OR REPLACE FUNCTION public.safe_change_user_role(p_user_id uuid, p_new_role text)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_current_role TEXT;
  v_super_admin_count INTEGER;
  v_actor_id UUID := auth.uid();
BEGIN
  -- Only platform admins (admin or super_admin) can change roles
  IF NOT public.is_platform_admin(v_actor_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Forbidden: admin privileges required');
  END IF;

  -- Get current role
  SELECT role INTO v_current_role
  FROM public.profiles
  WHERE id = p_user_id;

  IF v_current_role IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'User not found');
  END IF;

  -- Defense in depth: prevent any self-role-change (promotion or demotion)
  IF p_user_id = v_actor_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You cannot change your own role');
  END IF;

  -- Last-super-admin guard: if demoting FROM super_admin, ensure at least 2 exist
  IF v_current_role = 'super_admin' AND p_new_role != 'super_admin' THEN
    SELECT public.count_super_admins() INTO v_super_admin_count;
    IF v_super_admin_count <= 1 THEN
      RETURN jsonb_build_object('success', false, 'error', 'Cannot demote the last super admin');
    END IF;
  END IF;

  -- Update role
  -- Set the session flag so the trg_block_direct_role_updates trigger allows this
  -- trusted admin path (same pattern used by admin_update_user_role).
  PERFORM set_config('app.allow_role_update', 'on', true);
  UPDATE public.profiles
  SET role = p_new_role::app_role_enum,
      updated_at = now()
  WHERE id = p_user_id;

  -- Audit log
  -- NOTE: The baseline schema references public.audit_logs, but that table does not
  -- exist in this project. We use public.activity_log instead, which is the actual
  -- audit table used by the rest of the application.
  INSERT INTO public.activity_log (description, activity_type, user_id, metadata)
  VALUES ('Admin changed user role', 'role_changed', v_actor_id,
          jsonb_build_object('target_user_id', p_user_id, 'old_role', v_current_role, 'new_role', p_new_role));

  RETURN jsonb_build_object('success', true, 'message', 'Role updated successfully');
END;
$$;

COMMIT;
