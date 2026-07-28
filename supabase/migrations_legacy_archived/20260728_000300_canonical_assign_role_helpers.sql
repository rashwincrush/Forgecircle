-- Migration: 20260728_000300_canonical_assign_role_helpers
-- Purpose: P2 — Add canonical can_assign_tenant_role / can_manage_platform_role
--          helpers and refactor assign_tenant_role to use them (remove inline
--          hierarchy checks).
--
-- Context (G1 remediation): assign_tenant_role previously inlined hierarchy
--   logic (get_user_tenant_role + get_role_priority + special-case IFs).
--   This duplicated the authorization rule and made it impossible for other
--   callers (RPCs, RLS, frontend guards) to reuse the same gate. The two new
--   helpers encode the rule once, fail-closed, and are reusable.
--
-- Hierarchy rule (canonically encoded):
--   - service_role bypasses.
--   - Assignor must hold an active tenant membership on p_tenant_id.
--   - Assignor can grant roles with STRICTLY LOWER authority (higher priority
--     number) than their own: get_role_priority(target) > get_role_priority(assignor).
--   - Only institute_owner can grant tenant_admin or institute_owner.
--   - Unknown roles (NULL priority, e.g. legacy 'super_admin') -> denied (fail-closed).
--
-- Platform rule:
--   - service_role bypasses.
--   - platform_owner can manage any platform role.
--   - platform_admin can manage roles with priority > 20 (e.g. implementation_officer).
--
-- Rollback: DROP the two helpers; restore assign_tenant_role from git/forge_schema.sql.

-- 1. can_assign_tenant_role(p_tenant_id, p_target_role) ---------------------
CREATE OR REPLACE FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT
    CASE
      WHEN is_service_role() THEN true
      ELSE EXISTS (
        SELECT 1
        FROM tenant_memberships tm
        WHERE tm.tenant_id = p_tenant_id
          AND tm.user_id = auth.uid()
          AND tm.is_active = true
          AND get_role_priority(p_target_role) IS NOT NULL
          AND get_role_priority(p_target_role) > get_role_priority(tm.tenant_role::text)
          AND (p_target_role <> 'tenant_admin'    OR tm.tenant_role = 'institute_owner')
          AND (p_target_role <> 'institute_owner' OR tm.tenant_role = 'institute_owner')
      )
    END
$function$;

-- 2. can_manage_platform_role(p_target_role) --------------------------------
CREATE OR REPLACE FUNCTION public.can_manage_platform_role(p_target_role text)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
  SELECT
    CASE
      WHEN is_service_role() THEN true
      ELSE EXISTS (
        SELECT 1
        FROM platform_memberships pm
        WHERE pm.user_id = auth.uid()
          AND pm.is_active = true
          AND get_role_priority(p_target_role) IS NOT NULL
          AND (
            pm.platform_role = 'platform_owner'
            OR (pm.platform_role = 'platform_admin'
                AND get_role_priority(p_target_role) > get_role_priority('platform_admin'))
          )
      )
    END
$function$;

-- 3. Refactor assign_tenant_role to delegate to can_assign_tenant_role -------
CREATE OR REPLACE FUNCTION public.assign_tenant_role(p_tenant_id uuid, p_target_user_id uuid, p_new_role tenant_role_enum, p_reason text DEFAULT NULL::text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role tenant_role_enum;
BEGIN
  -- Canonical hierarchy gate (replaces inline priority + special-case checks).
  IF NOT is_service_role() AND NOT can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  -- Get previous role for audit
  SELECT tenant_role INTO v_previous_role
  FROM tenant_memberships
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
  LIMIT 1;

  -- Upsert the membership
  INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role, granted_by, granted_at)
  VALUES (p_tenant_id, p_target_user_id, p_new_role, v_assignor_id, now())
  ON CONFLICT (tenant_id, user_id) WHERE is_active = true
  DO UPDATE SET
    tenant_role = EXCLUDED.tenant_role,
    granted_by = EXCLUDED.granted_by,
    granted_at = EXCLUDED.granted_at,
    updated_at = now();

  -- Log the assignment
  INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)
  VALUES (p_tenant_id, p_target_user_id, p_new_role::text, v_previous_role::text, v_assignor_id, 'grant', p_reason);
END;
$function$;

-- Grants: authenticated + service_role can call the helpers and the refactored RPC.
GRANT EXECUTE ON FUNCTION public.can_assign_tenant_role(uuid, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.can_manage_platform_role(text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.assign_tenant_role(uuid, uuid, tenant_role_enum, text) TO authenticated, service_role;
