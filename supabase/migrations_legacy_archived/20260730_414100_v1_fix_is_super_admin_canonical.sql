-- P0-3: Fix is_super_admin to use canonical platform_memberships
-- Applied via MCP apply_migration on 2026-07-30
-- Verification: PASS (is_super_admin_uses_platform_memberships=1, is_super_admin_zero_arg_uses_platform_memberships=1)
-- Both overloads (uid uuid) and () now check platform_memberships for platform_owner role.

CREATE OR REPLACE FUNCTION public.is_super_admin(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.platform_memberships pm
    WHERE pm.user_id = uid
      AND pm.platform_role = 'platform_owner'
      AND pm.is_active = true
  );
$$;

CREATE OR REPLACE FUNCTION public.is_super_admin()
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.platform_memberships pm
    WHERE pm.user_id = auth.uid()
      AND pm.platform_role = 'platform_owner'
      AND pm.is_active = true
  );
$$;
