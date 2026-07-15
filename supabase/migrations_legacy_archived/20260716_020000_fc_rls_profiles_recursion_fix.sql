-- FC-RLS: prevent profiles policy evaluation from recursively querying profiles.
-- The public directory policy calls app_role_of(). Recreate that helper explicitly
-- as SECURITY DEFINER so its role lookup bypasses profiles RLS as intended.

BEGIN;

CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT p.role::text FROM public.profiles p WHERE p.id = p_user_id),
    'alumni'
  );
$$;

REVOKE EXECUTE ON FUNCTION public.app_role_of(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.app_role_of(uuid) TO authenticated, service_role;

-- Keep the employer block and tenant boundary, but use the hardened helper.
DROP POLICY IF EXISTS profiles_select_public ON public.profiles;
CREATE POLICY profiles_select_public ON public.profiles
  FOR SELECT TO authenticated
  USING (
    show_in_directory = true
    AND COALESCE(is_deleted, false) = false
    AND COALESCE(is_hidden, false) = false
    AND approval_status = 'approved'
    AND COALESCE(is_active, true) = true
    AND public.app_role_of((SELECT auth.uid())) <> 'employer'
    AND (
      tenant_id IS NULL
      OR tenant_id = public.current_tenant_id()
    )
  );

COMMIT;
