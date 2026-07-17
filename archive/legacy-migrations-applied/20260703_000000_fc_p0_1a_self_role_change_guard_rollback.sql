-- ============================================================================
-- FC-P0-1A Rollback: Restore original safe_change_user_role behavior
-- Description: Reverts the self-role-change guard if it causes regressions.
--              This restores the original function that only blocked self-demotion.
-- ============================================================================

BEGIN;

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
  -- Only super_admin can change roles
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

  -- Prevent self-demotion
  IF p_user_id = v_actor_id AND p_new_role != 'super_admin' THEN
    RETURN jsonb_build_object('success', false, 'error', 'You cannot demote yourself');
  END IF;

  -- Last-super-admin guard: if demoting FROM super_admin, ensure at least 2 exist
  IF v_current_role = 'super_admin' AND p_new_role != 'super_admin' THEN
    SELECT public.count_super_admins() INTO v_super_admin_count;
    IF v_super_admin_count <= 1 THEN
      RETURN jsonb_build_object('success', false, 'error', 'Cannot demote the last super admin');
    END IF;
  END IF;

  -- Update role
  -- NOTE: The original function did not set app.allow_role_update. If the
  -- trg_block_direct_role_updates trigger is still present, this direct UPDATE
  -- will fail. If that is not desired, use admin_update_user_role instead.
  UPDATE public.profiles
  SET role = p_new_role::app_role_enum,
      updated_at = now()
  WHERE id = p_user_id;

  -- Audit log
  INSERT INTO public.audit_logs (actor_id, target_id, action, entity_type, details)
  VALUES (v_actor_id, p_user_id, 'role_changed', 'profile',
          jsonb_build_object('old_role', v_current_role, 'new_role', p_new_role));

  RETURN jsonb_build_object('success', true, 'message', 'Role updated successfully');
END;
$$;

COMMIT;
