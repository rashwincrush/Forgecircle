-- ============================================================================
-- Phase 5A.2: Revoke anon/PUBLIC EXECUTE on offer/placement RPCs
-- ============================================================================
-- Purpose:
--   Offer and placement mutation RPCs were granted to anon/PUBLIC. These
--   functions require authentication and enforce role/ownership checks in
--   their bodies. Anon should never be able to execute them.
--
-- Functions affected:
--   - create_placement_offer
--   - respond_to_placement_offer
--   - withdraw_placement_offer
--   - send_offer_letter
--   - respond_to_offer
--
-- Note: send_offer_letter has two overloaded signatures; both are revoked.
--
-- Idempotency: REVOKE is idempotent in PostgreSQL (no error if not granted).
-- ============================================================================

-- Placement offer RPCs
REVOKE EXECUTE ON FUNCTION public.create_placement_offer(UUID, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, DATE, TIMESTAMPTZ) FROM anon;
REVOKE EXECUTE ON FUNCTION public.create_placement_offer(UUID, TEXT, TEXT, TEXT, NUMERIC, TEXT, TEXT, DATE, TIMESTAMPTZ) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.respond_to_placement_offer(UUID, TEXT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.respond_to_placement_offer(UUID, TEXT, TEXT) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.withdraw_placement_offer(UUID) FROM anon;
REVOKE EXECUTE ON FUNCTION public.withdraw_placement_offer(UUID) FROM PUBLIC;

-- Employer offer RPCs (legacy and current signatures)
REVOKE EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT, TIMESTAMPTZ) FROM anon;
REVOKE EXECUTE ON FUNCTION public.send_offer_letter(UUID, TEXT, TEXT, TEXT, TIMESTAMPTZ) FROM PUBLIC;

REVOKE EXECUTE ON FUNCTION public.respond_to_offer(UUID, TEXT) FROM anon;
REVOKE EXECUTE ON FUNCTION public.respond_to_offer(UUID, TEXT) FROM PUBLIC;

-- ---------------------------------------------------------------------------
-- Rollback notes
-- ---------------------------------------------------------------------------
-- Re-granting to anon is NOT recommended. If absolutely necessary, inspect the
-- original migrations for the intended grant state.
-- ============================================================================
