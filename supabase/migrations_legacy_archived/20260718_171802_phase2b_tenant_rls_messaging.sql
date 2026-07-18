-- ============================================================
-- Phase 2B: Tenant-scoped RLS for Messaging root tables
-- Tables: conversations, dm_threads, messages, notifications,
--         notification_preferences, email_queue
-- ============================================================

-- ---------- conversations ----------
DROP POLICY IF EXISTS "Users can see conversations they are members of" ON public.conversations;
DROP POLICY IF EXISTS block_rejected_on_conversations_insert ON public.conversations;
DROP POLICY IF EXISTS block_rejected_on_conversations_update ON public.conversations;
DROP POLICY IF EXISTS conv_select_participant ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_delete ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_insert ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_select ON public.conversations;
DROP POLICY IF EXISTS conversations_participants_update ON public.conversations;
DROP POLICY IF EXISTS conversations_select ON public.conversations;

CREATE POLICY conversations_tenant_select ON public.conversations
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY conversations_tenant_insert ON public.conversations
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY conversations_tenant_update ON public.conversations
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY conversations_tenant_delete ON public.conversations
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- dm_threads ----------
DROP POLICY IF EXISTS dm_threads_insert_participants_or_admin ON public.dm_threads;
DROP POLICY IF EXISTS dm_threads_participants_rw ON public.dm_threads;
DROP POLICY IF EXISTS dm_threads_select ON public.dm_threads;

CREATE POLICY dm_threads_tenant_select ON public.dm_threads
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY dm_threads_tenant_insert ON public.dm_threads
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY dm_threads_tenant_update ON public.dm_threads
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY dm_threads_tenant_delete ON public.dm_threads
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- messages ----------
DROP POLICY IF EXISTS block_deleted_on_messages_del ON public.messages;
DROP POLICY IF EXISTS block_deleted_on_messages_ins ON public.messages;
DROP POLICY IF EXISTS block_deleted_on_messages_upd ON public.messages;
DROP POLICY IF EXISTS block_message_deletes_from_blocked_users ON public.messages;
DROP POLICY IF EXISTS block_message_inserts_from_blocked_users ON public.messages;
DROP POLICY IF EXISTS block_rejected_on_messages_insert ON public.messages;
DROP POLICY IF EXISTS block_rejected_on_messages_update ON public.messages;
DROP POLICY IF EXISTS messages_insert ON public.messages;
DROP POLICY IF EXISTS messages_participants_delete ON public.messages;
DROP POLICY IF EXISTS messages_participants_insert ON public.messages;
DROP POLICY IF EXISTS messages_participants_select ON public.messages;
DROP POLICY IF EXISTS messages_participants_update ON public.messages;
DROP POLICY IF EXISTS msg_insert_self ON public.messages;
DROP POLICY IF EXISTS msg_read_participants ON public.messages;

CREATE POLICY messages_tenant_select ON public.messages
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY messages_tenant_insert ON public.messages
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY messages_tenant_update ON public.messages
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY messages_tenant_delete ON public.messages
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- notifications ----------
DROP POLICY IF EXISTS notifications_delete_admin_only ON public.notifications;
DROP POLICY IF EXISTS notifications_insert_service ON public.notifications;
DROP POLICY IF EXISTS notifications_insert_via_function ON public.notifications;
DROP POLICY IF EXISTS notifications_select_self_or_admin ON public.notifications;
DROP POLICY IF EXISTS notifications_update_self_or_admin ON public.notifications;

CREATE POLICY notifications_tenant_select ON public.notifications
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY notifications_tenant_insert ON public.notifications
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notifications_tenant_update ON public.notifications
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notifications_tenant_delete ON public.notifications
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- notification_preferences ----------
DROP POLICY IF EXISTS notification_prefs_delete_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_insert_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_select_own ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_select_self_or_admin ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_update_own ON public.notification_preferences;
DROP POLICY IF EXISTS notification_prefs_update_self_or_admin ON public.notification_preferences;

CREATE POLICY notification_preferences_tenant_select ON public.notification_preferences
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY notification_preferences_tenant_insert ON public.notification_preferences
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notification_preferences_tenant_update ON public.notification_preferences
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY notification_preferences_tenant_delete ON public.notification_preferences
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ---------- email_queue ----------
DROP POLICY IF EXISTS admins_can_read_email_queue ON public.email_queue;
DROP POLICY IF EXISTS service_role_can_write_email_queue ON public.email_queue;
DROP POLICY IF EXISTS users_can_read_own_email_queue ON public.email_queue;

CREATE POLICY email_queue_tenant_select ON public.email_queue
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY email_queue_tenant_insert ON public.email_queue
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY email_queue_tenant_update ON public.email_queue
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY email_queue_tenant_delete ON public.email_queue
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
