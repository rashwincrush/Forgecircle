-- Fix: profiles_default_select RLS policy blocked platform-only users from reading their own profile
-- Root cause: Policy only allowed SELECT if user had tenant_memberships matching profiles.tenant_id
-- Platform-only users (platform_admin, implementation_officer, etc.) have no tenant membership
-- Fix: Add OR profiles.id = auth.uid() so users can always read their own profile row
DROP POLICY IF EXISTS profiles_default_select ON public.profiles;
CREATE POLICY profiles_default_select ON public.profiles
  FOR SELECT
  USING (
    is_service_role()
    OR profiles.id = (SELECT auth.uid() AS uid)
    OR EXISTS (
      SELECT 1 FROM tenant_memberships tm
      WHERE tm.tenant_id = profiles.tenant_id
        AND tm.user_id = (SELECT auth.uid() AS uid)
        AND tm.is_active = true
    )
  );
