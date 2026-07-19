-- =============================================================================
-- FC-Storage-001: csv_files tenant-path isolation
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration (or psql in local rehearsal)
-- =============================================================================
-- Fixes Stage 11 P0 gap #1: csv_files storage policies do not inspect the
-- tenant prefix in the object path. Any authenticated tenant admin could
-- SELECT/INSERT/DELETE objects under another tenant's prefix.
--
-- Path convention enforced: csv_files/{tenantId}/{fileName}
--
-- Also fixes Stage 11 P0 gap #2 (companion code change in
-- import-processor/index.ts and processor.ts): the edge function must reject
-- body.filePath values that do not start with the resolved tenantId.
-- =============================================================================

BEGIN;

-- Idempotently create the bucket (already exists in most environments)
INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'csv_files',
  'csv_files',
  false,
  10485760,
  ARRAY['text/csv', 'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']
)
ON CONFLICT (id) DO NOTHING;

-- Drop legacy tenant-only policies that ignore path tokens.
DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_read_admin"  ON storage.objects;
DROP POLICY IF EXISTS "csv_files_select_admin" ON storage.objects;
DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects;

-- SELECT: caller must be an admin of the tenant encoded in the first path token.
CREATE POLICY "csv_files_select_admin"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

-- INSERT: same tenant-path check; path token[1] must be a valid tenant id.
CREATE POLICY "csv_files_upload_admin"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

-- DELETE: same tenant-path check.
CREATE POLICY "csv_files_delete_admin"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_tenant_admin((storage.foldername(name))[1]::uuid)
  );

COMMIT;
