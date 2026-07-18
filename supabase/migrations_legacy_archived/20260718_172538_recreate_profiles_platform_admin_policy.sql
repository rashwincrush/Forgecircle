DROP POLICY IF EXISTS profiles_select_platform_admin ON public.profiles;
CREATE POLICY profiles_select_platform_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_platform_admin());
