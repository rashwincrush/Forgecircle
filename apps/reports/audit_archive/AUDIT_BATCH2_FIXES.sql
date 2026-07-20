-- =============================================================================
-- ForgeCircle Batch 2 RLS & API Fixes
-- Notifications + News + Messaging Backend Audit
-- =============================================================================
-- Date: 2026-07-21
-- Scope: PROJ-FORGECIRCLE only
-- Focus: CIRCLE-65/66/67 (Notifications), CIRCLE-62/63/64 (News), CIRCLE-8/9/10 (Messaging)
-- =============================================================================

-- ============================================================================
-- FIX 1: Add Missing UPDATE/DELETE Policies to dm_messages
-- ============================================================================
-- Issue: dm_messages table has RLS enabled but no UPDATE/DELETE policies
-- Impact: Users cannot mark messages as read or delete messages
-- Severity: CRITICAL (P0)

-- BEFORE: Only SELECT and INSERT policies exist
-- AFTER: Add UPDATE for read_at tracking and DELETE for message removal

-- Add UPDATE policy for read receipt tracking
CREATE POLICY "dm_messages_update_read" ON "public"."dm_messages" 
  FOR UPDATE TO "authenticated" 
  USING (
    -- User must be a participant in the thread
    EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  )
  WITH CHECK (
    -- Only allow updating read_at timestamp, not body or sender_id
    -- This is enforced by the application layer, but RLS allows the update
    EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  );

-- Add DELETE policy for message deletion
CREATE POLICY "dm_messages_delete" ON "public"."dm_messages" 
  FOR DELETE TO "authenticated" 
  USING (
    -- User can delete their own messages or any message in their thread
    sender_id = auth.uid()
    OR EXISTS (
      SELECT 1 FROM public.dm_participants p
      WHERE p.thread_id = dm_messages.thread_id 
        AND p.user_id = auth.uid()
    )
  );

-- ============================================================================
-- FIX 2: Add Missing Policies to dm_participants
-- ============================================================================
-- Issue: dm_participants table missing INSERT, UPDATE, DELETE policies
-- Impact: Users cannot manage thread participants
-- Severity: MEDIUM (P2)

-- Add INSERT policy for adding participants
CREATE POLICY "dm_participants_insert" ON "public"."dm_participants" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    -- User can only add themselves
    user_id = auth.uid()
  );

-- Add UPDATE policy (minimal - only for status/mute flags if needed)
CREATE POLICY "dm_participants_update" ON "public"."dm_participants" 
  FOR UPDATE TO "authenticated" 
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

-- Add DELETE policy for leaving threads
CREATE POLICY "dm_participants_delete" ON "public"."dm_participants" 
  FOR DELETE TO "authenticated" 
  USING (user_id = auth.uid());

-- ============================================================================
-- FIX 3: Replace News Write Policies with Admin-Only Restrictions
-- ============================================================================
-- Issue: news_tenant_insert/update/delete allow any authenticated user
-- Impact: Any user can create, edit, or delete news articles
-- Severity: HIGH (P1)

-- BEFORE: Tenant-based access (any authenticated user in tenant)
-- AFTER: Admin-only access

-- Drop existing overly-permissive policies
DROP POLICY IF EXISTS "news_tenant_insert" ON "public"."news";
DROP POLICY IF EXISTS "news_tenant_update" ON "public"."news";
DROP POLICY IF EXISTS "news_tenant_delete" ON "public"."news";

-- Add admin-only INSERT policy
CREATE POLICY "news_admin_insert" ON "public"."news" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

-- Add admin-only UPDATE policy
CREATE POLICY "news_admin_update" ON "public"."news" 
  FOR UPDATE TO "authenticated" 
  USING (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  )
  WITH CHECK (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

-- Add admin-only DELETE policy
CREATE POLICY "news_admin_delete" ON "public"."news" 
  FOR DELETE TO "authenticated" 
  USING (
    ("tenant_id" = "public"."current_tenant_id"()) 
    AND "public"."is_platform_admin"()
  );

-- Keep SELECT policy permissive (users can read published news)
-- news_tenant_select remains unchanged

-- ============================================================================
-- FIX 4: Replace Notifications Policies with User-Specific Restrictions
-- ============================================================================
-- Issue: notifications_tenant_select allows reading all tenant notifications
-- Impact: Users can read notifications intended for other users (privacy violation)
-- Severity: HIGH (P1)

-- BEFORE: Tenant-based access (any authenticated user in tenant)
-- AFTER: User-specific access (only own notifications)

-- Drop existing overly-permissive policies
DROP POLICY IF EXISTS "notifications_tenant_select" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_tenant_insert" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_tenant_update" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_tenant_delete" ON "public"."notifications";

-- Add user-specific SELECT policy
CREATE POLICY "notifications_user_select" ON "public"."notifications" 
  FOR SELECT TO "authenticated" 
  USING (
    (recipient_id = auth.uid())
    OR (user_id = auth.uid())
    OR "public"."is_platform_admin"()
  );

-- Add service_role INSERT policy (notifications created server-side only)
CREATE POLICY "notifications_service_insert" ON "public"."notifications" 
  FOR INSERT TO "service_role"
  WITH CHECK (true);

-- Add user UPDATE policy (for marking as read)
CREATE POLICY "notifications_user_update" ON "public"."notifications" 
  FOR UPDATE TO "authenticated" 
  USING (
    (recipient_id = auth.uid() OR user_id = auth.uid())
  )
  WITH CHECK (
    (recipient_id = auth.uid() OR user_id = auth.uid())
  );

-- Add user DELETE policy
CREATE POLICY "notifications_user_delete" ON "public"."notifications" 
  FOR DELETE TO "authenticated" 
  USING (
    (recipient_id = auth.uid() OR user_id = auth.uid())
    OR "public"."is_platform_admin"()
  );

-- ============================================================================
-- FIX 5: Add WITH CHECK Clause to news_comments UPDATE Policy
-- ============================================================================
-- Issue: news_comments_update has USING but no WITH CHECK
-- Impact: Could allow privilege escalation in UPDATE operations
-- Severity: MEDIUM (P2)

DROP POLICY IF EXISTS "news_comments_update" ON "public"."news_comments";

CREATE POLICY "news_comments_update" ON "public"."news_comments" 
  AS RESTRICTIVE FOR UPDATE TO "authenticated" 
  USING (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid")) 
    AND ("created_at" > ("now"() - '24:00:00'::interval))
  )
  WITH CHECK (
    ("user_id" = ( SELECT "auth"."uid"() AS "uid")) 
    AND ("created_at" > ("now"() - '24:00:00'::interval))
  );

-- ============================================================================
-- FIX 6: Add Conversation Isolation to messages Table
-- ============================================================================
-- Issue: messages table uses tenant-based RLS, no conversation isolation
-- Impact: Users can read messages from other conversations in same tenant
-- Severity: HIGH (P1)

-- BEFORE: Tenant-based access
-- AFTER: Conversation-based access with participant check

DROP POLICY IF EXISTS "messages_tenant_select" ON "public"."messages";
DROP POLICY IF EXISTS "messages_tenant_insert" ON "public"."messages";
DROP POLICY IF EXISTS "messages_tenant_update" ON "public"."messages";
DROP POLICY IF EXISTS "messages_tenant_delete" ON "public"."messages";

-- Add conversation-aware SELECT policy
CREATE POLICY "messages_conversation_select" ON "public"."messages" 
  FOR SELECT TO "authenticated" 
  USING (
    -- User must be a participant in the conversation
    EXISTS (
      SELECT 1 FROM public.conversations c
      WHERE c.id = messages.conversation_id
        AND (
          c.user_a = auth.uid()
          OR c.user_b = auth.uid()
          OR "public"."is_platform_admin"()
        )
    )
  );

-- Add conversation-aware INSERT policy
CREATE POLICY "messages_conversation_insert" ON "public"."messages" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (
    sender_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.conversations c
      WHERE c.id = messages.conversation_id
        AND (c.user_a = auth.uid() OR c.user_b = auth.uid())
    )
    AND "public"."fc_is_fully_approved"(auth.uid())
    AND NOT "public"."is_user_blocked"(auth.uid())
  );

-- Add conversation-aware UPDATE policy
CREATE POLICY "messages_conversation_update" ON "public"."messages" 
  FOR UPDATE TO "authenticated" 
  USING (
    EXISTS (
      SELECT 1 FROM public.conversations c
      WHERE c.id = messages.conversation_id
        AND (c.user_a = auth.uid() OR c.user_b = auth.uid())
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.conversations c
      WHERE c.id = messages.conversation_id
        AND (c.user_a = auth.uid() OR c.user_b = auth.uid())
    )
  );

-- Add conversation-aware DELETE policy
CREATE POLICY "messages_conversation_delete" ON "public"."messages" 
  FOR DELETE TO "authenticated" 
  USING (
    sender_id = auth.uid()
    AND EXISTS (
      SELECT 1 FROM public.conversations c
      WHERE c.id = messages.conversation_id
        AND (c.user_a = auth.uid() OR c.user_b = auth.uid())
    )
  );

-- ============================================================================
-- FIX 7: Add RLS Policies to notification_preferences
-- ============================================================================
-- Issue: notification_preferences table has RLS enabled but no policies
-- Impact: Users cannot manage their notification preferences
-- Severity: MEDIUM (P2)

ALTER TABLE "public"."notification_preferences" ENABLE ROW LEVEL SECURITY;

CREATE POLICY "notification_preferences_select" ON "public"."notification_preferences" 
  FOR SELECT TO "authenticated" 
  USING (user_id = auth.uid());

CREATE POLICY "notification_preferences_insert" ON "public"."notification_preferences" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "notification_preferences_update" ON "public"."notification_preferences" 
  FOR UPDATE TO "authenticated" 
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "notification_preferences_delete" ON "public"."notification_preferences" 
  FOR DELETE TO "authenticated" 
  USING (user_id = auth.uid());

-- ============================================================================
-- FIX 8: Add User INSERT Policy to news_views
-- ============================================================================
-- Issue: news_views table missing user INSERT policy
-- Impact: Users cannot record that they viewed news
-- Severity: MEDIUM (P2)

-- Keep existing SELECT policy (admin-only)
-- Add INSERT policy for users to record views

CREATE POLICY "news_views_insert_user" ON "public"."news_views" 
  FOR INSERT TO "authenticated" 
  WITH CHECK (user_id = auth.uid());

-- ============================================================================
-- FIX 9: Add Rate Limiting Function for Notifications
-- ============================================================================
-- Issue: No rate limiting on notification creation
-- Impact: Notification spam possible
-- Severity: MEDIUM (P2)

-- This function already exists in the schema (check_notification_rate_limit_v2)
-- Ensure it's being called in notification creation functions

-- Verify the function exists and is properly configured:
-- SELECT proname FROM pg_proc WHERE proname = 'check_notification_rate_limit_v2';

-- ============================================================================
-- FIX 10: Add Validation to notification_preferences Constraints
-- ============================================================================
-- Issue: No constraints on notification frequency/priority values
-- Impact: Invalid preferences could be stored
-- Severity: LOW (P3)

-- Add CHECK constraints if not already present
ALTER TABLE "public"."notification_preferences" 
  ADD CONSTRAINT "chk_notification_frequency" 
  CHECK (frequency IN ('immediate', 'daily', 'weekly', 'never'));

ALTER TABLE "public"."notification_preferences" 
  ADD CONSTRAINT "chk_notification_priority" 
  CHECK (priority IN ('low', 'normal', 'high'));

-- ============================================================================
-- VERIFICATION QUERIES
-- ============================================================================

-- Verify dm_messages has all 4 policies
SELECT tablename, policyname, cmd, permissive
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'dm_messages'
ORDER BY cmd;

-- Expected output:
-- dm_messages | dm_messages_delete    | DELETE | PERMISSIVE
-- dm_messages | dm_messages_insert    | INSERT | PERMISSIVE
-- dm_messages | dm_messages_select    | SELECT | PERMISSIVE
-- dm_messages | dm_messages_select_own_threads | SELECT | PERMISSIVE
-- dm_messages | dm_messages_update_read | UPDATE | PERMISSIVE

-- Verify notifications policies are user-specific
SELECT tablename, policyname, cmd, qual
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'notifications'
ORDER BY cmd;

-- Expected output should show recipient_id or user_id checks, not tenant_id

-- Verify news policies are admin-only
SELECT tablename, policyname, cmd, qual
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'news'
ORDER BY cmd;

-- Expected output should show is_platform_admin() checks

-- Verify notification_preferences has policies
SELECT tablename, policyname, cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'notification_preferences'
ORDER BY cmd;

-- Expected output:
-- notification_preferences | notification_preferences_delete | DELETE
-- notification_preferences | notification_preferences_insert | INSERT
-- notification_preferences | notification_preferences_select | SELECT
-- notification_preferences | notification_preferences_update | UPDATE

-- ============================================================================
-- ROLLBACK NOTES
-- ============================================================================

/*
If any of these fixes cause issues, rollback using:

-- Rollback FIX 1 (dm_messages policies)
DROP POLICY IF EXISTS "dm_messages_update_read" ON "public"."dm_messages";
DROP POLICY IF EXISTS "dm_messages_delete" ON "public"."dm_messages";

-- Rollback FIX 2 (dm_participants policies)
DROP POLICY IF EXISTS "dm_participants_insert" ON "public"."dm_participants";
DROP POLICY IF EXISTS "dm_participants_update" ON "public"."dm_participants";
DROP POLICY IF EXISTS "dm_participants_delete" ON "public"."dm_participants";

-- Rollback FIX 3 (news policies)
DROP POLICY IF EXISTS "news_admin_insert" ON "public"."news";
DROP POLICY IF EXISTS "news_admin_update" ON "public"."news";
DROP POLICY IF EXISTS "news_admin_delete" ON "public"."news";

-- Rollback FIX 4 (notifications policies)
DROP POLICY IF EXISTS "notifications_user_select" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_service_insert" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_user_update" ON "public"."notifications";
DROP POLICY IF EXISTS "notifications_user_delete" ON "public"."notifications";

-- Rollback FIX 5 (news_comments UPDATE)
DROP POLICY IF EXISTS "news_comments_update" ON "public"."news_comments";

-- Rollback FIX 6 (messages policies)
DROP POLICY IF EXISTS "messages_conversation_select" ON "public"."messages";
DROP POLICY IF EXISTS "messages_conversation_insert" ON "public"."messages";
DROP POLICY IF EXISTS "messages_conversation_update" ON "public"."messages";
DROP POLICY IF EXISTS "messages_conversation_delete" ON "public"."messages";

-- Rollback FIX 7 (notification_preferences policies)
DROP POLICY IF EXISTS "notification_preferences_select" ON "public"."notification_preferences";
DROP POLICY IF EXISTS "notification_preferences_insert" ON "public"."notification_preferences";
DROP POLICY IF EXISTS "notification_preferences_update" ON "public"."notification_preferences";
DROP POLICY IF EXISTS "notification_preferences_delete" ON "public"."notification_preferences";

-- Rollback FIX 8 (news_views INSERT)
DROP POLICY IF EXISTS "news_views_insert_user" ON "public"."news_views";

-- Rollback FIX 9 & 10 (constraints)
ALTER TABLE "public"."notification_preferences" 
  DROP CONSTRAINT IF EXISTS "chk_notification_frequency";
ALTER TABLE "public"."notification_preferences" 
  DROP CONSTRAINT IF EXISTS "chk_notification_priority";
*/

