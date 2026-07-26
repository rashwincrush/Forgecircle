-- 019c_get_current_user_flags.sql
-- Canonical get_current_user_flags for the forge schema.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.get_current_user_flags()
RETURNS TABLE(id uuid, role text, lifecycle_status text, is_fully_approved boolean)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT
    p.id,
    (SELECT tm.tenant_role::text
     FROM forge.tenant_memberships tm
     WHERE tm.user_id = p.id AND tm.is_active = true AND tm.is_default = true
     LIMIT 1
    ) AS role,
    p.lifecycle_status::text AS lifecycle_status,
    (p.lifecycle_status = 'approved') AS is_fully_approved
  FROM forge.profiles p
  WHERE p.id = auth.uid();
$$;

REVOKE ALL ON FUNCTION forge.get_current_user_flags() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_current_user_flags() TO authenticated, service_role;
