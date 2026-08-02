-- Migration: 20260731_030000_v1_fix_role_resolution_and_grants
-- Purpose: Fix the canonical role resolution functions that were broken when
--          profiles.role and profiles.is_admin were removed in favor of
--          profiles.primary_role + platform/tenant memberships. Also close the
--          remaining db_health_check failures (anon-callable functions and
--          public_legacy accessible to authenticated).

BEGIN;

-- =====================================================================
-- 1. Canonical role resolution core
-- =====================================================================

-- get_user_role(uuid): returns 'super_admin' for platform owners/admins,
-- 'admin' for institute/tenant admins, otherwise primary_role with 'user'
-- mapped to 'alumni'.
CREATE OR REPLACE FUNCTION public.get_user_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT
    CASE
      WHEN EXISTS (
        SELECT 1 FROM public.platform_memberships
        WHERE user_id = p_user_id
          AND is_active = true
          AND platform_role::text IN ('platform_owner', 'platform_admin')
      ) THEN 'super_admin'
      WHEN EXISTS (
        SELECT 1 FROM public.tenant_memberships
        WHERE user_id = p_user_id
          AND is_active = true
          AND tenant_role::text IN ('institute_owner', 'tenant_admin', 'admin')
      ) THEN 'admin'
      WHEN p.primary_role = 'user' THEN 'alumni'
      WHEN p.primary_role IS NULL OR p.primary_role = '' THEN 'alumni'
      ELSE p.primary_role
    END
  FROM public.profiles p
  WHERE p.id = p_user_id;
$$;

-- get_user_role() no-arg overload calls the uuid overload.
CREATE OR REPLACE FUNCTION public.get_user_role()
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT public.get_user_role(auth.uid());
$$;

-- get_user_role_safe: same resolution, tolerant for call sites that want
-- a non-error default.
CREATE OR REPLACE FUNCTION public.get_user_role_safe(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COALESCE(public.get_user_role(p_user_id), 'alumni');
$$;

-- app_role_of: pure app role from primary_role, no admin promotion.
CREATE OR REPLACE FUNCTION public.app_role_of(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COALESCE(
    NULLIF(
      CASE
        WHEN p.primary_role = 'user' THEN 'alumni'
        WHEN p.primary_role IS NULL OR p.primary_role = '' THEN 'alumni'
        ELSE p.primary_role
      END,
      ''
    ),
    'alumni'
  )
  FROM public.profiles p
  WHERE p.id = p_user_id;
$$;

-- current_role_text: delegate to app_role_of.
CREATE OR REPLACE FUNCTION public.current_role_text(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
SET row_security TO 'off'
AS $$
BEGIN
  RETURN COALESCE(public.app_role_of(p_user_id), 'alumni');
END;
$$;

-- get_actor_role: delegate to app_role_of.
CREATE OR REPLACE FUNCTION public.get_actor_role(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COALESCE(public.app_role_of(p_user_id), 'alumni');
$$;

-- =====================================================================
-- 2. SQL admin approval functions that referenced profiles.role
-- =====================================================================

CREATE OR REPLACE FUNCTION public.admin_count_profiles_for_approval(
  p_status text DEFAULT NULL::text,
  p_role text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text
)
RETURNS integer
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT count(*)::integer
  FROM public.profiles p
  WHERE
    public.get_user_role(auth.uid()) IN ('admin', 'super_admin')
    AND (p_status IS NULL OR p.approval_status::text = p_status)
    AND (
      p_role IS NULL
      OR (p_role = 'admin' AND p.primary_role IN ('admin', 'super_admin'))
      OR (p_role <> 'admin' AND p.primary_role = p_role)
    )
    AND (
      p_search IS NULL
      OR p.first_name ILIKE '%' || p_search || '%'
      OR p.last_name  ILIKE '%' || p_search || '%'
      OR (p.first_name || ' ' || p.last_name) ILIKE '%' || p_search || '%'
      OR p.email      ILIKE '%' || p_search || '%'
    );
$function$;

CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(
  p_status text DEFAULT NULL::text,
  p_role text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF public.profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT p.*
  FROM public.profiles p
  WHERE
    public.get_user_role(auth.uid()) IN ('admin', 'super_admin')
    AND (p_status IS NULL OR p.approval_status::text = p_status)
    AND (
      p_role IS NULL
      OR (p_role = 'admin' AND p.primary_role IN ('admin', 'super_admin'))
      OR (p_role <> 'admin' AND p.primary_role = p_role)
    )
    AND (
      p_search IS NULL
      OR p.first_name ILIKE '%' || p_search || '%'
      OR p.last_name  ILIKE '%' || p_search || '%'
      OR (p.first_name || ' ' || p.last_name) ILIKE '%' || p_search || '%'
      OR p.email      ILIKE '%' || p_search || '%'
    )
  ORDER BY p.created_at DESC
  LIMIT greatest(coalesce(p_limit, 50), 0)
  OFFSET greatest(coalesce(p_offset, 0), 0);
$function$;

-- =====================================================================
-- 3. revoke_tenant_entitlement: use canonical tenant/platform admin checks
-- =====================================================================

CREATE OR REPLACE FUNCTION public.revoke_tenant_entitlement(p_entitlement_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant uuid := public.current_tenant_id();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT (
    public.is_platform_admin()
    OR EXISTS (
      SELECT 1 FROM public.tenant_memberships
      WHERE user_id = v_user_id
        AND tenant_id = v_tenant
        AND is_active = true
        AND tenant_role::text IN ('institute_owner', 'tenant_admin', 'admin')
    )
  ) THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenant_entitlements
  SET
    status = 'cancelled',
    is_active = false,
    expires_at = now(),
    current_period_end = now(),
    updated_at = now()
  WHERE id = p_entitlement_id
    AND (tenant_id = v_tenant OR public.is_platform_admin());
END;
$$;

-- =====================================================================
-- 4. Lock down function grants exposed by db_health_check
-- =====================================================================

-- 4a. accumulate_notification_digest overloads (SECURITY DEFINER)
REVOKE EXECUTE ON FUNCTION public.accumulate_notification_digest(uuid, text, public.notification_severity, jsonb) FROM PUBLIC, anon;
REVOKE EXECUTE ON FUNCTION public.accumulate_notification_digest(uuid, text, public.notification_severity, jsonb, uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.accumulate_notification_digest(uuid, text, public.notification_severity, jsonb) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.accumulate_notification_digest(uuid, text, public.notification_severity, jsonb, uuid) TO authenticated, service_role;

-- 4b. tenant_entitlements sync trigger (non-SECURITY DEFINER, used by triggers)
REVOKE EXECUTE ON FUNCTION public.trg_tenant_entitlements_sync() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.trg_tenant_entitlements_sync() TO authenticated, service_role;

-- 4c. public_legacy.upsert_department procedure
REVOKE EXECUTE ON PROCEDURE public_legacy.upsert_department(text, text, text) FROM PUBLIC, anon, authenticated;

COMMIT;
