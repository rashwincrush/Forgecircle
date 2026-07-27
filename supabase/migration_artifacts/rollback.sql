-- SSOT cutover rollback
-- Run this to restore the original public schema if the cutover fails validation.
-- This is an emergency rollback; it must be executed during the maintenance window.

BEGIN;

-- Restore schema names
ALTER SCHEMA public RENAME TO forge_rollback;
ALTER SCHEMA public_legacy_cutover_swap RENAME TO public;

-- Re-apply application grants to restored public schema
-- (Grants should match the original public schema grants captured before cutover.)
GRANT USAGE ON SCHEMA public TO anon, authenticated;
GRANT ALL ON ALL TABLES IN SCHEMA public TO authenticated;
GRANT ALL ON ALL FUNCTIONS IN SCHEMA public TO authenticated;
GRANT ALL ON ALL SEQUENCES IN SCHEMA public TO authenticated;
GRANT SELECT ON ALL TABLES IN SCHEMA public TO anon;

-- Reload PostgREST metadata
SELECT pg_notify('pgrst', 'reload schema');

COMMIT;
