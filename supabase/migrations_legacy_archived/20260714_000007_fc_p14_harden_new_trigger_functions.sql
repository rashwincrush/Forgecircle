-- ============================================================================
-- FC-P14: Lock down 2 new trigger functions introduced since FC-P9/P12
--
-- Finding: security advisor — block_direct_profile_delete and
-- handle_new_user_tenant_membership are trigger functions (invoked by the DB
-- engine on DELETE/INSERT, never called directly by clients) but still carry
-- anon EXECUTE grants, and block_direct_profile_delete has a mutable search_path.
-- Verified via direct query (not the advisor's cached list) that these are the
-- only 2 of 22 advisor-flagged functions with real anon grants remaining.
-- ============================================================================

REVOKE EXECUTE ON FUNCTION public.block_direct_profile_delete() FROM anon;
REVOKE EXECUTE ON FUNCTION public.handle_new_user_tenant_membership() FROM anon;

CREATE OR REPLACE FUNCTION public.block_direct_profile_delete()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF current_setting('app.bypass_profile_delete_guard', true) != 'true' THEN
    RAISE EXCEPTION 'Direct DELETE on profiles is blocked. Use execute_account_deletion() instead.';
  END IF;
  RETURN OLD;
END;
$function$;
