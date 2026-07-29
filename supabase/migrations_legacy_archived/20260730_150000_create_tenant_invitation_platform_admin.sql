-- Migration: 20260730_150000_create_tenant_invitation_platform_admin
-- Date: 2026-07-30
-- Purpose: CIRCLE-1037 — allow platform admins (who are not tenant members) to
--          invite the first owner to a newly created tenant. Also accepts the
--          v5 role keys.
-- Safety: CREATE OR REPLACE FUNCTION, re-runnable.

BEGIN;

CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'student'
) RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', pg_temp
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = p_tenant_id
      AND is_active = true
      AND tenant_role IN ('institute_owner', 'tenant_admin', 'admin')
  )
  OR public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage')
  INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins or platform admins can invite members' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_invitations (tenant_id, email, role, invited_by)
  VALUES (p_tenant_id, lower(trim(p_email)), p_role, v_user_id)
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;

COMMIT;
