-- 021h_get_my_profile_full.sql
-- Forge-schema version of get_my_profile_full.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_my_profile_full()
RETURNS SETOF forge.profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT * FROM forge.profiles WHERE id = auth.uid();
$$;

REVOKE ALL ON FUNCTION forge.get_my_profile_full() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_my_profile_full() TO authenticated, service_role;
