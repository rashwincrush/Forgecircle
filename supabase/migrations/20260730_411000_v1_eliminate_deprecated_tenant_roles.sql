-- Migration: 20260730_411000_v1_eliminate_deprecated_tenant_roles
-- Purpose: FOR-004 — Eliminate the 6 legacy tenant roles (moderator, staff,
--          faculty, recruiter, mentor, viewer) and harden the 7 canonical
--          tenant-role surface.
--   - Delete deprecated rows from role_catalog and role_permissions.
--   - Change tenant_role defaults away from 'viewer'.
--   - Add CHECK constraints to every column that can carry a tenant role so
--     only the 7 canonical values can be stored, even if the local Postgres
--     build does not support ALTER TYPE ... DROP VALUE.
--   - Fix add_tenant_member and remove_tenant_member to use canonical
--     tenant_role, tenant permissions (not legacy profiles.role), and
--     correct column names.
--   - Fix set_own_role to use granted_at, fall back through
--     default_tenant_id -> tenant_id -> platform default tenant, and keep
--     profiles.role / default_tenant_id in sync for transitional UI.
--   - Fix create_tenant_invitation and assign_tenant_role to validate
--     canonical roles and use the correct tenant_memberships schema.

BEGIN;

-- Helper array of the 7 canonical tenant roles.
-- Used for validation in functions and CHECK constraints below.
-- Note: this is intentionally not a separate table; it is a migration-local
-- constant to avoid adding a throwaway object.

-- 1. Harden add_tenant_member: correct param/column, validate canonical role.
DROP FUNCTION IF EXISTS public.add_tenant_member(uuid, uuid, text);

CREATE OR REPLACE FUNCTION public.add_tenant_member(
  p_tenant_id uuid,
  p_user_id uuid,
  p_tenant_role text DEFAULT 'alumni'::text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_can_manage boolean;
  v_allowed_roles text[] := ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer'];
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.is_super_admin()
                  OR public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
                  OR public.has_tenant_permission(p_tenant_id, 'tenant.members.manage');

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform or tenant admins can add members' USING ERRCODE = '42501';
  END IF;

  IF NOT (p_tenant_role = ANY(v_allowed_roles)) THEN
    RAISE EXCEPTION 'Invalid tenant role: %', p_tenant_role;
  END IF;

  -- Deactivate any existing active membership in this tenant for this user.
  UPDATE public.tenant_memberships
  SET is_active = false
  WHERE tenant_id = p_tenant_id
    AND user_id = p_user_id
    AND is_active = true;

  -- Upsert the new role. A user may only hold one active tenant role per tenant.
  INSERT INTO public.tenant_memberships (
    tenant_id, user_id, tenant_role, is_active, is_default, granted_at
  ) VALUES (
    p_tenant_id, p_user_id, p_tenant_role::public.tenant_role_enum, true, false, now()
  )
  ON CONFLICT (tenant_id, user_id, tenant_role)
  DO UPDATE SET
    is_active = true,
    granted_at = now();
END;
$$;

-- 2. Harden remove_tenant_member: use permissions, not legacy profiles.role.
CREATE OR REPLACE FUNCTION public.remove_tenant_member(
  p_tenant_id uuid,
  p_user_id uuid
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_can_manage boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_can_manage := public.is_super_admin()
                  OR public.has_platform_permission_for_user(auth.uid(), 'platform.tenants.manage')
                  OR public.has_tenant_permission(p_tenant_id, 'tenant.members.manage');

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only platform or tenant admins can remove members' USING ERRCODE = '42501';
  END IF;

  DELETE FROM public.tenant_memberships
  WHERE tenant_id = p_tenant_id AND user_id = p_user_id;
END;
$$;

-- 3. Canonical set_own_role: fallback tenant resolution and profile sync.
CREATE OR REPLACE FUNCTION public.set_own_role(p_new_role text)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_default_tenant_id uuid;
  v_fallback_tenant_id uuid;
  v_onboarding_completed timestamptz;
  v_existing_role text;
  v_platform_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required';
  END IF;

  SELECT default_tenant_id, tenant_id, onboarding_completed_at
  INTO v_default_tenant_id, v_fallback_tenant_id, v_onboarding_completed
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_onboarding_completed IS NOT NULL THEN
    RAISE EXCEPTION 'Role can only be changed during onboarding. Please contact an admin.';
  END IF;

  IF p_new_role NOT IN ('alumni', 'student', 'employer') THEN
    RAISE EXCEPTION 'Invalid role. Self-service role selection only allows alumni, student, or employer.';
  END IF;

  -- Fallback chain: default_tenant_id -> tenant_id -> platform default tenant.
  IF v_default_tenant_id IS NULL THEN
    v_default_tenant_id := COALESCE(v_fallback_tenant_id, v_platform_default_tenant);
  END IF;

  -- Make sure this tenant is recorded as the user's default.
  UPDATE public.profiles
  SET default_tenant_id = v_default_tenant_id,
      tenant_id = v_default_tenant_id,
      role = p_new_role,
      updated_at = now()
  WHERE id = v_user_id;

  SELECT tenant_role INTO v_existing_role
  FROM public.tenant_memberships
  WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;

  IF FOUND THEN
    UPDATE public.tenant_memberships
    SET tenant_role = p_new_role::public.tenant_role_enum,
        is_active = true,
        granted_at = now()
    WHERE user_id = v_user_id AND tenant_id = v_default_tenant_id;
  ELSE
    -- Any other active default membership must be unset before we insert a new default.
    UPDATE public.tenant_memberships
    SET is_default = false
    WHERE user_id = v_user_id AND is_default = true AND is_active = true;

    INSERT INTO public.tenant_memberships (
      user_id, tenant_id, tenant_role, is_active, is_default, granted_at
    ) VALUES (
      v_user_id, v_default_tenant_id, p_new_role::public.tenant_role_enum, true, true, now()
    );
  END IF;
END;
$$;

-- 4. Validate create_tenant_invitation role before insert.
CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'student'::text
) RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
  v_allowed_roles text[] := ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer'];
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
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501';
  END IF;

  IF NOT (p_role = ANY(v_allowed_roles)) THEN
    RAISE EXCEPTION 'Invalid invitation role: %', p_role;
  END IF;

  INSERT INTO public.tenant_invitations (
    tenant_id, email, role, status, token, invited_by
  ) VALUES (
    p_tenant_id,
    lower(trim(p_email)),
    p_role,
    'pending',
    encode(gen_random_bytes(32), 'hex'),
    v_user_id
  )
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;

-- 5. Fix assign_tenant_role to use the correct unique index and validate canonical roles.
CREATE OR REPLACE FUNCTION public.assign_tenant_role(
  p_tenant_id uuid,
  p_target_user_id uuid,
  p_new_role public.tenant_role_enum,
  p_reason text DEFAULT NULL::text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_assignor_id uuid := auth.uid();
  v_allowed_roles text[] := ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer'];
BEGIN
  IF v_assignor_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF NOT (p_new_role::text = ANY(v_allowed_roles)) THEN
    RAISE EXCEPTION 'Invalid tenant role: %', p_new_role;
  END IF;

  -- Canonical hierarchy gate.
  IF NOT public.is_service_role() AND NOT public.can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  -- Deactivate any other active role in this tenant for this user.
  UPDATE public.tenant_memberships
  SET is_active = false
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
    AND tenant_role <> p_new_role;

  -- Upsert the membership with the new tenant_role.
  INSERT INTO public.tenant_memberships (
    tenant_id, user_id, tenant_role, is_active, is_default, granted_by, granted_at
  ) VALUES (
    p_tenant_id, p_target_user_id, p_new_role, true, false, v_assignor_id, now()
  )
  ON CONFLICT (tenant_id, user_id, tenant_role)
  DO UPDATE SET
    is_active = true,
    granted_by = EXCLUDED.granted_by,
    granted_at = EXCLUDED.granted_at;
END;
$$;

-- 5b. Fix can_assign_tenant_role hierarchy: assignor must be admin or above,
--      target must be strictly lower, and deprecated roles are no longer valid.
CREATE OR REPLACE FUNCTION public.can_assign_tenant_role(p_tenant_id uuid, p_target_role text)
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
        FROM public.tenant_memberships tm
        WHERE tm.tenant_id = p_tenant_id
          AND tm.user_id = auth.uid()
          AND tm.is_active = true
          AND tm.tenant_role IN ('admin', 'tenant_admin', 'institute_owner')
          AND public.get_role_priority(p_target_role) IS NOT NULL
          AND public.get_role_priority(p_target_role) < public.get_role_priority(tm.tenant_role::text)
          AND (p_target_role <> 'tenant_admin'    OR tm.tenant_role = 'institute_owner')
          AND (p_target_role <> 'institute_owner' OR tm.tenant_role = 'institute_owner')
      )
    END
$$;

REVOKE ALL ON FUNCTION public.can_assign_tenant_role(uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.can_assign_tenant_role(uuid, text) TO authenticated, service_role;

-- 6. Remove deprecated rows from role_catalog and their permissions.
DELETE FROM public.role_permissions
WHERE role_id IN (
  SELECT id FROM public.role_catalog WHERE name IN ('moderator','staff','faculty','recruiter','mentor','viewer')
);

DELETE FROM public.role_catalog
WHERE name IN ('moderator','staff','faculty','recruiter','mentor','viewer');

-- 7. Change defaults on tenant_role enum columns away from 'viewer'.
ALTER TABLE public.tenant_memberships
  ALTER COLUMN tenant_role SET DEFAULT 'alumni'::public.tenant_role_enum;

ALTER TABLE public.invitations
  ALTER COLUMN tenant_role SET DEFAULT 'alumni'::public.tenant_role_enum;

-- 8. Enforce canonical tenant roles on every column/text field that carries them.
--    The Postgres build in this environment does not implement ALTER TYPE ... DROP VALUE,
--    so we hard-sunset the deprecated values at the data layer instead.

DO $$
BEGIN
  -- tenant_memberships
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'tenant_memberships_tenant_role_canonical'
  ) THEN
    ALTER TABLE public.tenant_memberships
      ADD CONSTRAINT tenant_memberships_tenant_role_canonical
        CHECK (tenant_role::text = ANY(ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer']));
  END IF;

  -- invitations
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'invitations_tenant_role_canonical'
  ) THEN
    ALTER TABLE public.invitations
      ADD CONSTRAINT invitations_tenant_role_canonical
        CHECK (tenant_role::text = ANY(ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer']));
  END IF;

  -- user_invitations
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'user_invitations_role_canonical'
  ) THEN
    ALTER TABLE public.user_invitations
      ADD CONSTRAINT user_invitations_role_canonical
        CHECK (role::text = ANY(ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer']));
  END IF;

  -- audit_events
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'audit_events_actor_tenant_role_canonical'
  ) THEN
    ALTER TABLE public.audit_events
      ADD CONSTRAINT audit_events_actor_tenant_role_canonical
        CHECK (actor_tenant_role IS NULL OR actor_tenant_role::text = ANY(ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer']));
  END IF;

  -- tenant_invitations (text column)
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint WHERE conname = 'tenant_invitations_role_canonical'
  ) THEN
    ALTER TABLE public.tenant_invitations
      ADD CONSTRAINT tenant_invitations_role_canonical
        CHECK (role IS NULL OR role = ANY(ARRAY['institute_owner','tenant_admin','admin','placement_officer','student','alumni','employer']));
  END IF;
END;
$$;

-- 9. Lock down function grants.
REVOKE ALL ON FUNCTION public.set_own_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_own_role(text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.add_tenant_member(uuid, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.add_tenant_member(uuid, uuid, text) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.remove_tenant_member(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.remove_tenant_member(uuid, uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text) TO authenticated, service_role;

COMMIT;
