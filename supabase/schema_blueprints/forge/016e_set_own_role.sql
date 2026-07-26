-- 016e_set_own_role.sql
-- Self-service role selection during onboarding.
-- Replaces public.set_own_role by updating canonical tenant_memberships.tenant_role
-- instead of the legacy profiles.role column.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.set_own_role(p_new_role text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid;
  v_default_tenant_id uuid;
  v_onboarding_completed timestamptz;
  v_existing_role text;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  -- Only allow role changes during onboarding (before completion)
  SELECT default_tenant_id, onboarding_completed_at
  INTO v_default_tenant_id, v_onboarding_completed
  FROM forge.profiles
  WHERE id = v_user_id;

  IF v_onboarding_completed IS NOT NULL THEN
    RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.';
  END IF;

  -- Validate role is one of the self-service selectable roles
  IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN
    RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.';
  END IF;

  -- If the user has no default tenant, we cannot assign a tenant role.
  IF v_default_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No default tenant found. Complete tenant onboarding first.';
  END IF;

  -- Upsert the canonical tenant membership with the new tenant_role.
  SELECT tenant_role INTO v_existing_role
  FROM forge.tenant_memberships
  WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;

  IF FOUND THEN
    UPDATE forge.tenant_memberships
    SET tenant_role = p_new_role::forge.tenant_role_enum,
        updated_at = now()
    WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;
  ELSE
    INSERT INTO forge.tenant_memberships (user_id, tenant_id, tenant_role, is_active, is_default)
    VALUES (v_user_id, v_default_tenant_id, p_new_role::forge.tenant_role_enum, true, true);
  END IF;
END;
$$;

REVOKE ALL ON FUNCTION forge.set_own_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.set_own_role(text) TO authenticated, service_role;
