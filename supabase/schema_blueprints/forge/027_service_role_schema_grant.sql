-- 027_service_role_schema_grant.sql
-- Grant USAGE on the forge schema to service_role (and anon) so that
-- server-side scripts and unauthenticated API paths can resolve forge objects.
-- This fixes E2E/global-setup "permission denied for schema forge" errors.

SET search_path = forge, pg_temp;

GRANT USAGE ON SCHEMA forge TO service_role;
GRANT USAGE ON SCHEMA forge TO anon;
