-- 021l_lookup_profiles_by_email.sql
-- Forge-schema version of lookup_profiles_by_email (used by job referrals).

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.lookup_profiles_by_email(p_emails text[])
RETURNS TABLE(id uuid, full_name text, role text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT p.id, p.full_name, forge.app_role_of(p.id) AS role
  FROM forge.profiles p
  WHERE p.email = ANY(p_emails)
    AND p.is_deleted = false;
$$;

REVOKE ALL ON FUNCTION forge.lookup_profiles_by_email(text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.lookup_profiles_by_email(text[]) TO authenticated, service_role;
