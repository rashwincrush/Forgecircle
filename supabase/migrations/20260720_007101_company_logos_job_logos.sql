-- =============================================================================
-- Company logos: allow job-specific fallback paths using the poster's user id
-- Date: 2026-07-20
-- =============================================================================
-- Some legacy flows (quick-link job posts, job edits) upload a company logo
-- before a formal companies row exists. Path convention uses the user's own id
-- as the {company_id} token for these fallback logos. Company managers still
-- control paths that match real company rows.
--
-- Path convention:
--   company-logos/{tenant_id}/companies/{company_id | user_id}/{filename}
-- =============================================================================

BEGIN;

DROP POLICY IF EXISTS "company_logos_insert_manager" ON storage.objects;
DROP POLICY IF EXISTS "company_logos_delete_manager" ON storage.objects;

CREATE POLICY "company_logos_insert_manager" ON storage.objects
  FOR INSERT TO authenticated
  WITH CHECK (
    bucket_id = 'company-logos'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'companies'
    AND (
      ((storage.foldername(name))[3])::uuid = auth.uid()
      OR public._is_company_manager(((storage.foldername(name))[3])::uuid)
    )
  );

CREATE POLICY "company_logos_delete_manager" ON storage.objects
  FOR DELETE TO authenticated
  USING (
    bucket_id = 'company-logos'
    AND array_length(storage.foldername(name), 1) >= 4
    AND (storage.foldername(name))[2] = 'companies'
    AND (
      ((storage.foldername(name))[3])::uuid = auth.uid()
      OR public._is_company_manager(((storage.foldername(name))[3])::uuid)
    )
  );

COMMIT;
