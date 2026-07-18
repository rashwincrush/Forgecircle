-- Remove the temporary USING(true) policy since profiles_tenant_scope now handles platform_admin
DROP POLICY IF EXISTS profiles_select_platform_admin ON public.profiles;
