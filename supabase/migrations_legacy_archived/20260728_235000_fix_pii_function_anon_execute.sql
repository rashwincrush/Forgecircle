-- Fix public.encrypt_pii_on_write() being executable by anon
-- Revoke from PUBLIC and anon, grant only to authenticated and service_role.
REVOKE EXECUTE ON FUNCTION public.encrypt_pii_on_write() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.encrypt_pii_on_write() TO authenticated, service_role;
