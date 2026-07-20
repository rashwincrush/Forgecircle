-- Local compatibility patch for CIRCLE-21 Messaging
-- Aligns dm_* schema with the frontend (api/dm.js, ChatWindow.js, MessagingSystem.js)
-- and adds the connection/request flow needed for 1:1 DMs.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- ============================================================
-- 1. connections table (friend/connection graph)
-- ============================================================
CREATE TABLE IF NOT EXISTS public.connections (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id uuid,
    requester_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    recipient_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','declined','blocked')),
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (tenant_id, requester_id, recipient_id)
);

ALTER TABLE public.connections ENABLE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_connections_requester ON public.connections(requester_id);
CREATE INDEX IF NOT EXISTS idx_connections_recipient ON public.connections(recipient_id);
CREATE INDEX IF NOT EXISTS idx_connections_tenant ON public.connections(tenant_id);

DROP POLICY IF EXISTS "connections_select_own" ON public.connections;
DROP POLICY IF EXISTS "connections_insert_own" ON public.connections;
DROP POLICY IF EXISTS "connections_update_own" ON public.connections;
DROP POLICY IF EXISTS "connections_delete_own" ON public.connections;

CREATE POLICY "connections_select_own" ON public.connections FOR SELECT
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = auth.uid() OR recipient_id = auth.uid()));

CREATE POLICY "connections_insert_own" ON public.connections FOR INSERT
  WITH CHECK (tenant_id = (SELECT current_tenant_id())
              AND requester_id = auth.uid());

CREATE POLICY "connections_update_own" ON public.connections FOR UPDATE
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = auth.uid() OR recipient_id = auth.uid()))
  WITH CHECK (tenant_id = (SELECT current_tenant_id()));

CREATE POLICY "connections_delete_own" ON public.connections FOR DELETE
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = auth.uid() OR recipient_id = auth.uid()));

-- ============================================================
-- 2. directory connection state view (used by useConnections.js, DirectoryPage)
-- ============================================================
DROP VIEW IF EXISTS public.v_directory_connection_states;
CREATE VIEW public.v_directory_connection_states AS
SELECT
    CASE WHEN c.requester_id = auth.uid() THEN c.recipient_id ELSE c.requester_id END AS other_user_id,
    c.status,
    CASE WHEN c.requester_id = auth.uid() THEN 'sent' ELSE 'received' END AS pending_side,
    c.updated_at AS edge_ts
FROM public.connections c
WHERE c.tenant_id = (SELECT current_tenant_id())
  AND (c.requester_id = auth.uid() OR c.recipient_id = auth.uid());

GRANT SELECT ON public.v_directory_connection_states TO authenticated;

-- ============================================================
-- 3. dm_* tables aligned to frontend schema
-- ============================================================
DROP TABLE IF EXISTS public.dm_messages CASCADE;
DROP TABLE IF EXISTS public.dm_participants CASCADE;
DROP TABLE IF EXISTS public.dm_threads CASCADE;

CREATE TABLE public.dm_threads (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    tenant_id uuid,
    created_by uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    last_message_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE public.dm_participants (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    thread_id uuid NOT NULL REFERENCES public.dm_threads(id) ON DELETE CASCADE,
    user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    created_at timestamptz NOT NULL DEFAULT now(),
    UNIQUE (thread_id, user_id)
);

CREATE TABLE public.dm_messages (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    thread_id uuid NOT NULL REFERENCES public.dm_threads(id) ON DELETE CASCADE,
    sender_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
    body text NOT NULL DEFAULT '',
    client_id uuid,
    metadata jsonb,
    read_at timestamptz,
    deleted_at timestamptz,
    created_at timestamptz NOT NULL DEFAULT now(),
    updated_at timestamptz NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_dm_threads_tenant ON public.dm_threads(tenant_id);
CREATE INDEX IF NOT EXISTS idx_dm_threads_last_message ON public.dm_threads(last_message_at DESC NULLS LAST);
CREATE INDEX IF NOT EXISTS idx_dm_participants_thread ON public.dm_participants(thread_id);
CREATE INDEX IF NOT EXISTS idx_dm_participants_user ON public.dm_participants(user_id);
CREATE INDEX IF NOT EXISTS idx_dm_messages_thread ON public.dm_messages(thread_id);
CREATE INDEX IF NOT EXISTS idx_dm_messages_sender ON public.dm_messages(sender_id);
CREATE INDEX IF NOT EXISTS idx_dm_messages_created ON public.dm_messages(created_at DESC);

ALTER TABLE public.dm_threads ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dm_participants ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.dm_messages ENABLE ROW LEVEL SECURITY;

-- dm_threads: participants can see their threads
CREATE POLICY "dm_threads_select_participant" ON public.dm_threads FOR SELECT
  USING (tenant_id = (SELECT current_tenant_id())
         AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = id AND dp.user_id = auth.uid()));

CREATE POLICY "dm_threads_insert_auth" ON public.dm_threads FOR INSERT
  WITH CHECK (tenant_id = (SELECT current_tenant_id()) AND created_by = auth.uid());

CREATE POLICY "dm_threads_update_participant" ON public.dm_threads FOR UPDATE
  USING (tenant_id = (SELECT current_tenant_id())
         AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = id AND dp.user_id = auth.uid()));

-- dm_participants
CREATE POLICY "dm_participants_select" ON public.dm_participants FOR SELECT
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = auth.uid()));

CREATE POLICY "dm_participants_insert" ON public.dm_participants FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM public.dm_threads t WHERE t.id = thread_id AND t.created_by = auth.uid()));

CREATE POLICY "dm_participants_delete" ON public.dm_participants FOR DELETE
  USING (EXISTS (SELECT 1 FROM public.dm_threads t WHERE t.id = thread_id AND t.created_by = auth.uid()));

-- dm_messages: participants can see messages in their threads
CREATE POLICY "dm_messages_select" ON public.dm_messages FOR SELECT
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = auth.uid()));

CREATE POLICY "dm_messages_insert" ON public.dm_messages FOR INSERT
  WITH CHECK (sender_id = auth.uid()
              AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = auth.uid()));

CREATE POLICY "dm_messages_update_read" ON public.dm_messages FOR UPDATE
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = auth.uid()));

CREATE POLICY "dm_messages_delete" ON public.dm_messages FOR DELETE
  USING (sender_id = auth.uid());

-- ============================================================
-- 4. v_my_dm_threads view
-- ============================================================
DROP VIEW IF EXISTS public.v_my_dm_threads;
CREATE VIEW public.v_my_dm_threads AS
WITH me_threads AS (
    SELECT dp.thread_id
    FROM public.dm_participants dp
    WHERE dp.user_id = auth.uid()
), other_participants AS (
    SELECT dp.thread_id, dp.user_id AS other_user_id
    FROM public.dm_participants dp
    WHERE dp.user_id <> auth.uid()
      AND dp.thread_id IN (SELECT thread_id FROM me_threads)
), latest_msg AS (
    SELECT DISTINCT ON (m.thread_id)
        m.thread_id,
        m.body AS last_message_excerpt,
        m.created_at AS last_message_at
    FROM public.dm_messages m
    WHERE m.deleted_at IS NULL
      AND m.thread_id IN (SELECT thread_id FROM me_threads)
    ORDER BY m.thread_id, m.created_at DESC
), unread AS (
    SELECT m.thread_id, COUNT(*)::bigint AS unread_count
    FROM public.dm_messages m
    WHERE m.deleted_at IS NULL
      AND m.read_at IS NULL
      AND m.sender_id <> auth.uid()
      AND m.thread_id IN (SELECT thread_id FROM me_threads)
    GROUP BY m.thread_id
)
SELECT
    t.id AS thread_id,
    op.other_user_id,
    p.full_name AS other_user_name,
    p.current_job_title AS other_user_title,
    p.company_name AS other_user_company,
    p.role AS other_user_role,
    false AS is_group,
    NULL::text AS group_name,
    2::bigint AS participant_count,
    NULL::text AS context_type,
    COALESCE(c.status = 'accepted', false) AS can_send,
    COALESCE(u.unread_count, 0) AS unread_count,
    lm.last_message_excerpt,
    lm.last_message_at,
    t.created_at,
    t.updated_at
FROM me_threads mt
JOIN public.dm_threads t ON t.id = mt.thread_id
JOIN other_participants op ON op.thread_id = mt.thread_id
LEFT JOIN public.profiles p ON p.id = op.other_user_id
LEFT JOIN public.connections c ON c.tenant_id = (SELECT current_tenant_id())
  AND ((c.requester_id = auth.uid() AND c.recipient_id = op.other_user_id)
    OR (c.requester_id = op.other_user_id AND c.recipient_id = auth.uid()))
LEFT JOIN latest_msg lm ON lm.thread_id = mt.thread_id
LEFT JOIN unread u ON u.thread_id = mt.thread_id;

GRANT SELECT ON public.v_my_dm_threads TO authenticated;

-- ============================================================
-- 5. RPCs
-- ============================================================

-- ensure_dm_thread_with(p_other uuid) -> thread_id
DROP FUNCTION IF EXISTS public.ensure_dm_thread_with(uuid);
CREATE OR REPLACE FUNCTION public.ensure_dm_thread_with(p_other uuid)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_me uuid := auth.uid();
  v_tid uuid;
BEGIN
  IF p_other = v_me THEN RAISE EXCEPTION 'cannot thread with self'; END IF;

  -- find existing 1:1 thread between me and p_other
  SELECT t.id INTO v_tid
  FROM public.dm_threads t
  JOIN public.dm_participants p1 ON p1.thread_id = t.id AND p1.user_id = v_me
  JOIN public.dm_participants p2 ON p2.thread_id = t.id AND p2.user_id = p_other
  WHERE t.tenant_id = (SELECT current_tenant_id())
  LIMIT 1;

  IF v_tid IS NOT NULL THEN
    RETURN v_tid;
  END IF;

  -- create new thread and participants
  INSERT INTO public.dm_threads (tenant_id, created_by)
  VALUES ((SELECT current_tenant_id()), v_me)
  RETURNING id INTO v_tid;

  INSERT INTO public.dm_participants (thread_id, user_id) VALUES (v_tid, v_me);
  INSERT INTO public.dm_participants (thread_id, user_id) VALUES (v_tid, p_other);

  RETURN v_tid;
END;
$$;

-- get_or_create_dm_thread / dm_get_or_create_thread aliases
DROP FUNCTION IF EXISTS public.get_or_create_dm_thread(uuid, uuid);
CREATE OR REPLACE FUNCTION public.get_or_create_dm_thread(p_user1 uuid, p_user2 uuid)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN public.ensure_dm_thread_with(p_user2); -- uses auth.uid as me, assumes p_user1 == auth.uid
END;
$$;

DROP FUNCTION IF EXISTS public.dm_get_or_create_thread(uuid, uuid);
CREATE OR REPLACE FUNCTION public.dm_get_or_create_thread(u1 uuid, u2 uuid)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN public.ensure_dm_thread_with(u2);
END;
$$;

-- send_dm_message
DROP FUNCTION IF EXISTS public.send_dm_message(uuid, text, uuid, jsonb);
CREATE OR REPLACE FUNCTION public.send_dm_message(
  p_thread_id uuid,
  p_body text,
  p_client_id uuid DEFAULT NULL,
  p_meta jsonb DEFAULT NULL
)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_me uuid := auth.uid();
  v_msg_id uuid;
BEGIN
  -- verify participant
  IF NOT EXISTS (
    SELECT 1 FROM public.dm_participants WHERE thread_id = p_thread_id AND user_id = v_me
  ) THEN
    RAISE EXCEPTION 'not a participant';
  END IF;

  INSERT INTO public.dm_messages (thread_id, sender_id, body, client_id, metadata)
  VALUES (p_thread_id, v_me, p_body, p_client_id, p_meta)
  RETURNING id INTO v_msg_id;

  UPDATE public.dm_threads SET last_message_at = now(), updated_at = now() WHERE id = p_thread_id;

  RETURN v_msg_id;
END;
$$;

-- dm_mark_thread_read
DROP FUNCTION IF EXISTS public.dm_mark_thread_read(uuid, uuid);
CREATE OR REPLACE FUNCTION public.dm_mark_thread_read(
  p_thread_id uuid,
  p_user_id uuid
)
RETURNS void
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
BEGIN
  UPDATE public.dm_messages
  SET read_at = COALESCE(read_at, now())
  WHERE thread_id = p_thread_id
    AND sender_id <> p_user_id
    AND read_at IS NULL;
END;
$$;

-- are_users_connected
DROP FUNCTION IF EXISTS public.are_users_connected(uuid);
CREATE OR REPLACE FUNCTION public.are_users_connected(p_other uuid)
RETURNS boolean
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
BEGIN
  RETURN EXISTS (
    SELECT 1 FROM public.connections
    WHERE tenant_id = (SELECT current_tenant_id())
      AND status = 'accepted'
      AND ((requester_id = auth.uid() AND recipient_id = p_other)
        OR (requester_id = p_other AND recipient_id = auth.uid()))
  );
END;
$$;

-- request_connection
DROP FUNCTION IF EXISTS public.request_connection(uuid);
CREATE OR REPLACE FUNCTION public.request_connection(p_recipient uuid)
RETURNS uuid
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_me uuid := auth.uid();
  v_id uuid;
BEGIN
  IF p_recipient = v_me THEN RAISE EXCEPTION 'cannot connect to self'; END IF;

  -- if other already requested me, accept it instead
  SELECT id INTO v_id
  FROM public.connections
  WHERE tenant_id = (SELECT current_tenant_id())
    AND requester_id = p_recipient AND recipient_id = v_me AND status = 'pending'
  LIMIT 1;

  IF v_id IS NOT NULL THEN
    UPDATE public.connections SET status = 'accepted', updated_at = now() WHERE id = v_id;
    RETURN v_id;
  END IF;

  -- idempotent upsert
  INSERT INTO public.connections (tenant_id, requester_id, recipient_id, status)
  VALUES ((SELECT current_tenant_id()), v_me, p_recipient, 'pending')
  ON CONFLICT (tenant_id, requester_id, recipient_id) DO UPDATE SET status = 'pending', updated_at = now()
  RETURNING id INTO v_id;

  RETURN v_id;
END;
$$;

-- connection_accept
DROP FUNCTION IF EXISTS public.connection_accept(uuid);
CREATE OR REPLACE FUNCTION public.connection_accept(p_connection_id uuid)
RETURNS void
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_recipient uuid;
  v_requester uuid;
  v_tenant uuid;
BEGIN
  SELECT recipient_id, requester_id, tenant_id INTO v_recipient, v_requester, v_tenant
  FROM public.connections WHERE id = p_connection_id;

  IF v_recipient IS NULL THEN RAISE EXCEPTION 'connection not found'; END IF;
  IF v_recipient <> auth.uid() THEN RAISE EXCEPTION 'not recipient'; END IF;

  UPDATE public.connections SET status = 'accepted', updated_at = now() WHERE id = p_connection_id;

  -- ensure DM thread exists
  PERFORM public.ensure_dm_thread_with(v_requester);
END;
$$;

-- dm_export_user_data
DROP FUNCTION IF EXISTS public.dm_export_user_data(uuid);
CREATE OR REPLACE FUNCTION public.dm_export_user_data(p_user_id uuid DEFAULT NULL)
RETURNS json
SECURITY DEFINER
LANGUAGE plpgsql
AS $$
DECLARE
  v_user uuid := COALESCE(p_user_id, auth.uid());
BEGIN
  RETURN json_build_object(
    'threads', COALESCE((
      SELECT json_agg(json_build_object('thread_id', thread_id, 'other_user_id', other_user_id, 'other_user_name', other_user_name))
      FROM public.v_my_dm_threads
    ), '[]'::json),
    'messages', COALESCE((
      SELECT json_agg(json_build_object('id', id, 'thread_id', thread_id, 'sender_id', sender_id, 'body', body, 'created_at', created_at))
      FROM public.dm_messages
      WHERE sender_id = v_user OR thread_id IN (SELECT thread_id FROM public.dm_participants WHERE user_id = v_user)
    ), '[]'::json),
    'reports_sent', '[]'::json,
    'reports_received', '[]'::json
  );
END;
$$;

-- ============================================================
-- 6. Grant/revoke
-- ============================================================
REVOKE ALL ON public.connections FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.connections TO authenticated;

REVOKE ALL ON public.dm_threads FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE ON public.dm_threads TO authenticated;

REVOKE ALL ON public.dm_participants FROM PUBLIC, anon;
GRANT SELECT, INSERT, DELETE ON public.dm_participants TO authenticated;

REVOKE ALL ON public.dm_messages FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.dm_messages TO authenticated;

REVOKE ALL ON FUNCTION public.ensure_dm_thread_with(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.ensure_dm_thread_with(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.get_or_create_dm_thread(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_or_create_dm_thread(uuid, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.dm_get_or_create_thread(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_get_or_create_thread(uuid, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.send_dm_message(uuid, text, uuid, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.send_dm_message(uuid, text, uuid, jsonb) TO authenticated;

REVOKE ALL ON FUNCTION public.dm_mark_thread_read(uuid, uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_mark_thread_read(uuid, uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.are_users_connected(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.are_users_connected(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.request_connection(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.request_connection(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.connection_accept(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.connection_accept(uuid) TO authenticated;

REVOKE ALL ON FUNCTION public.dm_export_user_data(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.dm_export_user_data(uuid) TO authenticated;

COMMIT;
