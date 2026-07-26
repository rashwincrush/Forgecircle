-- 021i_notification_user_rpc.sql
-- Canonical notification user-facing RPCs for the forge schema.

SET search_path = forge, public;

-- -----------------------------------------------------------------------------
-- bell_notifications view: stable client-facing shape over forge.notifications
-- -----------------------------------------------------------------------------
CREATE OR REPLACE VIEW forge.bell_notifications AS
SELECT
  n.id,
  n.user_id AS recipient_id,
  n.notification_type AS type,
  n.title,
  n.body AS message,
  COALESCE(n.payload ->> 'link', NULL) AS link,
  n.payload AS metadata,
  n.is_read,
  n.read_at,
  n.created_at
FROM forge.notifications n
WHERE n.channel = 'in_app'::forge.notification_channel_enum;

-- -----------------------------------------------------------------------------
-- notify_user
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.notify_user(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_notification_id uuid;
  v_tenant_id uuid;
  v_payload jsonb;
BEGIN
  SELECT tenant_id INTO v_tenant_id
  FROM forge.profiles
  WHERE id = p_recipient_id;

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Invalid recipient_id: %', p_recipient_id;
  END IF;

  v_payload := p_metadata || jsonb_build_object('audience', 'user');
  IF p_link IS NOT NULL AND p_link <> '' THEN
    v_payload := v_payload || jsonb_build_object('link', p_link);
  END IF;

  INSERT INTO forge.notifications (
    tenant_id,
    user_id,
    channel,
    notification_type,
    title,
    body,
    payload,
    status,
    is_read,
    created_at,
    updated_at
  ) VALUES (
    v_tenant_id,
    p_recipient_id,
    'in_app'::forge.notification_channel_enum,
    p_type,
    p_title,
    p_message,
    v_payload,
    'sent'::forge.notification_status_enum,
    false,
    now(),
    now()
  ) RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.notify_user(uuid, text, text, text, text, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.notify_user(uuid, text, text, text, text, jsonb) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- get_notifications_paginated
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_notifications_paginated(
  p_limit integer DEFAULT 12,
  p_offset integer DEFAULT 0,
  p_is_read boolean DEFAULT NULL
)
RETURNS SETOF forge.bell_notifications
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT *
  FROM forge.bell_notifications
  WHERE recipient_id = auth.uid()
    AND (p_is_read IS NULL OR is_read = p_is_read)
  ORDER BY created_at DESC
  LIMIT LEAST(p_limit, 12)
  OFFSET p_offset;
$$;

REVOKE ALL ON FUNCTION forge.get_notifications_paginated(integer, integer, boolean) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_notifications_paginated(integer, integer, boolean) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- mark_notification_read
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.mark_notification_read(p_notification_id uuid)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  UPDATE forge.notifications
  SET is_read = true,
      read_at = now(),
      updated_at = now(),
      status = 'read'::forge.notification_status_enum
  WHERE id = p_notification_id
    AND user_id = auth.uid();
$$;

REVOKE ALL ON FUNCTION forge.mark_notification_read(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.mark_notification_read(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- mark_notification_unread
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.mark_notification_unread(p_notification_id uuid)
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  UPDATE forge.notifications
  SET is_read = false,
      read_at = NULL,
      updated_at = now(),
      status = 'sent'::forge.notification_status_enum
  WHERE id = p_notification_id
    AND user_id = auth.uid();
$$;

REVOKE ALL ON FUNCTION forge.mark_notification_unread(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.mark_notification_unread(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- mark_all_notifications_read
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.mark_all_notifications_read()
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  UPDATE forge.notifications
  SET is_read = true,
      read_at = now(),
      updated_at = now(),
      status = 'read'::forge.notification_status_enum
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::forge.notification_channel_enum;
$$;

REVOKE ALL ON FUNCTION forge.mark_all_notifications_read() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.mark_all_notifications_read() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- get_unread_notification_count
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_unread_notification_count()
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT COUNT(*)::bigint
  FROM forge.notifications
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::forge.notification_channel_enum;
$$;

REVOKE ALL ON FUNCTION forge.get_unread_notification_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_unread_notification_count() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- get_admin_unread_count
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_admin_unread_count()
RETURNS bigint
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  -- Count in-app notifications with admin audience in payload.
  SELECT COUNT(*)::bigint
  FROM forge.notifications
  WHERE user_id = auth.uid()
    AND is_read = false
    AND channel = 'in_app'::forge.notification_channel_enum
    AND payload ->> 'audience' = 'admin';
$$;

REVOKE ALL ON FUNCTION forge.get_admin_unread_count() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_admin_unread_count() TO authenticated, service_role;
