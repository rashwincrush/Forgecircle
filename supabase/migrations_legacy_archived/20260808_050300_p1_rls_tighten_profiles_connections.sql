-- P1 RLS tightening for profiles and connections
-- Adds RESTRICTIVE policies that AND with existing permissive policies.

CREATE POLICY profiles_select_restrictive ON public.profiles
  AS RESTRICTIVE
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR id = (SELECT auth.uid() AS uid)
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_platform_permission('platform.tenants.manage')
    OR (
      tenant_id = public.current_tenant_id()
      AND COALESCE(is_deleted, false) = false
      AND COALESCE(is_active, true) = true
      AND COALESCE(show_in_directory, true) = true
      AND approval_status = 'approved'::public.profile_approval_status
      AND COALESCE(primary_role, '') <> 'employer'
    )
  );

CREATE POLICY connections_select_restrictive ON public.connections
  AS RESTRICTIVE
  FOR SELECT TO authenticated
  USING (
    public.is_service_role()
    OR requester_id = (SELECT auth.uid() AS uid)
    OR recipient_id = (SELECT auth.uid() AS uid)
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_platform_permission('platform.tenants.manage')
  );
