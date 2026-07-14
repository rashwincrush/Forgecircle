-- Rollback for fc_p2_profile_bookmarks_table_and_rpcs
DROP FUNCTION IF EXISTS public.is_profile_bookmarked(uuid);
DROP FUNCTION IF EXISTS public.get_profile_bookmarks(int, int);
DROP FUNCTION IF EXISTS public.toggle_profile_bookmark(uuid, text);
DROP TABLE IF EXISTS public.profile_bookmarks;
