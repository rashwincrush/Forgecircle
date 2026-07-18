-- Fix: Update profiles_tenant_scope to include platform_admin bypass
DROP POLICY IF EXISTS profiles_tenant_scope ON public.profiles;

CREATE POLICY profiles_tenant_scope ON public.profiles
  FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
