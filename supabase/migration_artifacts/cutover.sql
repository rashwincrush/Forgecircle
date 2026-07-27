-- SSOT cutover: promote forge to public
-- This script must be run inside a single transaction during an approved maintenance window.
-- Prerequisites:
--   - forge_schema.sql applied cleanly to forge schema
--   - forge_data_migration.sql executed and forge_validation.sql all PASS
--   - application in read-only/maintenance mode
--   - full backup verified

BEGIN;

-- Preflight: ensure no unresolved migration exceptions
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT COUNT(*) INTO v_count FROM public_legacy.migration_exceptions WHERE status = 'open';
  IF v_count > 0 THEN
    RAISE EXCEPTION 'Open migration exceptions exist. Resolve before cutover.';
  END IF;
END $$;

-- Enter write freeze is handled at application layer (maintenance mode).
-- Final delta migration is handled by re-running forge_data_migration.sql with updated timestamps.

-- Atomic schema promotion
ALTER SCHEMA public RENAME TO public_legacy_cutover_swap;
ALTER SCHEMA forge RENAME TO public;

-- Update function search paths from 'forge' to 'public'
-- (Run a follow-up migration to rewrite SECURITY DEFINER functions that hardcode 'forge.')

-- Revoke application roles from old public schema
REVOKE ALL ON ALL TABLES IN SCHEMA public_legacy_cutover_swap FROM anon, authenticated;
REVOKE ALL ON ALL FUNCTIONS IN SCHEMA public_legacy_cutover_swap FROM anon, authenticated;
REVOKE ALL ON ALL SEQUENCES IN SCHEMA public_legacy_cutover_swap FROM anon, authenticated;
REVOKE USAGE ON SCHEMA public_legacy_cutover_swap FROM anon, authenticated;

-- Verify schema rename
DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM information_schema.schemata WHERE schema_name = 'public') THEN
    RAISE EXCEPTION 'public schema not found after rename';
  END IF;
END $$;

COMMIT;

-- Post-cutover: reload PostgREST metadata
SELECT pg_notify('pgrst', 'reload schema');
