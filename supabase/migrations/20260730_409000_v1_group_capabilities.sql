-- Migration: 20260730_409000_v1_group_capabilities
-- Purpose: FOR-005 — Group-Level Roles & Capabilities.
--   - Expand group_memberships role vocabulary to canonical 4 roles:
--     group_owner, group_admin, group_moderator, member.
--   - Backfill group creators as group_owner and migrate legacy admin/moderator
--     roles to canonical names.
--   - Create profile_capabilities table for is_mentor, is_mentee,
--     is_event_organizer with pending -> approved -> rejected status machine.
--   - Seed existing mentor/mentee profiles as approved capabilities.

BEGIN;

-- 1. Create the profile_capabilities table for the status machine.
CREATE TABLE IF NOT EXISTS public.profile_capabilities (
  id uuid DEFAULT gen_random_uuid() NOT NULL,
  tenant_id uuid NOT NULL,
  user_id uuid NOT NULL,
  capability text NOT NULL,
  status text NOT NULL DEFAULT 'pending',
  requested_at timestamp with time zone NOT NULL DEFAULT now(),
  approved_by uuid,
  approved_at timestamp with time zone,
  rejection_reason text,
  created_at timestamp with time zone NOT NULL DEFAULT now(),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  CONSTRAINT profile_capabilities_pkey PRIMARY KEY (id),
  CONSTRAINT profile_capabilities_tenant_user_capability_key UNIQUE (tenant_id, user_id, capability),
  CONSTRAINT profile_capabilities_capability_check CHECK (capability IN ('is_mentor', 'is_mentee', 'is_event_organizer')),
  CONSTRAINT profile_capabilities_status_check CHECK (status IN ('pending', 'approved', 'rejected')),
  CONSTRAINT profile_capabilities_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES public.tenants(id) ON DELETE CASCADE,
  CONSTRAINT profile_capabilities_user_id_fkey FOREIGN KEY (user_id) REFERENCES public.profiles(id) ON DELETE CASCADE,
  CONSTRAINT profile_capabilities_approved_by_fkey FOREIGN KEY (approved_by) REFERENCES public.profiles(id) ON DELETE SET NULL
);

CREATE INDEX IF NOT EXISTS idx_profile_capabilities_tenant_id ON public.profile_capabilities(tenant_id);
CREATE INDEX IF NOT EXISTS idx_profile_capabilities_user_id ON public.profile_capabilities(user_id);
CREATE INDEX IF NOT EXISTS idx_profile_capabilities_status ON public.profile_capabilities(status);

-- 2. Add a status-machine trigger to keep updated_at current.
CREATE OR REPLACE FUNCTION public.trg_profile_capabilities_set_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_profile_capabilities_set_updated_at ON public.profile_capabilities;
CREATE TRIGGER trg_profile_capabilities_set_updated_at
  BEFORE UPDATE ON public.profile_capabilities
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_profile_capabilities_set_updated_at();

-- 3. Expand and canonicalize group_memberships roles.
-- Remove any old check constraint and add the canonical one.
ALTER TABLE public.group_memberships
  DROP CONSTRAINT IF EXISTS group_memberships_role_check;

ALTER TABLE public.group_memberships
  ADD CONSTRAINT group_memberships_role_check
    CHECK (role IN ('group_owner', 'group_admin', 'group_moderator', 'member'));

-- 4. Backfill group_memberships roles.
--   a. Group creators become group_owner if not already in the table.
--   b. Existing admin -> group_admin, moderator -> group_moderator, member -> member.
UPDATE public.group_memberships
SET role = CASE
  WHEN role = 'admin' THEN 'group_admin'
  WHEN role = 'moderator' THEN 'group_moderator'
  ELSE 'member'
END;

INSERT INTO public.group_memberships (group_id, user_id, role, status, tenant_id)
SELECT g.id, g.created_by, 'group_owner', 'approved', g.tenant_id
FROM public.groups g
WHERE g.created_by IS NOT NULL
  AND NOT EXISTS (
    SELECT 1 FROM public.group_memberships gm
    WHERE gm.group_id = g.id AND gm.user_id = g.created_by
  )
ON CONFLICT (group_id, user_id) DO NOTHING;

-- 5. Optionally expand legacy group_members table so it doesn't block the app.
ALTER TABLE public.group_members
  DROP CONSTRAINT IF EXISTS group_members_role_check;

UPDATE public.group_members
SET role = CASE
  WHEN role = 'admin' THEN 'group_admin'
  WHEN role = 'moderator' THEN 'group_moderator'
  WHEN role IS NULL OR role NOT IN ('group_owner', 'group_admin', 'group_moderator', 'member') THEN 'member'
  ELSE role
END;

ALTER TABLE public.group_members
  ADD CONSTRAINT group_members_role_check
    CHECK (role IN ('group_owner', 'group_admin', 'group_moderator', 'member'));

-- 6. Seed profile_capabilities from existing mentor/mentee profiles.
INSERT INTO public.profile_capabilities (tenant_id, user_id, capability, status, approved_at)
SELECT tenant_id, user_id, 'is_mentor', 'approved', now()
FROM public.mentor_profiles
WHERE is_active = true
ON CONFLICT (tenant_id, user_id, capability) DO NOTHING;

INSERT INTO public.profile_capabilities (tenant_id, user_id, capability, status, approved_at)
SELECT tenant_id, user_id, 'is_mentee', 'approved', now()
FROM public.mentee_profiles
WHERE is_active = true
ON CONFLICT (tenant_id, user_id, capability) DO NOTHING;

-- 7. Canonical helper: request a capability.
CREATE OR REPLACE FUNCTION public.request_profile_capability(
  p_tenant_id uuid,
  p_user_id uuid,
  p_capability text,
  p_requested_at timestamp with time zone DEFAULT now()
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_id uuid;
BEGIN
  IF p_capability NOT IN ('is_mentor', 'is_mentee', 'is_event_organizer') THEN
    RAISE EXCEPTION 'Invalid capability: %', p_capability USING ERRCODE = '23514';
  END IF;

  INSERT INTO public.profile_capabilities (tenant_id, user_id, capability, status, requested_at)
  VALUES (p_tenant_id, p_user_id, p_capability, 'pending', p_requested_at)
  ON CONFLICT (tenant_id, user_id, capability) DO UPDATE SET
    status = 'pending',
    requested_at = EXCLUDED.requested_at,
    approved_by = NULL,
    approved_at = NULL,
    rejection_reason = NULL
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

-- 8. Canonical helper: approve a capability.
CREATE OR REPLACE FUNCTION public.approve_profile_capability(
  p_capability_id uuid,
  p_reason text DEFAULT NULL
) RETURNS public.profile_capabilities
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_approver uuid := auth.uid();
  v_tenant_id uuid;
  v_can_approve boolean;
  v_row public.profile_capabilities%ROWTYPE;
BEGIN
  IF v_approver IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id FROM public.profile_capabilities WHERE id = p_capability_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Capability request not found' USING ERRCODE = '23503';
  END IF;

  v_can_approve := public.is_super_admin()
                   OR public.has_platform_permission_for_user(v_approver, 'platform.users.invite')
                   OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage');

  IF NOT v_can_approve THEN
    RAISE EXCEPTION 'Only tenant or platform admins can approve capabilities' USING ERRCODE = '42501';
  END IF;

  UPDATE public.profile_capabilities
  SET status = 'approved',
      approved_by = v_approver,
      approved_at = now(),
      rejection_reason = p_reason
  WHERE id = p_capability_id
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

-- 9. Canonical helper: reject a capability.
CREATE OR REPLACE FUNCTION public.reject_profile_capability(
  p_capability_id uuid,
  p_reason text DEFAULT NULL
) RETURNS public.profile_capabilities
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_approver uuid := auth.uid();
  v_tenant_id uuid;
  v_can_reject boolean;
  v_row public.profile_capabilities%ROWTYPE;
BEGIN
  IF v_approver IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_tenant_id FROM public.profile_capabilities WHERE id = p_capability_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Capability request not found' USING ERRCODE = '23503';
  END IF;

  v_can_reject := public.is_super_admin()
                  OR public.has_platform_permission_for_user(v_approver, 'platform.users.invite')
                  OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage');

  IF NOT v_can_reject THEN
    RAISE EXCEPTION 'Only tenant or platform admins can reject capabilities' USING ERRCODE = '42501';
  END IF;

  UPDATE public.profile_capabilities
  SET status = 'rejected',
      approved_by = NULL,
      approved_at = NULL,
      rejection_reason = p_reason
  WHERE id = p_capability_id
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

-- 10. Canonical helper: update a group membership role.
CREATE OR REPLACE FUNCTION public.update_group_membership_role(
  p_group_id uuid,
  p_user_id uuid,
  p_role text
) RETURNS public.group_memberships
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_tenant_id uuid;
  v_can_manage boolean;
  v_row public.group_memberships%ROWTYPE;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  IF p_role NOT IN ('group_owner', 'group_admin', 'group_moderator', 'member') THEN
    RAISE EXCEPTION 'Invalid group role: %', p_role USING ERRCODE = '23514';
  END IF;

  SELECT tenant_id INTO v_tenant_id FROM public.groups WHERE id = p_group_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = '23503';
  END IF;

  v_can_manage := public.is_super_admin()
                  OR public.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
                  OR EXISTS (
                    SELECT 1 FROM public.group_memberships
                    WHERE group_id = p_group_id
                      AND user_id = v_actor
                      AND role IN ('group_owner', 'group_admin')
                      AND status = 'approved'
                  );

  IF NOT v_can_manage THEN
    RAISE EXCEPTION 'Only group owners/admins or tenant admins can change group roles' USING ERRCODE = '42501';
  END IF;

  -- Prevent removing the last group_owner.
  IF p_role != 'group_owner' THEN
    IF EXISTS (
      SELECT 1 FROM public.group_memberships
      WHERE group_id = p_group_id
        AND user_id = p_user_id
        AND role = 'group_owner'
    ) AND NOT EXISTS (
      SELECT 1 FROM public.group_memberships
      WHERE group_id = p_group_id
        AND user_id <> p_user_id
        AND role = 'group_owner'
        AND status = 'approved'
    ) THEN
      RAISE EXCEPTION 'Cannot demote the only group owner' USING ERRCODE = '23514';
    END IF;
  END IF;

  UPDATE public.group_memberships
  SET role = p_role,
      status = 'approved',
      approved_by = v_actor,
      updated_at = now()
  WHERE group_id = p_group_id AND user_id = p_user_id
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

-- 11. Chapter leader mapping helper: promote a member to group_admin on a chapter group.
CREATE OR REPLACE FUNCTION public.assign_chapter_leader(
  p_group_id uuid,
  p_user_id uuid
) RETURNS public.group_memberships
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_category text;
  v_tenant_id uuid;
  v_row public.group_memberships%ROWTYPE;
BEGIN
  SELECT category, tenant_id INTO v_category, v_tenant_id
  FROM public.groups WHERE id = p_group_id;

  IF v_category IS DISTINCT FROM 'chapter' THEN
    RAISE EXCEPTION 'Group % is not a chapter group', p_group_id USING ERRCODE = '23514';
  END IF;

  INSERT INTO public.group_memberships (group_id, user_id, role, status, tenant_id)
  VALUES (p_group_id, p_user_id, 'group_admin', 'approved', v_tenant_id)
  ON CONFLICT (group_id, user_id) DO UPDATE SET
    role = 'group_admin',
    status = 'approved',
    updated_at = now()
  RETURNING * INTO v_row;

  RETURN v_row;
END;
$$;

COMMIT;
