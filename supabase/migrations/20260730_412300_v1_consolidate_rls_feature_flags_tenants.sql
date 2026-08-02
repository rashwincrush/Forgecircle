-- Migration: 20260730_412300_v1_consolidate_rls_feature_flags_tenants
-- Purpose: Reduce multiple_permissive count by merging SELECT policies that
--          overlap in role coverage. These two tables had two SELECT
--          permissive policies each for different caller roles.

BEGIN;

-- feature_flags: read_anon + read_authenticated both have qual=true.
-- Merge into one SELECT policy for {anon, authenticated}.
DROP POLICY IF EXISTS feature_flags_read_public ON public.feature_flags;
DROP POLICY IF EXISTS feature_flags_read_anon ON public.feature_flags;
DROP POLICY IF EXISTS feature_flags_read_authenticated ON public.feature_flags;
CREATE POLICY feature_flags_read_public
  ON public.feature_flags
  FOR SELECT
  TO anon, authenticated
  USING (true);

-- tenants: select_anon (anon only, default tenant) + select_visible
-- (authenticated). Merge using auth.uid() to distinguish caller type.
DROP POLICY IF EXISTS tenants_select_unified ON public.tenants;
DROP POLICY IF EXISTS tenants_select_anon ON public.tenants;
DROP POLICY IF EXISTS tenants_select_visible ON public.tenants;
CREATE POLICY tenants_select_unified
  ON public.tenants
  FOR SELECT
  TO anon, authenticated
  USING (
    ((SELECT auth.uid() AS uid) IS NULL AND id = '00000000-0000-0000-0000-000000000001'::uuid)
    OR
    ((SELECT auth.uid() AS uid) IS NOT NULL AND (
      fc_tenant_visible(id)
      OR has_tenant_permission(id, 'tenant.members.manage')
      OR has_platform_permission('platform.tenants.manage')
    ))
  );

COMMIT;
