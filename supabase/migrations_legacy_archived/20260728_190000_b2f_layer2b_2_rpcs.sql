-- ============================================================================
-- B2F Fix Mode — Layer 2b (part 2)
-- 2026-07-28
--
-- Implements the 2 remaining dead RPCs:
--   - admin_hard_delete_user
--   - approve_super_admin_change (+ super_admin_role_changes table + request_super_admin_change)
--
-- Note: approve_super_admin_change is a two-person approval workflow for
-- platform role promotion/demotion. It needs both request and approve RPCs
-- plus a request table, even though B2F only lists the approve endpoint.
--
-- Reversibility:
--   DROP TABLE IF EXISTS public.super_admin_role_changes CASCADE;
--   DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);
--   DROP FUNCTION IF EXISTS public.approve_super_admin_change(uuid, text);
--   DROP FUNCTION IF EXISTS public.request_super_admin_change(uuid, text, text);
-- ============================================================================

BEGIN;

-- ─────────────────────────────────────────────────────────────────────────────
-- admin_hard_delete_user
-- ─────────────────────────────────────────────────────────────────────────────
--
-- Safely removes a user account. Because public tables do not FK to auth.users,
-- the delete is staged:
--   1. Mark the profile as deleted and anonymize PII.
--   2. Deactivate all tenant/platform memberships.
--   3. Remove the auth.users row (which cascades to auth child tables).
--
-- Returns { success: true, deleted_user_id: <uuid> } on success.
-- ─────────────────────────────────────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.admin_hard_delete_user(uuid);

CREATE OR REPLACE FUNCTION public.admin_hard_delete_user(p_target uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_profile_exists boolean;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target IS NULL THEN
    RAISE EXCEPTION 'Target user is required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target = v_actor THEN
    RAISE EXCEPTION 'Admins cannot hard-delete their own account'
      USING ERRCODE = '42501';
  END IF;

  -- Confirm the auth user exists.
  IF NOT EXISTS (SELECT 1 FROM auth.users WHERE id = p_target) THEN
    RAISE EXCEPTION 'User not found'
      USING ERRCODE = 'P0002';
  END IF;

  -- Mark the profile as deleted and anonymize it.
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target) INTO v_profile_exists;

  IF v_profile_exists THEN
    UPDATE public.profiles
    SET
      is_deleted        = true,
      lifecycle_status  = 'deleted',
      email             = 'deleted-' || p_target::text || '@deleted.local',
      full_name         = 'Deleted User',
      first_name        = 'Deleted',
      last_name         = 'User',
      phone             = NULL,
      phone_number      = NULL,
      avatar_url        = NULL,
      searchable_in_directory = false,
      show_in_directory = false,
      updated_at        = now()
    WHERE id = p_target;

    -- Deactivate memberships instead of deleting, to avoid FK issues with
    -- tables like company_team_members.
    UPDATE public.tenant_memberships
    SET is_active = false, is_default = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;

    UPDATE public.platform_memberships
    SET is_active = false, revoked_at = now(), revoked_by = v_actor
    WHERE user_id = p_target;
  END IF;

  -- Remove the auth user. Child rows in auth.* with CASCADE FKs are removed.
  DELETE FROM auth.users WHERE id = p_target;

  v_result := jsonb_build_object(
    'success', true,
    'deleted_user_id', p_target,
    'profile_deleted', v_profile_exists
  );

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.admin_hard_delete_user(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.admin_hard_delete_user(uuid) TO "authenticated";


-- ─────────────────────────────────────────────────────────────────────────────
-- super_admin_role_changes table + request/approve RPCs
-- ─────────────────────────────────────────────────────────────────────────────

DROP TABLE IF EXISTS public.super_admin_role_changes CASCADE;

CREATE TABLE public.super_admin_role_changes (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  target_user_id  uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  requested_by    uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  old_role        text NOT NULL,
  new_role        text NOT NULL CHECK (new_role IN ('admin', 'super_admin')),
  status          text NOT NULL DEFAULT 'pending'
                  CHECK (status IN ('pending', 'approved', 'rejected', 'expired')),
  reason          text,
  created_at      timestamptz NOT NULL DEFAULT now(),
  updated_at      timestamptz NOT NULL DEFAULT now(),
  expires_at      timestamptz NOT NULL DEFAULT (now() + interval '1 day')
);

CREATE INDEX idx_super_admin_role_changes_target_user_id ON public.super_admin_role_changes(target_user_id);
CREATE INDEX idx_super_admin_role_changes_requested_by   ON public.super_admin_role_changes(requested_by);
CREATE INDEX idx_super_admin_role_changes_status         ON public.super_admin_role_changes(status);

ALTER TABLE public.super_admin_role_changes ENABLE ROW LEVEL SECURITY;

CREATE POLICY super_admin_role_changes_select
  ON public.super_admin_role_changes
  FOR SELECT
  TO authenticated
  USING (
    target_user_id = auth.uid()
    OR requested_by = auth.uid()
    OR public.is_admin_like(auth.uid())
  );

CREATE POLICY super_admin_role_changes_insert
  ON public.super_admin_role_changes
  FOR INSERT
  TO authenticated
  WITH CHECK (
    requested_by = auth.uid()
    AND public.is_admin_like(auth.uid())
  );

CREATE POLICY super_admin_role_changes_update
  ON public.super_admin_role_changes
  FOR UPDATE
  TO authenticated
  USING (public.is_admin_like(auth.uid()))
  WITH CHECK (public.is_admin_like(auth.uid()));


-- ─── request_super_admin_change ──────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.request_super_admin_change(uuid, text, text);

CREATE OR REPLACE FUNCTION public.request_super_admin_change(
  p_target_user_id uuid,
  p_old_role text,
  p_new_role text
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_target_user_id IS NULL OR p_old_role IS NULL OR p_new_role IS NULL THEN
    RAISE EXCEPTION 'target_user_id, old_role and new_role are required'
      USING ERRCODE = '23502';
  END IF;

  IF p_target_user_id = v_actor THEN
    RAISE EXCEPTION 'Cannot request a role change for yourself'
      USING ERRCODE = '42501';
  END IF;

  IF p_new_role NOT IN ('admin', 'super_admin') THEN
    RAISE EXCEPTION 'Invalid new_role. Must be admin or super_admin'
      USING ERRCODE = '22023';
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.profiles WHERE id = p_target_user_id) THEN
    RAISE EXCEPTION 'Target user not found'
      USING ERRCODE = 'P0002';
  END IF;

  INSERT INTO public.super_admin_role_changes (
    target_user_id,
    requested_by,
    old_role,
    new_role
  )
  VALUES (
    p_target_user_id,
    v_actor,
    p_old_role,
    p_new_role
  )
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_request;

  RETURN v_request;
END;
$$;

ALTER FUNCTION public.request_super_admin_change(uuid, text, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.request_super_admin_change(uuid, text, text) TO "authenticated";


-- ─── approve_super_admin_change ──────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.approve_super_admin_change(uuid, text);

CREATE OR REPLACE FUNCTION public.approve_super_admin_change(
  p_request_id uuid,
  p_rejection_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_actor uuid := auth.uid();
  v_request public.super_admin_role_changes%ROWTYPE;
  v_default_tenant_id uuid;
  v_result jsonb;
BEGIN
  IF v_actor IS NULL THEN
    RAISE EXCEPTION 'Authentication required'
      USING ERRCODE = '42501';
  END IF;

  IF NOT public.is_admin_like(v_actor) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_request_id IS NULL THEN
    RAISE EXCEPTION 'request_id is required'
      USING ERRCODE = '23502';
  END IF;

  SELECT * INTO v_request
  FROM public.super_admin_role_changes
  WHERE id = p_request_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Request not found'
      USING ERRCODE = 'P0002';
  END IF;

  IF v_request.status != 'pending' THEN
    RAISE EXCEPTION 'Request is not pending'
      USING ERRCODE = '23503';
  END IF;

  IF v_request.requested_by = v_actor THEN
    RAISE EXCEPTION 'Cannot approve your own request'
      USING ERRCODE = '42501';
  END IF;

  IF v_request.expires_at < now() THEN
    RAISE EXCEPTION 'Request has expired'
      USING ERRCODE = '23503';
  END IF;

  -- Reject path
  IF p_rejection_reason IS NOT NULL AND p_rejection_reason <> '' THEN
    UPDATE public.super_admin_role_changes
    SET
      status     = 'rejected',
      reason     = p_rejection_reason,
      updated_at = now()
    WHERE id = p_request_id
    RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

    RETURN v_result;
  END IF;

  -- Approve path: apply the role change.
  SELECT default_tenant_id INTO v_default_tenant_id
  FROM public.profiles
  WHERE id = v_request.target_user_id;

  IF v_request.new_role = 'super_admin' THEN
    -- Promote to platform owner.
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    INSERT INTO public.platform_memberships (
      user_id,
      platform_role,
      is_active,
      granted_by
    )
    VALUES (
      v_request.target_user_id,
      'platform_owner',
      true,
      v_actor
    )
    ON CONFLICT (user_id, platform_role) DO UPDATE
    SET is_active = true,
        granted_by = v_actor;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;

  ELSIF v_request.new_role = 'admin' THEN
    -- Demote from platform admin to tenant admin.
    UPDATE public.platform_memberships
    SET is_active = false
    WHERE user_id = v_request.target_user_id;

    IF v_default_tenant_id IS NOT NULL THEN
      UPDATE public.tenant_memberships
      SET tenant_role = 'tenant_admin',
          is_active   = true
      WHERE user_id = v_request.target_user_id
        AND tenant_id = v_default_tenant_id;
    END IF;
  END IF;

  UPDATE public.super_admin_role_changes
  SET
    status     = 'approved',
    updated_at = now()
  WHERE id = p_request_id
  RETURNING to_jsonb(public.super_admin_role_changes.*) INTO v_result;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.approve_super_admin_change(uuid, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.approve_super_admin_change(uuid, text) TO "authenticated";


COMMIT;
