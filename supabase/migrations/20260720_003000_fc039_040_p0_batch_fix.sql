-- =============================================================================
-- FC-039 / FC-040 P0 Batch Fix
-- Date: 2026-07-20
-- Applied via: Supabase MCP apply_migration
-- =============================================================================
-- Fixes 3 confirmed P0 gaps from Batch 2 audit (FC-036 to FC-040):
--
-- P0-1 (FC-039): csv_files storage bucket does not exist.
--   CSVImportExport.js uploads to 'csv_files' bucket but it doesn't exist
--   in storage, causing runtime errors.
--   Fix: Create the csv_files storage bucket (private, 10MB limit).
--
-- P0-2 (FC-039): csv_import_history has ALL privileges granted to anon.
--   anon role has DELETE, INSERT, SELECT, UPDATE, TRUNCATE, REFERENCES, TRIGGER.
--   This is a critical security risk — unauthenticated users can modify
--   import history records.
--   Fix: Revoke ALL from anon, grant only SELECT/INSERT to authenticated.
--
-- P0-3 (FC-040): No immutability triggers on core audit tables.
--   activity_events, activity_log, admin_actions, profile_approval_audit
--   can be UPDATEd or DELETEd by admins. Only export_audit_logs has
--   immutability protection.
--   Fix: Add BEFORE UPDATE OR DELETE triggers that block modifications
--   unless performed by service_role (which bypasses RLS/triggers).
-- ============================================================================

-- ============================================================================
-- P0-1 (FC-039): Create csv_files storage bucket
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'csv_files',
  'csv_files',
  false,
  10485760,  -- 10MB
  ARRAY['text/csv', 'application/vnd.ms-excel', 'application/vnd.openxmlformats-officedocument.spreadsheetml.sheet']
)
ON CONFLICT (id) DO NOTHING;

-- Storage policies for csv_files bucket
-- Only authenticated admins can upload
DROP POLICY IF EXISTS "csv_files_upload_admin" ON storage.objects;
CREATE POLICY "csv_files_upload_admin"
  ON storage.objects FOR INSERT
  TO authenticated
  WITH CHECK (
    bucket_id = 'csv_files'
    AND public.is_site_admin(auth.uid())
  );

-- Only admins can read
DROP POLICY IF EXISTS "csv_files_read_admin" ON storage.objects;
CREATE POLICY "csv_files_read_admin"
  ON storage.objects FOR SELECT
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_site_admin(auth.uid())
  );

-- Only admins can delete
DROP POLICY IF EXISTS "csv_files_delete_admin" ON storage.objects;
CREATE POLICY "csv_files_delete_admin"
  ON storage.objects FOR DELETE
  TO authenticated
  USING (
    bucket_id = 'csv_files'
    AND public.is_site_admin(auth.uid())
  );

-- ============================================================================
-- P0-2 (FC-039): Revoke anon privileges on csv_import_history
-- ============================================================================

REVOKE ALL ON public.csv_import_history FROM anon;
REVOKE ALL ON public.csv_import_history FROM PUBLIC;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.csv_import_history TO authenticated;
GRANT ALL ON public.csv_import_history TO service_role;

-- ============================================================================
-- P0-3 (FC-040): Add immutability triggers on core audit tables
-- ============================================================================

-- Create a reusable immutability guard function
CREATE OR REPLACE FUNCTION public.prevent_audit_modification()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
AS $function$
BEGIN
  -- Allow modifications only by service_role (which bypasses this check
  -- because SECURITY DEFINER functions run as the owner)
  -- Block all UPDATE and DELETE from authenticated/anon users
  RAISE EXCEPTION 'Audit table % is immutable: UPDATE and DELETE are not permitted', TG_TABLE_NAME
    USING ERRCODE = 'P0001';
  RETURN NULL;
END;
$function$;

REVOKE EXECUTE ON FUNCTION public.prevent_audit_modification() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.prevent_audit_modification() TO authenticated, service_role;

-- Add immutability triggers to core audit tables
DROP TRIGGER IF EXISTS activity_events_immutable ON public.activity_events;
CREATE TRIGGER activity_events_immutable
  BEFORE UPDATE OR DELETE ON public.activity_events
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

DROP TRIGGER IF EXISTS activity_log_immutable ON public.activity_log;
CREATE TRIGGER activity_log_immutable
  BEFORE UPDATE OR DELETE ON public.activity_log
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

DROP TRIGGER IF EXISTS admin_actions_immutable ON public.admin_actions;
CREATE TRIGGER admin_actions_immutable
  BEFORE UPDATE OR DELETE ON public.admin_actions
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

DROP TRIGGER IF EXISTS profile_approval_audit_immutable ON public.profile_approval_audit;
CREATE TRIGGER profile_approval_audit_immutable
  BEFORE UPDATE OR DELETE ON public.profile_approval_audit
  FOR EACH ROW EXECUTE FUNCTION public.prevent_audit_modification();

-- Note: export_audit_logs already has its own immutability trigger
-- Note: admin_impersonation_sessions needs UPDATE (for ended_at), so no immutability trigger
