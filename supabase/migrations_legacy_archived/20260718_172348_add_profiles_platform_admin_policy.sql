-- Add a dedicated platform_admin SELECT policy for profiles
-- The existing profiles policies have complex conditions that don't work well
-- with the FORCE RLS + SECURITY DEFINER function chain.
-- A dedicated policy for platform_admin ensures super_admin can see all profiles.
CREATE POLICY profiles_select_platform_admin ON public.profiles
  FOR SELECT TO authenticated
  USING (public.is_platform_admin());
