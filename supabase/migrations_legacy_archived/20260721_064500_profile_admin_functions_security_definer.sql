-- =============================================================================
-- Migration: CIRCLE-27 Profile admin helper security hardening
-- Date: 2026-07-21
-- Scope: Make is_admin_like(uuid) and is_admin_or_super_admin_or_service()
--        SECURITY DEFINER with row_security=off so RLS policies evaluate them
--        with owner privileges rather than caller privileges.
-- =============================================================================

-- P0: is_admin_like(uuid) is used by the RESTRICTIVE RLS policy
--     profile_field_templates_governed. It must not be affected by the caller's
--     visibility of public.profiles.
CREATE OR REPLACE FUNCTION public.is_admin_like(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'pg_temp'
SET row_security = 'off'
AS $$
  SELECT COALESCE(
    (SELECT (p.role IN ('admin', 'super_admin', 'placement_officer'))
              OR COALESCE(p.is_admin, false)
     FROM public.profiles p
     WHERE p.id = p_user_id),
    false
  );
$$;

REVOKE EXECUTE ON FUNCTION public.is_admin_like(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_like(uuid) TO authenticated, service_role;

-- P1: is_admin_or_super_admin_or_service() guards the profile_approval_log
--     ALL policy. It reads public.profiles and must not be constrained by the
--     caller's RLS visibility.
CREATE OR REPLACE FUNCTION public.is_admin_or_super_admin_or_service()
RETURNS boolean
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = 'public', 'auth', 'extensions'
SET row_security = 'off'
AS $function$
DECLARE
  has_jwt boolean;
  v_role text;
BEGIN
  has_jwt := current_setting('request.jwt.claims', true) IS NOT NULL;
  IF NOT has_jwt THEN
    RETURN true;
  END IF;

  BEGIN
    IF auth.role() = 'service_role' THEN
      RETURN true;
    END IF;
  EXCEPTION WHEN undefined_function THEN
  END;

  SELECT p.role::text INTO v_role
  FROM public.profiles p
  WHERE p.id = auth.uid();

  RETURN coalesce(v_role, '') IN ('admin', 'super_admin');
END
$function$;

REVOKE EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.is_admin_or_super_admin_or_service() TO authenticated, service_role;
