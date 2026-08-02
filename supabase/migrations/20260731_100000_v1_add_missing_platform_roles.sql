-- Migration: Add the 2 missing platform roles (customer_success_manager, account_manager)
-- Date: 2026-07-31
-- Verifies: db_health_check.sql, roleLabels.js, roleRouting.js, PlatformDashboard.jsx
--
-- This closes the gap in the 29 July Confirmed Structure v5 where the live DB
-- enum and UI only had 3 of the 5 approved platform roles.

BEGIN;

-- 1. Expand platform_role_enum to the 5 approved values
ALTER TYPE public.platform_role_enum ADD VALUE IF NOT EXISTS 'customer_success_manager';
ALTER TYPE public.platform_role_enum ADD VALUE IF NOT EXISTS 'account_manager';

-- 2. Add canonical role catalog rows for the 2 new platform roles
--    Priorities are ordered: owner > admin > csm > account_manager > implementation
INSERT INTO public.role_catalog (
  name,
  display_name,
  description,
  layer,
  is_platform_role,
  is_tenant_role,
  is_persona,
  priority
)
VALUES
  (
    'customer_success_manager',
    'Customer Success Manager',
    'Proactive tenant health, renewal management, engagement analysis, at-risk intervention, QBRs.',
    'platform',
    true,
    false,
    false,
    85
  ),
  (
    'account_manager',
    'Account Manager',
    'Commercial relationships — renewals, expansion, upsell, contracting, pricing negotiation.',
    'platform',
    true,
    false,
    false,
    84
  )
ON CONFLICT (name) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  layer = EXCLUDED.layer,
  is_platform_role = true,
  is_tenant_role = false,
  is_persona = false,
  priority = EXCLUDED.priority,
  updated_at = now();

-- 3. Map permissions to the 2 new roles
--    customer_success_manager: tenant health + support + communication
INSERT INTO public.role_permissions (role_id, permission_id, tenant_id)
SELECT rc.id, pc.id, '00000000-0000-0000-0000-000000000001'::uuid
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name = 'customer_success_manager'
  AND pc.name IN (
    'platform.tenants.manage',
    'platform.support.access',
    'platform.email.send',
    'platform.email.send_templated'
  )
ON CONFLICT (role_id, permission_id) DO NOTHING;

--    account_manager: commercial + entitlements + packages + communication
INSERT INTO public.role_permissions (role_id, permission_id, tenant_id)
SELECT rc.id, pc.id, '00000000-0000-0000-0000-000000000001'::uuid
FROM public.role_catalog rc
CROSS JOIN public.permission_catalog pc
WHERE rc.name = 'account_manager'
  AND pc.name IN (
    'platform.tenants.manage',
    'platform.entitlements.manage',
    'platform.packages.manage',
    'platform.email.send',
    'platform.email.send_templated'
  )
ON CONFLICT (role_id, permission_id) DO NOTHING;

-- 4. Fix can_manage_platform_role so a senior platform role can assign more junior roles
--    (platform_owner can assign any, platform_admin can assign csm/am/implementation,
--     but not owner or other admins with higher/equal priority).
CREATE OR REPLACE FUNCTION public.can_manage_platform_role(p_target_role text)
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT
    CASE
      WHEN public.is_service_role() THEN true
      ELSE EXISTS (
        SELECT 1
        FROM public.platform_memberships pm
        WHERE pm.user_id = auth.uid()
          AND pm.is_active = true
          AND public.get_role_priority(p_target_role) IS NOT NULL
          AND (
            pm.platform_role = 'platform_owner'
            OR (
              pm.platform_role = 'platform_admin'
              AND public.get_role_priority(p_target_role) < public.get_role_priority('platform_admin')
            )
          )
      )
    END
$$;

-- 5. Update assign_platform_role to use canonical priority for previous-role selection
--    (was hard-coded to only owner/admin, which made csm/am/implementation all tie at ELSE 3).
CREATE OR REPLACE FUNCTION public.assign_platform_role(
  p_target_user_id uuid,
  p_new_role public.platform_role_enum,
  p_assigned_tenant_id uuid DEFAULT NULL,
  p_reason text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_previous_role public.platform_role_enum;
BEGIN
  IF NOT public.is_service_role() AND NOT public.can_manage_platform_role(p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign platform role % — insufficient authority', p_new_role
      USING ERRCODE = '42501';
  END IF;

  -- Get previous role for audit (highest-priority active platform role)
  SELECT platform_role INTO v_previous_role
  FROM public.platform_memberships
  WHERE user_id = p_target_user_id
    AND is_active = true
  ORDER BY public.get_role_priority(platform_role::text) DESC
  LIMIT 1;

  -- Deactivate all existing active platform memberships for this user
  UPDATE public.platform_memberships
  SET is_active = false, revoked_at = now(), updated_at = now()
  WHERE user_id = p_target_user_id
    AND is_active = true;

  -- Insert the new membership
  INSERT INTO public.platform_memberships (
    user_id, platform_role, assigned_tenant_id, granted_by, granted_at
  ) VALUES (
    p_target_user_id, p_new_role, p_assigned_tenant_id, v_assignor_id, now()
  );

  -- Log the assignment (tenant_id = NULL for platform-level)
  INSERT INTO public.role_assignment_log (
    tenant_id, target_user_id, assigned_role, previous_role, assigned_by,
    assignment_type, reason
  ) VALUES (
    NULL, p_target_user_id, p_new_role::text, v_previous_role::text,
    v_assignor_id, 'platform_grant', p_reason
  );
END;
$$;

-- 6. Lock down from anon/public
REVOKE EXECUTE ON FUNCTION public.assign_platform_role FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.can_manage_platform_role FROM anon, PUBLIC;

COMMIT;
