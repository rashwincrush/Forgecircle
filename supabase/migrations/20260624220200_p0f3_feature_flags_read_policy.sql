-- ============================================================================
-- P0F3: Allow all authenticated users to read feature flags
-- ============================================================================
--
-- Feature flags are UI/configuration gating values. All authenticated users
-- need to read them to determine whether modules are enabled. Only admins
-- and super_admins should be able to modify them.
--
-- Safe to run on: local development, non-production staging.
-- Do NOT run against production without explicit approval.
--
-- Depends on: 20260624220100_p0f3_placement_officer_rls_rpc.sql
--
-- ============================================================================

BEGIN;

-- Replace the restrictive admin-only policy with a read-only policy for all
-- authenticated users, and an admin-only write policy.
DROP POLICY IF EXISTS "Admins manage features" ON public.feature_flags;

CREATE POLICY "feature_flags_read_all_authenticated"
  ON public.feature_flags
  FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "feature_flags_write_admin_only"
  ON public.feature_flags
  FOR ALL
  TO authenticated
  USING (public.get_user_role(auth.uid()) = ANY (ARRAY['admin'::text, 'super_admin'::text]))
  WITH CHECK (public.get_user_role(auth.uid()) = ANY (ARRAY['admin'::text, 'super_admin'::text]));

COMMIT;
