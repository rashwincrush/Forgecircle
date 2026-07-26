-- 017c_is_admin_like.sql
-- Compatibility helper for legacy is_admin_like checks; implemented canonically.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.is_admin_like(p_user_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  SELECT default_tenant_id INTO v_tenant_id
  FROM forge.profiles
  WHERE id = p_user_id;

  -- Admins, tenant owners, tenant admins, and placement officers are treated as
  -- admin-like for legacy RLS policy compatibility.
  RETURN forge.has_tenant_permission(v_tenant_id, 'tenant.placement.manage')
      OR EXISTS (
        SELECT 1
        FROM forge.tenant_memberships
        WHERE user_id = p_user_id
          AND is_active = true
          AND tenant_role = 'placement_officer'::forge.tenant_role_enum
      )
      OR EXISTS (
        SELECT 1
        FROM forge.tenant_memberships
        WHERE user_id = p_user_id
          AND is_active = true
          AND tenant_role IN ('admin'::forge.tenant_role_enum, 'tenant_admin'::forge.tenant_role_enum, 'institute_owner'::forge.tenant_role_enum)
      );
END;
$$;

REVOKE ALL ON FUNCTION forge.is_admin_like(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.is_admin_like(uuid) TO authenticated, service_role;
