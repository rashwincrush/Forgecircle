-- ============================================================================
-- P0-2: BACKEND LAST-SUPER-ADMIN GUARD
-- Prevents demotion/deletion of the final super_admin
-- ============================================================================

BEGIN;

-- Helper: count active super admins
CREATE OR REPLACE FUNCTION public.count_super_admins()
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COUNT(*)::int
  FROM public.profiles
  WHERE role = 'super_admin'
    AND approval_status = 'approved'
    AND is_approved = true;
$$;

-- Safe role change RPC that enforces last-super-admin guard
CREATE OR REPLACE FUNCTION public.safe_change_user_role(
  p_user_id UUID,
  p_new_role TEXT
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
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
  UPDATE public.profiles
  SET role = p_new_role,
      updated_at = now()
  WHERE id = p_user_id;

  -- Audit log
  INSERT INTO public.audit_logs (actor_id, target_id, action, entity_type, details)
  VALUES (v_actor_id, p_user_id, 'role_changed', 'profile',
          jsonb_build_object('old_role', v_current_role, 'new_role', p_new_role));

  RETURN jsonb_build_object('success', true, 'message', 'Role updated successfully');
END;
$$;

-- Safe delete user RPC that enforces last-super-admin guard
CREATE OR REPLACE FUNCTION public.safe_admin_delete_user(
  p_target_user_id UUID
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_target_role TEXT;
  v_super_admin_count INTEGER;
  v_actor_id UUID := auth.uid();
BEGIN
  IF NOT public.is_platform_admin(v_actor_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Forbidden');
  END IF;

  SELECT role INTO v_target_role
  FROM public.profiles
  WHERE id = p_target_user_id;

  IF v_target_role IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'User not found');
  END IF;

  -- Cannot delete yourself
  IF p_target_user_id = v_actor_id THEN
    RETURN jsonb_build_object('success', false, 'error', 'You cannot delete yourself');
  END IF;

  -- Last-super-admin guard
  IF v_target_role = 'super_admin' THEN
    SELECT public.count_super_admins() INTO v_super_admin_count;
    IF v_super_admin_count <= 1 THEN
      RETURN jsonb_build_object('success', false, 'error', 'Cannot delete the last super admin');
    END IF;
  END IF;

  -- Proceed with soft delete ( reuse existing logic pattern )
  UPDATE public.profiles
  SET approval_status = 'rejected',
      is_approved = false,
      is_deleted = true,
      email = email || '.deleted.' || extract(epoch from now())::text,
      updated_at = now()
  WHERE id = p_target_user_id;

  RETURN jsonb_build_object('success', true, 'message', 'User deleted');
END;
$$;

COMMIT;
