-- CIRCLE-256: Add role guard to create_notification function overloads
-- CIRCLE-259: Revoke EXECUTE on maintenance/admin functions from authenticated and anon

-- CIRCLE-256: Role guards added to all 4 create_notification overloads
-- (see applied_migrations_log.sql for full function definitions)

-- CIRCLE-259: Revoke EXECUTE on maintenance/admin functions from authenticated and anon
-- These functions are SECURITY DEFINER and should only be callable by service_role (cron/edge functions)

REVOKE EXECUTE ON FUNCTION public.auto_expire_offer_letters() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.auto_expire_offer_letters() TO service_role;

REVOKE EXECUTE ON FUNCTION public.cleanup_expired_telegram_tokens() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_expired_telegram_tokens() TO service_role;

REVOKE EXECUTE ON FUNCTION public.cleanup_ip_rate_limits() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_ip_rate_limits() TO service_role;

REVOKE EXECUTE ON FUNCTION public.cleanup_old_rate_limit_buckets() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.cleanup_old_rate_limit_buckets() TO service_role;

REVOKE EXECUTE ON FUNCTION public.expire_stale_mentorship_requests() FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.expire_stale_mentorship_requests() TO service_role;

REVOKE EXECUTE ON FUNCTION public.auto_assign_batch_group_for_profile(uuid) FROM anon, authenticated, PUBLIC;
GRANT EXECUTE ON FUNCTION public.auto_assign_batch_group_for_profile(uuid) TO service_role;
