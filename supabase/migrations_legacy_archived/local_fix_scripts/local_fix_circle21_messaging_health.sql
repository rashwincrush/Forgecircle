-- Health-check follow-up for CIRCLE-21 messaging patch
BEGIN;

-- Index missing FK
cREATE INDEX IF NOT EXISTS idx_dm_threads_created_by ON public.dm_threads(created_by);

-- Rewrite RLS policies to avoid auth.uid() directly in policy quals
-- (required by db_health_check.sql auth_rls_initplan check)
DROP POLICY IF EXISTS "dm_threads_select_participant" ON public.dm_threads;
CREATE POLICY "dm_threads_select_participant" ON public.dm_threads FOR SELECT
  USING (tenant_id = (SELECT current_tenant_id())
         AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_threads_insert_auth" ON public.dm_threads;
CREATE POLICY "dm_threads_insert_auth" ON public.dm_threads FOR INSERT
  WITH CHECK (tenant_id = (SELECT current_tenant_id()) AND created_by = (SELECT auth.uid()));

DROP POLICY IF EXISTS "dm_threads_update_participant" ON public.dm_threads;
CREATE POLICY "dm_threads_update_participant" ON public.dm_threads FOR UPDATE
  USING (tenant_id = (SELECT current_tenant_id())
         AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_messages_select" ON public.dm_messages;
CREATE POLICY "dm_messages_select" ON public.dm_messages FOR SELECT
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_messages_insert" ON public.dm_messages;
CREATE POLICY "dm_messages_insert" ON public.dm_messages FOR INSERT
  WITH CHECK (sender_id = (SELECT auth.uid())
              AND EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_messages_update_read" ON public.dm_messages;
CREATE POLICY "dm_messages_update_read" ON public.dm_messages FOR UPDATE
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_messages_delete" ON public.dm_messages;
CREATE POLICY "dm_messages_delete" ON public.dm_messages FOR DELETE
  USING (sender_id = (SELECT auth.uid()));

DROP POLICY IF EXISTS "dm_participants_select" ON public.dm_participants;
CREATE POLICY "dm_participants_select" ON public.dm_participants FOR SELECT
  USING (EXISTS (SELECT 1 FROM public.dm_participants dp WHERE dp.thread_id = thread_id AND dp.user_id = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_participants_insert" ON public.dm_participants;
CREATE POLICY "dm_participants_insert" ON public.dm_participants FOR INSERT
  WITH CHECK (EXISTS (SELECT 1 FROM public.dm_threads t WHERE t.id = thread_id AND t.created_by = (SELECT auth.uid())));

DROP POLICY IF EXISTS "dm_participants_delete" ON public.dm_participants;
CREATE POLICY "dm_participants_delete" ON public.dm_participants FOR DELETE
  USING (EXISTS (SELECT 1 FROM public.dm_threads t WHERE t.id = thread_id AND t.created_by = (SELECT auth.uid())));

-- connections policies
DROP POLICY IF EXISTS "connections_select_own" ON public.connections;
DROP POLICY IF EXISTS "connections_insert_own" ON public.connections;
DROP POLICY IF EXISTS "connections_update_own" ON public.connections;
DROP POLICY IF EXISTS "connections_delete_own" ON public.connections;

CREATE POLICY "connections_select_own" ON public.connections FOR SELECT
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = (SELECT auth.uid()) OR recipient_id = (SELECT auth.uid())));

CREATE POLICY "connections_insert_own" ON public.connections FOR INSERT
  WITH CHECK (tenant_id = (SELECT current_tenant_id())
              AND requester_id = (SELECT auth.uid()));

CREATE POLICY "connections_update_own" ON public.connections FOR UPDATE
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = (SELECT auth.uid()) OR recipient_id = (SELECT auth.uid())))
  WITH CHECK (tenant_id = (SELECT current_tenant_id()));

CREATE POLICY "connections_delete_own" ON public.connections FOR DELETE
  USING (tenant_id = (SELECT current_tenant_id())
         AND (requester_id = (SELECT auth.uid()) OR recipient_id = (SELECT auth.uid())));

COMMIT;
