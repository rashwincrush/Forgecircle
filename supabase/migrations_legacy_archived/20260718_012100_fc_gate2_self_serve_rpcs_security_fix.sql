-- ============================================================================
-- Gate 2: Self-Serve RPC Security Fix
-- ============================================================================
-- New SECURITY DEFINER RPCs inherited PUBLIC EXECUTE by default, exposing them
-- to anon. This migration revokes PUBLIC/anon and re-grants authenticated only.
-- It also adds the missing index on tenant_invitations.invited_by FK.
-- ============================================================================

-- Revoke default PUBLIC/anon EXECUTE on the three new SECURITY DEFINER RPCs
REVOKE EXECUTE ON FUNCTION public.create_institution FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.update_institution_branding FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.create_tenant_invitation FROM PUBLIC, anon;

-- Re-grant authenticated and service_role
GRANT EXECUTE ON FUNCTION public.create_institution TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_institution TO service_role;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO service_role;

-- Missing FK index
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_invited_by
  ON public.tenant_invitations (invited_by);

NOTIFY pgrst, 'reload schema';
