-- =============================================================================
-- ForgeCircle Batch 2 Verification Script
-- Notifications + News + Messaging RLS Audit
-- =============================================================================
-- Purpose: Verify all audit findings and test fixes
-- Date: 2026-07-21
-- Usage: Run after applying AUDIT_BATCH2_FIXES.sql
-- =============================================================================

-- ============================================================================
-- SECTION 1: Verify RLS Policies Exist
-- ============================================================================

-- 1.1: Verify dm_messages has all 4 required policies
SELECT 
  'dm_messages' AS table_name,
  policyname,
  cmd,
  permissive,
  CASE 
    WHEN cmd = 'SELECT' THEN 'Required'
    WHEN cmd = 'INSERT' THEN 'Required'
    WHEN cmd = 'UPDATE' THEN 'Required (NEW)'
    WHEN cmd = 'DELETE' THEN 'Required (NEW)'
  END AS requirement
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'dm_messages'
ORDER BY cmd;

-- Expected output (4 rows):
-- dm_messages | dm_messages_delete | DELETE | PERMISSIVE | Required (NEW)
-- dm_messages | dm_messages_insert | INSERT | PERMISSIVE | Required
-- dm_messages | dm_messages_select | SELECT | PERMISSIVE | Required
-- dm_messages | dm_messages_select_own_threads | SELECT | PERMISSIVE | Required
-- dm_messages | dm_messages_update_read | UPDATE | PERMISSIVE | Required (NEW)

-- 1.2: Verify dm_participants has all 4 required policies
SELECT 
  'dm_participants' AS table_name,
  policyname,
  cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'dm_participants'
ORDER BY cmd;

-- Expected output (4 rows):
-- dm_participants | dm_participants_delete | DELETE
-- dm_participants | dm_participants_insert | INSERT
-- dm_participants | dm_participants_select | SELECT
-- dm_participants | dm_participants_update | UPDATE

-- 1.3: Verify notifications has user-specific policies (not tenant-based)
SELECT 
  'notifications' AS table_name,
  policyname,
  cmd,
  CASE 
    WHEN qual LIKE '%recipient_id%' OR qual LIKE '%user_id%' THEN 'User-specific ✓'
    WHEN qual LIKE '%tenant_id%' THEN 'Tenant-based (OLD) ✗'
    ELSE 'Other'
  END AS policy_type
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'notifications'
ORDER BY cmd;

-- Expected output: All SELECT/UPDATE/DELETE should be user-specific, not tenant-based

-- 1.4: Verify news has admin-only write policies
SELECT 
  'news' AS table_name,
  policyname,
  cmd,
  CASE 
    WHEN cmd IN ('INSERT', 'UPDATE', 'DELETE') AND qual LIKE '%is_platform_admin%' THEN 'Admin-only ✓'
    WHEN cmd IN ('INSERT', 'UPDATE', 'DELETE') AND qual LIKE '%tenant_id%' THEN 'Tenant-based (OLD) ✗'
    WHEN cmd = 'SELECT' THEN 'Public read'
    ELSE 'Other'
  END AS policy_type
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'news'
ORDER BY cmd;

-- Expected output: INSERT/UPDATE/DELETE should all have is_platform_admin check

-- 1.5: Verify news_comments has WITH CHECK on UPDATE
SELECT 
  'news_comments' AS table_name,
  policyname,
  cmd,
  CASE 
    WHEN cmd = 'UPDATE' AND with_check IS NOT NULL THEN 'Has WITH CHECK ✓'
    WHEN cmd = 'UPDATE' AND with_check IS NULL THEN 'Missing WITH CHECK ✗'
    ELSE 'Other'
  END AS check_status
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'news_comments'
ORDER BY cmd;

-- Expected output: news_comments_update should have WITH CHECK

-- 1.6: Verify messages has conversation isolation (not tenant-based)
SELECT 
  'messages' AS table_name,
  policyname,
  cmd,
  CASE 
    WHEN qual LIKE '%conversation%' THEN 'Conversation-isolated ✓'
    WHEN qual LIKE '%tenant_id%' THEN 'Tenant-based (OLD) ✗'
    ELSE 'Other'
  END AS policy_type
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'messages'
ORDER BY cmd;

-- Expected output: All policies should reference conversation_id, not tenant_id

-- 1.7: Verify notification_preferences has all 4 policies
SELECT 
  'notification_preferences' AS table_name,
  policyname,
  cmd
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'notification_preferences'
ORDER BY cmd;

-- Expected output (4 rows):
-- notification_preferences | notification_preferences_delete | DELETE
-- notification_preferences | notification_preferences_insert | INSERT
-- notification_preferences | notification_preferences_select | SELECT
-- notification_preferences | notification_preferences_update | UPDATE

-- 1.8: Verify news_views has user INSERT policy
SELECT 
  'news_views' AS table_name,
  policyname,
  cmd,
  CASE 
    WHEN cmd = 'INSERT' AND with_check LIKE '%user_id%' THEN 'User-specific INSERT ✓'
    WHEN cmd = 'INSERT' THEN 'Missing user check ✗'
    ELSE 'Other'
  END AS policy_type
FROM pg_policies
WHERE schemaname = 'public' AND tablename = 'news_views'
ORDER BY cmd;

-- Expected output: Should have news_views_insert_user policy

-- ============================================================================
-- SECTION 2: Verify RLS is Enabled on All Tables
-- ============================================================================

SELECT 
  tablename,
  rowsecurity AS rls_enabled,
  CASE 
    WHEN rowsecurity = true THEN '✓'
    ELSE '✗ MISSING'
  END AS status
FROM pg_tables
WHERE schemaname = 'public' 
  AND tablename IN (
    'notifications', 'dm_messages', 'dm_threads', 'dm_participants',
    'news', 'news_comments', 'news_categories', 'news_views',
    'messages', 'notification_preferences', 'admin_notifications'
  )
ORDER BY tablename;

-- Expected output: All tables should have rowsecurity = true

-- ============================================================================
-- SECTION 3: Verify No Anon-Executable Functions (P22 Check)
-- ============================================================================

-- 3.1: Check for anon-executable SECURITY DEFINER functions
SELECT 
  'anon_executable_sd' AS check_name,
  COUNT(*)::int AS count,
  CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS status
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = true
  AND has_function_privilege('anon', p.oid, 'EXECUTE') = true
  AND p.proowner NOT IN (
    'supabase_admin'::regrole,
    'supabase_auth_admin'::regrole,
    'supabase_storage_admin'::regrole
  );

-- Expected: count = 0, status = PASS

-- 3.2: Check for anon-executable non-SD functions
SELECT 
  'anon_executable_non_sd' AS check_name,
  COUNT(*)::int AS count,
  CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS status
FROM pg_proc p
JOIN pg_namespace n ON n.oid = p.pronamespace
WHERE n.nspname = 'public'
  AND p.prosecdef = false
  AND p.prokind = 'f'
  AND has_function_privilege('anon', p.oid, 'EXECUTE') = true;

-- Expected: count = 0, status = PASS

-- ============================================================================
-- SECTION 4: Verify No FOR ALL Missing USING (P16 Check)
-- ============================================================================

SELECT 
  'for_all_missing_using' AS check_name,
  COUNT(*)::int AS count,
  CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS status
FROM pg_policies
WHERE schemaname = 'public'
  AND cmd = 'ALL'
  AND (qual IS NULL OR qual = '')
  AND with_check IS NOT NULL AND with_check != ''
  AND NOT roles::text[] @> ARRAY['service_role']::text[];

-- Expected: count = 0, status = PASS

-- ============================================================================
-- SECTION 5: Verify RLS Enabled Tables Have Policies
-- ============================================================================

SELECT 
  'rls_enabled_no_policy' AS check_name,
  COUNT(*)::int AS count,
  CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS status
FROM pg_tables t
WHERE t.schemaname = 'public'
  AND t.rowsecurity = true
  AND NOT EXISTS (
    SELECT 1 FROM pg_policies p
    WHERE p.schemaname = 'public'
      AND p.tablename = t.tablename
  );

-- Expected: count = 0, status = PASS

-- ============================================================================
-- SECTION 6: Test RLS Policies (Requires Auth Context)
-- ============================================================================

-- NOTE: These tests require a valid session token
-- Replace '<user_id>' with actual test user ID
-- Replace '<session_token>' with actual session token

-- 6.1: Test notifications user-specific read
-- SELECT COUNT(*) FROM notifications WHERE recipient_id = '<user_id>';
-- Expected: Only returns user's own notifications

-- 6.2: Test dm_messages read receipt update
-- UPDATE dm_messages SET read_at = now() WHERE id = '<message_id>';
-- Expected: Succeeds if user is thread participant, fails otherwise

-- 6.3: Test news admin-only insert
-- INSERT INTO news (title, content, tenant_id) VALUES ('Test', 'Test', current_tenant_id());
-- Expected: Fails if user is not admin

-- 6.4: Test messages conversation isolation
-- SELECT COUNT(*) FROM messages WHERE conversation_id = '<conv_id>';
-- Expected: Only returns if user is conversation participant

-- ============================================================================
-- SECTION 7: Verify Email-Worker Configuration
-- ============================================================================

-- 7.1: Check SMTP settings
SELECT 
  id,
  provider_name,
  smtp_host,
  smtp_port,
  is_active,
  CASE 
    WHEN provider_name = 'custom_smtp' AND smtp_host IS NOT NULL THEN 'Configured ✓'
    WHEN provider_name = 'custom_smtp' AND smtp_host IS NULL THEN 'Missing host ✗'
    ELSE 'Not custom SMTP'
  END AS status
FROM smtp_settings
WHERE is_active = true;

-- Expected: If custom_smtp is active, should have smtp_host and smtp_port

-- 7.2: Check email queue status
SELECT 
  status,
  COUNT(*) AS count,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS percentage
FROM email_queue
WHERE created_at > now() - interval '7 days'
GROUP BY status
ORDER BY count DESC;

-- Expected: Most should be 'sent', few 'failed', none 'processing' for >1 hour

-- 7.3: Check email logs for SMTP sends
SELECT 
  provider,
  COUNT(*) AS count,
  ROUND(100.0 * COUNT(*) / SUM(COUNT(*)) OVER (), 1) AS percentage,
  MAX(created_at) AS last_sent
FROM email_logs
WHERE created_at > now() - interval '7 days'
GROUP BY provider
ORDER BY count DESC;

-- Expected: Should see custom_smtp sends if configured

-- ============================================================================
-- SECTION 8: Summary Report
-- ============================================================================

WITH checks AS (
  -- Check 1: dm_messages policies
  SELECT 'dm_messages has UPDATE policy' AS check_name,
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'dm_messages' 
        AND cmd = 'UPDATE'
    ) THEN 'PASS' ELSE 'FAIL' END AS status
  
  UNION ALL
  
  -- Check 2: dm_messages DELETE policy
  SELECT 'dm_messages has DELETE policy',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'dm_messages' 
        AND cmd = 'DELETE'
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 3: notifications user-specific
  SELECT 'notifications has user-specific SELECT',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'notifications' 
        AND cmd = 'SELECT' AND qual LIKE '%user_id%'
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 4: news admin-only writes
  SELECT 'news has admin-only INSERT',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'news' 
        AND cmd = 'INSERT' AND with_check LIKE '%is_platform_admin%'
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 5: messages conversation isolation
  SELECT 'messages has conversation isolation',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'messages' 
        AND cmd = 'SELECT' AND qual LIKE '%conversation%'
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 6: notification_preferences policies
  SELECT 'notification_preferences has SELECT policy',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'notification_preferences' 
        AND cmd = 'SELECT'
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 7: news_comments WITH CHECK
  SELECT 'news_comments UPDATE has WITH CHECK',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'news_comments' 
        AND cmd = 'UPDATE' AND with_check IS NOT NULL
    ) THEN 'PASS' ELSE 'FAIL' END
  
  UNION ALL
  
  -- Check 8: news_views user INSERT
  SELECT 'news_views has user INSERT policy',
    CASE WHEN EXISTS (
      SELECT 1 FROM pg_policies 
      WHERE schemaname = 'public' AND tablename = 'news_views' 
        AND cmd = 'INSERT' AND with_check LIKE '%user_id%'
    ) THEN 'PASS' ELSE 'FAIL' END
)
SELECT 
  check_name,
  status,
  CASE WHEN status = 'PASS' THEN '✓' ELSE '✗' END AS result
FROM checks
ORDER BY status DESC, check_name;

-- ============================================================================
-- SECTION 9: Performance Check
-- ============================================================================

-- Check for missing indexes on foreign keys (RLS uses JOINs)
SELECT 
  'Missing FK indexes' AS check_name,
  COUNT(*)::int AS count,
  CASE WHEN COUNT(*) = 0 THEN 'PASS ✓' ELSE 'FAIL ✗' END AS status
FROM pg_constraint c
WHERE c.contype = 'f'
  AND c.connamespace = 'public'::regnamespace
  AND NOT EXISTS (
    SELECT 1 FROM pg_index i
    WHERE i.indrelid = c.conrelid
      AND i.indisvalid
      AND array_to_string(i.indkey, ',') = array_to_string(c.conkey, ',')
      AND i.indpred IS NULL
  );

-- Expected: count = 0, status = PASS

-- ============================================================================
-- FINAL SUMMARY
-- ============================================================================

SELECT 
  'Audit Verification Complete' AS status,
  NOW() AS timestamp,
  'Review all checks above for PASS/FAIL status' AS action;

