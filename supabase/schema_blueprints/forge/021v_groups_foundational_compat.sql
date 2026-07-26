-- 021v_groups_foundational_compat.sql
-- Foundational group compatibility helpers for the public -> forge migration.
-- These are prerequisites for the group RPC batch (021w) and mirror the legacy
-- public helper surface while operating against the canonical forge schema.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- group_audit_log — used by log_group_action and moderation UI
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.group_audit_log (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  group_id    uuid REFERENCES forge.groups(id) ON DELETE SET NULL,
  actor_id    uuid NOT NULL REFERENCES forge.profiles(id) ON DELETE SET NULL,
  action      text NOT NULL,
  details     jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at  timestamptz NOT NULL DEFAULT now(),
  tenant_id   uuid NOT NULL DEFAULT forge.current_tenant_id(),
  scope_type  text NOT NULL DEFAULT 'tenant'
);

CREATE INDEX IF NOT EXISTS idx_group_audit_log_group_id ON forge.group_audit_log(group_id);
CREATE INDEX IF NOT EXISTS idx_group_audit_log_actor_id ON forge.group_audit_log(actor_id);
CREATE INDEX IF NOT EXISTS idx_group_audit_log_tenant_id ON forge.group_audit_log(tenant_id);

-- -----------------------------------------------------------------------------
-- get_actor_role: legacy role string derived from canonical forge membership
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_actor_role(p_user_id uuid DEFAULT auth.uid())
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT forge.app_role_of(p_user_id);
$$;

REVOKE ALL ON FUNCTION forge.get_actor_role(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_actor_role(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- is_employer: legacy employer check
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.is_employer(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COALESCE(forge.app_role_of(p_user_id) = 'employer', false);
$$;

REVOKE ALL ON FUNCTION forge.is_employer(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.is_employer(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- is_super_admin: legacy super_admin check
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.is_super_admin(p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COALESCE(forge.app_role_of(p_user_id) = 'super_admin', false);
$$;

REVOKE ALL ON FUNCTION forge.is_super_admin(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.is_super_admin(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- is_group_admin: platform admin OR active group admin
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.is_group_admin(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT forge.is_platform_admin(p_user_id)
      OR EXISTS (
        SELECT 1
        FROM forge.group_members m
        WHERE m.group_id = p_group_id
          AND m.user_id  = p_user_id
          AND m.role     = 'admin'
          AND m.status   = 'active'
      );
$$;

REVOKE ALL ON FUNCTION forge.is_group_admin(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.is_group_admin(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- is_group_moderator: active group moderator
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.is_group_moderator(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1
    FROM forge.group_members m
    WHERE m.group_id = p_group_id
      AND m.user_id  = p_user_id
      AND m.role     = 'moderator'
      AND m.status   = 'active'
  );
$$;

REVOKE ALL ON FUNCTION forge.is_group_moderator(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.is_group_moderator(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- can_manage_group: platform admin, group admin, or group moderator
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.can_manage_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
RETURNS boolean
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT forge.is_platform_admin(p_user_id)
      OR forge.is_group_admin(p_group_id, p_user_id)
      OR forge.is_group_moderator(p_group_id, p_user_id);
$$;

REVOKE ALL ON FUNCTION forge.can_manage_group(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.can_manage_group(uuid, uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- create_group_notification: wrapper around forge.notify_user for legacy callers
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.create_group_notification(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_group_id uuid DEFAULT NULL::uuid,
  p_link text DEFAULT NULL::text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  PERFORM forge.require_feature_flag('groups_enabled');

  RETURN forge.notify_user(
    p_recipient_id,
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    p_metadata || jsonb_build_object('group_id', p_group_id::text)
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.create_group_notification(uuid, text, text, text, uuid, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.create_group_notification(uuid, text, text, text, uuid, text, jsonb) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- create_group_notification_once: dedup-aware wrapper around notify_user
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.create_group_notification_once(
  p_type text,
  p_target_profile_id uuid,
  p_group_id uuid,
  p_subject_user_id uuid,
  p_message text,
  p_title text,
  p_link text,
  p_dedupe_seconds integer DEFAULT NULL::integer
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_now timestamptz := now();
  v_recent_exists boolean := false;
BEGIN
  PERFORM forge.require_feature_flag('groups_enabled');

  IF p_dedupe_seconds IS NOT NULL THEN
    SELECT EXISTS (
      SELECT 1
      FROM forge.notifications n
      WHERE n.user_id = p_target_profile_id
        AND n.notification_type = p_type
        AND n.payload @> jsonb_build_object('group_id', p_group_id::text, 'subject_user_id', COALESCE(p_subject_user_id::text, ''))
        AND n.created_at >= v_now - (p_dedupe_seconds || ' seconds')::interval
    )
    INTO v_recent_exists;

    IF v_recent_exists THEN
      RETURN;
    END IF;
  END IF;

  PERFORM forge.notify_user(
    p_target_profile_id,
    p_type,
    p_title,
    p_message,
    COALESCE(p_link, '/groups/' || p_group_id::text),
    jsonb_build_object('group_id', p_group_id::text, 'subject_user_id', COALESCE(p_subject_user_id::text, ''))
  );
END;
$$;

REVOKE ALL ON FUNCTION forge.create_group_notification_once(text, uuid, uuid, uuid, text, text, text, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.create_group_notification_once(text, uuid, uuid, uuid, text, text, text, integer) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- log_group_action: append-only audit log for group moderation
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.log_group_action(
  p_group_id uuid,
  p_action text,
  p_details jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  SELECT g.tenant_id INTO v_tenant_id
  FROM forge.groups g
  WHERE g.id = p_group_id;

  INSERT INTO forge.group_audit_log (group_id, actor_id, action, details, tenant_id)
  VALUES (p_group_id, auth.uid(), p_action, COALESCE(p_details, '{}'::jsonb), COALESCE(v_tenant_id, forge.current_tenant_id()));
END;
$$;

REVOKE ALL ON FUNCTION forge.log_group_action(uuid, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.log_group_action(uuid, text, jsonb) TO authenticated, service_role;
