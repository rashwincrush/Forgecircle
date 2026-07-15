-- FC-010 Fix: Add employer block to profiles_select_public RLS policy
-- Date: 2026-07-15
--
-- Defense-in-depth: profiles_select_directory already blocks employers
-- (app_role_of(auth.uid()) <> 'employer'), but profiles_select_public
-- was more permissive and allowed any authenticated user including employers
-- to read approved directory profiles. This aligns the two policies.
--
-- Applied via Supabase MCP on 2026-07-15. This file is the local tracking copy.

BEGIN;

-- Drop the existing permissive policy
DROP POLICY IF EXISTS profiles_select_public ON public.profiles;

-- Recreate with employer block (same as profiles_select_directory pattern)
CREATE POLICY profiles_select_public ON public.profiles
  FOR SELECT
  USING (
    show_in_directory = true
    AND is_deleted = false
    AND is_hidden = false
    AND approval_status = 'approved'
    AND COALESCE(is_active, true) = true
    AND app_role_of(auth.uid()) <> 'employer'
    AND fc_tenant_visible(tenant_id)
  );

COMMIT;
