-- Lock down SECURITY DEFINER helper functions in the forge schema.
-- These helpers are used internally by RPCs and RLS policies; they must not
-- be executable by unauthenticated (anon) clients or PUBLIC.

REVOKE EXECUTE ON FUNCTION forge.current_tenant_id() FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION forge.is_tenant_admin() FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION forge.current_tenant_id() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION forge.is_tenant_admin() TO authenticated, service_role;
