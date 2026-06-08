-- ============================================================================
-- P1 SEC-003: Remove Broad Bucket Listing Policies
-- Description: Drop broad SELECT policies on avatars and logos buckets.
--              Object-by-path public reads remain intact via public bucket setting.
-- Risk: LOW — UI does not use list() on these buckets.
-- Approval: YES — Part of P1 approved scope.
-- Rollback: 20260607_p1_sec003_remove_avatar_logo_bucket_listing_rollback.sql
-- ============================================================================

begin;

-- Drop broad listing policies. Public URL access to objects by path
-- remains intact because the buckets themselves are public.
DROP POLICY IF EXISTS "avatars_r_public_approved" ON storage.objects;
DROP POLICY IF EXISTS "logos_r_public" ON storage.objects;

commit;
