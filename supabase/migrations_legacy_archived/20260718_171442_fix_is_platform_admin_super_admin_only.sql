-- Fix is_platform_admin() to only return true for 'super_admin'
-- In a multi-tenant system, 'admin' is a tenant-level admin, not a platform admin.
-- Only 'super_admin' should have platform-wide access.
-- This is critical for tenant isolation: if 'admin' users are considered platform admins,
-- they can bypass tenant_id checks and see all tenants' data.

CREATE OR REPLACE FUNCTION public.is_platform_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT COALESCE(public.current_role_text(p_user_id) = 'super_admin', false);
$function$;
