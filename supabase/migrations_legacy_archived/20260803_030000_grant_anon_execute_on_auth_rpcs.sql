-- 20260803_030000_grant_anon_execute_on_auth_rpcs.sql
-- Fix pre-existing HTTP errors: grant anon EXECUTE on 3 RPCs
-- Per P22 RCA: PostgREST schema cache requires anon EXECUTE.
-- Security is enforced inside function bodies via auth.uid() checks.

GRANT EXECUTE ON FUNCTION public.check_account_lockout(text) TO anon;
GRANT EXECUTE ON FUNCTION public.get_tenant_available_locales(uuid) TO anon;
GRANT EXECUTE ON FUNCTION public.get_unread_notification_count() TO anon;
