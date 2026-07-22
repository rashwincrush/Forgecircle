-- CIRCLE-307 follow-up: revoke anon/PUBLIC EXECUTE on the new P7b tenant
-- consistency trigger functions. They are invoked by triggers, not directly,
-- and should not be callable by unauthenticated users.

BEGIN;

REVOKE ALL ON FUNCTION public.trg_set_group_members_tenant() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.trg_set_group_posts_tenant() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.trg_set_group_comments_tenant() FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.trg_set_group_members_tenant() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.trg_set_group_posts_tenant() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.trg_set_group_comments_tenant() TO authenticated, service_role;

COMMIT;
