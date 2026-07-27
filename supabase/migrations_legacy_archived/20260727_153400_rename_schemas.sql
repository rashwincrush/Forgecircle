-- Migration: rename_schemas
-- Date: 2026-07-27
-- Purpose: Execute the final Phase D cutover by renaming the legacy public
--   schema to public_legacy and promoting forgecircle_ssot to public.
--   This makes the migrated SSOT objects the live surface for the app.

-- Ensure we have a clean lock; these statements are DDL and will wait briefly.
SET LOCAL lock_timeout = '30s';
SET LOCAL statement_timeout = '120s';

ALTER SCHEMA public RENAME TO public_legacy;
ALTER SCHEMA forgecircle_ssot RENAME TO public;

-- Allow app roles to use the new public schema.
GRANT USAGE ON SCHEMA public TO anon, authenticated, service_role;
