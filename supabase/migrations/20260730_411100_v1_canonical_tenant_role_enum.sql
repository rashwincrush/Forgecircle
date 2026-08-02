-- Migration: 20260730_411100_v1_canonical_tenant_role_enum
-- Purpose: FOR-004 continuation — replace the 13-value tenant_role_enum with
--          a canonical 7-value enum. The local Supabase/Postgres build does not
--          implement ALTER TYPE ... DROP VALUE, so the only safe path is to
--          create a new enum, migrate columns, drop the old one, and recreate
--          functions that reference the type.

BEGIN;

-- 1. Create the canonical 7-value enum.
CREATE TYPE public.tenant_role_enum_canonical AS ENUM (
  'institute_owner', 'tenant_admin', 'admin', 'placement_officer',
  'student', 'alumni', 'employer'
);

-- 2. Drop all functions that explicitly reference the old tenant_role_enum.
--    They will be recreated against the renamed canonical type at the end.
DROP FUNCTION IF EXISTS public.add_tenant_member(uuid, uuid, text);
DROP FUNCTION IF EXISTS public.set_own_role(text);
DROP FUNCTION IF EXISTS public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text);
DROP FUNCTION IF EXISTS public.create_group_and_add_admin(text, text, boolean, text[]);

-- 3. Remove defaults from columns using the old enum so the type can be changed.
ALTER TABLE public.tenant_memberships
  ALTER COLUMN tenant_role DROP DEFAULT;

ALTER TABLE public.invitations
  ALTER COLUMN tenant_role DROP DEFAULT;

ALTER TABLE public.user_invitations
  ALTER COLUMN role DROP DEFAULT;

-- 4. Switch every tenant_role column to the canonical enum.
--    The legacy_support_ticket_status_history view reads audit_events.actor_tenant_role,
--    so it must be dropped and recreated after the column type is changed.
DROP VIEW IF EXISTS public.legacy_support_ticket_status_history;

ALTER TABLE public.tenant_memberships
  ALTER COLUMN tenant_role TYPE public.tenant_role_enum_canonical
    USING tenant_role::text::public.tenant_role_enum_canonical;

ALTER TABLE public.invitations
  ALTER COLUMN tenant_role TYPE public.tenant_role_enum_canonical
    USING tenant_role::text::public.tenant_role_enum_canonical;

ALTER TABLE public.user_invitations
  ALTER COLUMN role TYPE public.tenant_role_enum_canonical
    USING role::text::public.tenant_role_enum_canonical;

ALTER TABLE public.audit_events
  ALTER COLUMN actor_tenant_role TYPE public.tenant_role_enum_canonical
    USING actor_tenant_role::text::public.tenant_role_enum_canonical;

-- 5. Drop the old bloated enum and rename the canonical one to the public name.
DROP TYPE public.tenant_role_enum;
ALTER TYPE public.tenant_role_enum_canonical RENAME TO tenant_role_enum;

-- 5a. Recreate the legacy view over the now-canonical actor_tenant_role.
CREATE OR REPLACE VIEW public.legacy_support_ticket_status_history AS
SELECT id,
       tenant_id,
       actor_id,
       actor_platform_role,
       actor_tenant_role,
       action_code,
       entity_id AS support_ticket_id,
       (before_data ->> 'status'::text) AS old_status,
       (after_data ->> 'status'::text) AS new_status,
       before_data,
       after_data,
       metadata,
       created_at
FROM public.audit_events
WHERE entity_type = 'support_ticket'::text
  AND action_code = 'status_changed'::text;

-- 6. Reset defaults to the canonical default.
ALTER TABLE public.tenant_memberships
  ALTER COLUMN tenant_role SET DEFAULT 'alumni'::public.tenant_role_enum;

ALTER TABLE public.invitations
  ALTER COLUMN tenant_role SET DEFAULT 'alumni'::public.tenant_role_enum;

ALTER TABLE public.user_invitations
  ALTER COLUMN role SET DEFAULT 'alumni'::public.tenant_role_enum;

-- 7. Recreate add_tenant_member (canonical version).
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

  UPDATE public.tenant_memberships
  SET is_active = false
  WHERE tenant_id = p_tenant_id
    AND user_id = p_user_id
    AND is_active = true;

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

REVOKE ALL ON FUNCTION public.add_tenant_member(uuid, uuid, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.add_tenant_member(uuid, uuid, text) TO authenticated, service_role;

-- 8. Recreate set_own_role.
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

  IF v_default_tenant_id IS NULL THEN
    v_default_tenant_id := COALESCE(v_fallback_tenant_id, v_platform_default_tenant);
  END IF;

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

REVOKE ALL ON FUNCTION public.set_own_role(text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_own_role(text) TO authenticated, service_role;

-- 9. Recreate assign_tenant_role.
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

  IF NOT public.is_service_role() AND NOT public.can_assign_tenant_role(p_tenant_id, p_new_role::text) THEN
    RAISE EXCEPTION 'Cannot assign role % on tenant % — insufficient authority',
      p_new_role, p_tenant_id USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenant_memberships
  SET is_active = false
  WHERE tenant_id = p_tenant_id
    AND user_id = p_target_user_id
    AND is_active = true
    AND tenant_role <> p_new_role;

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

REVOKE ALL ON FUNCTION public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.assign_tenant_role(uuid, uuid, public.tenant_role_enum, text) TO authenticated, service_role;

-- 10. Recreate create_group_and_add_admin (kept exactly as the active source,
--     with the enum type now canonical).
CREATE OR REPLACE FUNCTION public.create_group_and_add_admin(
  group_name text,
  group_description text,
  group_is_private boolean,
  group_tags text[]
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_limit    int;
  v_tenant_id uuid;
BEGIN
  PERFORM public.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := public.app_role_of(v_user_id);

  v_limit := CASE
    WHEN v_role IN ('admin', 'super_admin') THEN 50
    ELSE 5
  END;

  PERFORM public.increment_group_rate_limit('group_create', v_limit, '1 day');

  IF v_role NOT IN ('alumni', 'admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT public.fc_is_fully_approved(v_user_id) OR public.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := public.current_tenant_id();

  INSERT INTO public.groups (
    tenant_id,
    name,
    description,
    is_private,
    visibility,
    tags,
    created_by,
    is_approved,
    approval_status,
    is_rejected,
    alumni_only,
    metadata
  ) VALUES (
    v_tenant_id,
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    CASE WHEN coalesce(group_is_private, false) THEN 'private' ELSE 'tenant' END,
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending',
    false,
    false,
    '{}'::jsonb
  )
  RETURNING id INTO v_group_id;

  FOR v_admin IN
    SELECT user_id AS id
    FROM public.platform_memberships
    WHERE platform_role IN ('platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum)
      AND is_active = true
    UNION
    SELECT user_id AS id
    FROM public.tenant_memberships
    WHERE tenant_id = v_tenant_id
      AND tenant_role IN ('admin'::public.tenant_role_enum, 'tenant_admin'::public.tenant_role_enum, 'institute_owner'::public.tenant_role_enum)
      AND is_active = true
  LOOP
    PERFORM public.create_group_notification_once(
      'group',
      v_admin.id,
      v_group_id,
      v_user_id,
      'New group "' || coalesce(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at, tenant_id)
  VALUES (v_group_id, v_user_id, 'admin', 'active', now(), now(), now(), v_tenant_id)
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = EXCLUDED.status,
    joined_at = EXCLUDED.joined_at,
    updated_at = now(),
    tenant_id = EXCLUDED.tenant_id;

  RETURN v_group_id;
END;
$$;

-- create_group_and_add_admin is used by groups feature; keep same grant as active version.
REVOKE ALL ON FUNCTION public.create_group_and_add_admin(text, text, boolean, text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.create_group_and_add_admin(text, text, boolean, text[]) TO authenticated, service_role;

-- 11. The existing CHECK constraints and remaining tenant-role functions still
--     reference the type by name and will now resolve to the canonical enum.

COMMIT;
