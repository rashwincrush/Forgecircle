-- ============================================================================
-- P1 SEC-003 ROLLBACK: Restore Broad Bucket Listing Policies
-- Description: Recreate the exact original policies for avatars and logos.
--              Use only if object listing is required by UI after removal.
-- Risk: MEDIUM — Restores filename listing exposure.
-- Approval Required: YES — Human approval required.
-- ============================================================================

begin;

CREATE POLICY "avatars_r_public_approved" ON storage.objects
FOR SELECT TO anon, authenticated
USING (bucket_id = 'avatars');

CREATE POLICY "logos_r_public" ON storage.objects
FOR SELECT TO anon, authenticated
USING (bucket_id = 'logos');

commit;
