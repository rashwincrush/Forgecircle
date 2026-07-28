-- Migration: 20260728_000500_drop_legacy_role_tables
-- Purpose: FW5 — Drop legacy roles/permissions/user_roles tables and all
--          functions that read from them.
--
-- Prerequisites: FW1-FW4 (20260728_000400) must be applied.
--   - authorize() already dropped (FW2)
--   - get_user_permissions() already dropped (FW4)
--   - check_user_permission_bypass_rls() already dropped (FW4)
--   - get_my_permissions() rewritten to use permission_catalog/role_catalog (FW3)
--
-- Changes:
--   1. Rewrite _is_admin() to delegate to canonical app_is_admin_of()
--      (was reading legacy roles/user_roles tables with dynamic SQL)
--   2. Drop 10 legacy functions that read/write roles/user_roles/permissions:
--      assign_role_bypass_rls, assign_user_role, check_user_role_bypass_rls,
--      get_role_by_name, get_role_id_by_name, get_roles,
--      get_user_roles_bypass_rls, remove_role_bypass_rls, remove_user_role
--   3. Drop user_roles table (6 rows, 1 RLS policy, FK to roles)
--   4. Drop roles table (12 rows)
--   5. Drop permissions table (16 rows)
--
-- Verification: All 10 legacy functions have zero callers from frontend,
--   edge functions, or other DB functions (except _is_admin called by
--   get_role_counts_for_user and get_all_profiles_count_by_role_admin,
--   which are handled by the _is_admin rewrite).
--
-- Rollback: restore _is_admin from git history; recreate tables/functions
--   from git history. Data in roles/permissions/user_roles is derivable
--   from role_catalog/permission_catalog/tenant_memberships/platform_memberships.

-- 1. Rewrite _is_admin to delegate to canonical path ---------------------------
--    app_is_admin_of() → is_admin_like() → has_platform_permission_for_user
--    + has_any_tenant_permission_for_user (canonical since P1a)
CREATE OR REPLACE FUNCTION public._is_admin(uid uuid)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT COALESCE(app_is_admin_of(uid), false);
$function$;

-- 2. Drop legacy functions -----------------------------------------------------
DROP FUNCTION IF EXISTS public.assign_role_bypass_rls(uuid, text);
DROP FUNCTION IF EXISTS public.assign_user_role(uuid, text);
DROP FUNCTION IF EXISTS public.check_user_role_bypass_rls(uuid, text);
DROP FUNCTION IF EXISTS public.get_role_by_name(text);
DROP FUNCTION IF EXISTS public.get_role_id_by_name(text);
DROP FUNCTION IF EXISTS public.get_roles();
DROP FUNCTION IF EXISTS public.get_user_roles_bypass_rls(uuid);
DROP FUNCTION IF EXISTS public.remove_role_bypass_rls(uuid, text);
DROP FUNCTION IF EXISTS public.remove_user_role(uuid, text);

-- 3. Drop user_roles table (FK to roles + RLS policy cascade-dropped) ----------
DROP TABLE IF EXISTS public.user_roles;

-- 4. Drop roles table ----------------------------------------------------------
DROP TABLE IF EXISTS public.roles;

-- 5. Drop permissions table ----------------------------------------------------
DROP TABLE IF EXISTS public.permissions;

-- Grant on rewritten _is_admin (preserve existing grants)
GRANT EXECUTE ON FUNCTION public._is_admin(uuid) TO authenticated, service_role;
