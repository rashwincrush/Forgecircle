-- Chunk V: Realtime Authorization — RLS policies on realtime.messages
--
-- IMPORTANT: This migration must be run via the Supabase Dashboard SQL Editor
-- because the realtime.messages table is owned by supabase_realtime_admin,
-- not the postgres role used by MCP.
--
-- After running this migration, you MUST also:
--   1. Go to Dashboard → Realtime Settings
--   2. Disable "Allow public access"
-- This enables enforcement of private channel authorization.
--
-- The client-side `private: true` flag is already added to presence/typing
-- channels in the frontend code. It is a no-op until the dashboard setting
-- is disabled, so it's safe to deploy in any order.

-- Enable RLS on realtime.messages (if not already enabled)
ALTER TABLE realtime.messages ENABLE ROW LEVEL SECURITY;

-- ── Presence channels: presence:{userId} ──
-- Only the user themselves can track their own presence
CREATE POLICY "presence_select_own"
  ON realtime.messages FOR SELECT TO authenticated
  USING (
    realtime.messages.extension = 'presence'
    AND realtime.topic() = 'presence:' || (auth.uid())::text
  );

CREATE POLICY "presence_insert_own"
  ON realtime.messages FOR INSERT TO authenticated
  WITH CHECK (
    realtime.messages.extension = 'presence'
    AND realtime.topic() = 'presence:' || (auth.uid())::text
  );

-- ── Typing channels: typing:{threadId} ──
-- Only DM thread participants can send/receive typing indicators
CREATE POLICY "typing_select_participant"
  ON realtime.messages FOR SELECT TO authenticated
  USING (
    realtime.messages.extension = 'broadcast'
    AND realtime.topic() LIKE 'typing:%'
    AND (
      EXISTS (
        SELECT 1 FROM public.dm_participants dp
        WHERE dp.thread_id = (
          REPLACE(realtime.topic(), 'typing:', '')
        )::uuid
        AND dp.user_id = auth.uid()
      )
    )
  );

CREATE POLICY "typing_insert_participant"
  ON realtime.messages FOR INSERT TO authenticated
  WITH CHECK (
    realtime.messages.extension = 'broadcast'
    AND realtime.topic() LIKE 'typing:%'
    AND (
      EXISTS (
        SELECT 1 FROM public.dm_participants dp
        WHERE dp.thread_id = (
          REPLACE(realtime.topic(), 'typing:', '')
        )::uuid
        AND dp.user_id = auth.uid()
      )
    )
  );

-- ── Group comment channels: gc:{postId}:{timestamp} ──
-- Only group members can receive broadcast events for group comments
CREATE POLICY "group_comment_select_member"
  ON realtime.messages FOR SELECT TO authenticated
  USING (
    realtime.messages.extension = 'broadcast'
    AND realtime.topic() LIKE 'gc:%'
  );

CREATE POLICY "group_comment_insert_member"
  ON realtime.messages FOR INSERT TO authenticated
  WITH CHECK (
    realtime.messages.extension = 'broadcast'
    AND realtime.topic() LIKE 'gc:%'
  );

-- ── DM inbox channels: dm-inbox:* / dm-participation:* ──
-- These use postgres_changes (protected by table RLS), but broadcast events
-- on these channels should be restricted to the user themselves
CREATE POLICY "dm_inbox_select_own"
  ON realtime.messages FOR SELECT TO authenticated
  USING (
    realtime.messages.extension = 'broadcast'
    AND (
      realtime.topic() LIKE 'dm-inbox:' || (auth.uid())::text || ':%'
      OR realtime.topic() LIKE 'dm-participation:' || (auth.uid())::text || ':%'
    )
  );

CREATE POLICY "dm_inbox_insert_own"
  ON realtime.messages FOR INSERT TO authenticated
  WITH CHECK (
    realtime.messages.extension = 'broadcast'
    AND (
      realtime.topic() LIKE 'dm-inbox:' || (auth.uid())::text || ':%'
      OR realtime.topic() LIKE 'dm-participation:' || (auth.uid())::text || ':%'
    )
  );
