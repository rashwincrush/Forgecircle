-- Rollback for 20260729_100000_phase_d_manifest_rls_enable
-- Disables RLS and drops the deny policy on public._phase_d_cutover_manifest.

BEGIN;

DROP POLICY IF EXISTS phase_d_manifest_deny_app ON public._phase_d_cutover_manifest;
ALTER TABLE IF EXISTS public._phase_d_cutover_manifest DISABLE ROW LEVEL SECURITY;

COMMIT;
