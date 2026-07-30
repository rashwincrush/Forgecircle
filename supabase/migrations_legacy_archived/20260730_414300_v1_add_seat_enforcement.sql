-- P0-1: Add seat capacity enforcement to add_tenant_member
-- P0-2: Rate limiting already added in 414000 (create_institution)
-- Applied via MCP apply_migration on 2026-07-30
-- Verification: PASS (check_tenant_seat_available_exists=1, add_tenant_member_has_seat_check=1)

-- Step 1: Create helper function to check seat availability
CREATE OR REPLACE FUNCTION public.check_tenant_seat_available(p_tenant_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT COALESCE(
    (SELECT seats_used < seats_limit FROM public.tenant_seat_pools
     WHERE tenant_id = p_tenant_id AND status = 'active'
     ORDER BY updated_at DESC LIMIT 1),
    true
  );
$$;

-- Step 2: Update add_tenant_member with seat enforcement
-- Only billable roles (alumni, student) are subject to seat limits
CREATE OR REPLACE FUNCTION public.add_tenant_member(
  p_tenant_id uuid,
  p_user_id uuid,
  p_role text DEFAULT 'member'
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_tenant_role tenant_role_enum;
  v_is_billable boolean;
  v_seats_available boolean;
BEGIN
  IF NOT (is_platform_admin() OR is_admin_like() OR authorize('tenant.members.manage', p_tenant_id)) THEN
    RAISE EXCEPTION 'Only admins can add tenant members';
  END IF;

  v_tenant_role := CASE p_role
    WHEN 'admin' THEN 'tenant_admin'::tenant_role_enum
    WHEN 'member' THEN 'alumni'::tenant_role_enum
    ELSE p_role::tenant_role_enum
  END;

  -- P0-1: Seat enforcement for billable roles (alumni, student)
  v_is_billable := v_tenant_role IN ('alumni', 'student');
  IF v_is_billable THEN
    v_seats_available := public.check_tenant_seat_available(p_tenant_id);
    IF NOT v_seats_available THEN
      RAISE EXCEPTION 'Tenant seat capacity exceeded. Upgrade package or remove inactive members.'
        USING ERRCODE = '4014935';
    END IF;
  END IF;

  INSERT INTO tenant_memberships (tenant_id, user_id, tenant_role)
  VALUES (p_tenant_id, p_user_id, v_tenant_role)
  ON CONFLICT (tenant_id, user_id) DO UPDATE
    SET tenant_role = EXCLUDED.tenant_role;

  -- Refresh seat pool after adding member
  PERFORM public.refresh_tenant_seat_pool(p_tenant_id);
END;
$$;

-- Step 3: Revoke anon access to check_tenant_seat_available (P22 pattern)
REVOKE EXECUTE ON FUNCTION public.check_tenant_seat_available(uuid) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.check_tenant_seat_available(uuid) TO authenticated, service_role;
