-- CIRCLE-250 follow-up: internal helper was created with default PUBLIC grant.

BEGIN;
REVOKE ALL ON FUNCTION public.require_admin_or_service_role() FROM PUBLIC, anon, authenticated;
COMMIT;
