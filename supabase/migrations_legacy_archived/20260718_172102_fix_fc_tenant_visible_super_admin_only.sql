-- Fix fc_tenant_visible to use is_platform_admin() (super_admin only)
-- Previously used fc_is_admin() which returns true for 'admin' role too,
-- allowing tenant admins to see other tenants' profiles.
CREATE OR REPLACE FUNCTION public.fc_tenant_visible(p_tenant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT
    COALESCE(p_tenant_id, '00000000-0000-0000-0000-000000000001'::uuid) = public.current_tenant_id()
    OR public.is_platform_admin()
$function$;
