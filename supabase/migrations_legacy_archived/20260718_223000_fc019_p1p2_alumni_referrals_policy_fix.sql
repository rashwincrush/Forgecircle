-- ============================================================================
-- FC-019: Alumni Referrals RLS Policy Hardening (P1 + P2)
-- Date: 2026-07-18
-- Source: Fresh Validation Matrix row FC-019
-- Personas: BackendEngineer, DatabaseRLS, DataIntegrityInvariantOS
-- Councils: DatabaseDataCouncil, BackendAPICouncil
--
-- Fixes:
--   P1: Drop FOR ALL policy "alumni_referrals_owner_insert" (P16 pattern:
--       no USING clause → SELECT/DELETE unrestricted for any authenticated user)
--       Recreate as FOR ALL with BOTH USING and WITH CHECK set to the same
--       expression (shared_by_profile_id = auth.uid()).
--       This restricts SELECT/INSERT/UPDATE/DELETE to the owner only.
--       Note: Supabase Postgres 17 stores FOR INSERT policies as polcmd='a'
--       with polqual=NULL, which still allows SELECT via OR with other policies.
--       The only way to restrict SELECT is to add a USING clause, which requires
--       FOR ALL (FOR INSERT doesn't allow USING). This is the P16 fix pattern.
--
--   P2: Enable FORCE ROW LEVEL SECURITY on alumni_referrals
--       (defense-in-depth — table owner/postgres bypasses RLS without this)
-- ============================================================================

-- P1: Drop the dangerous FOR ALL policy (P16 pattern — no USING clause)
DROP POLICY IF EXISTS "alumni_referrals_owner_insert" ON public.alumni_referrals;

-- P1: Recreate as FOR ALL with BOTH USING and WITH CHECK (P16 fix pattern)
-- USING restricts SELECT/DELETE/UPDATE to owner's rows only
-- WITH CHECK restricts INSERT to owner's rows only
CREATE POLICY "alumni_referrals_owner_insert"
  ON public.alumni_referrals
  FOR ALL
  TO authenticated
  USING (shared_by_profile_id = auth.uid())
  WITH CHECK (shared_by_profile_id = auth.uid());

-- P2: Force RLS so even the table owner (postgres) is subject to policies
ALTER TABLE public.alumni_referrals FORCE ROW LEVEL SECURITY;
