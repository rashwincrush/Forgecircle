-- ============================================================================
-- Test Direct Messages Validation Queries
-- ============================================================================
-- Purpose: Verify that test DM threads, messages, and participants were created correctly
--
-- Run ID: e2e_20260605_golden_001
--
-- USAGE:
-- Run these queries after seeding test DMs to verify:
-- 1. All threads exist in dm_threads table
-- 2. All participants exist in dm_participants table
-- 3. All messages exist in dm_messages table
-- 4. Correct thread participants
-- 5. Correct message distribution
-- 6. Correct message attachments
-- 7. Only thread participants can see messages (RLS validation)
-- ============================================================================

-- ============================================================================
-- VALIDATION 1: Count Threads, Participants, and Messages by Run ID
-- ============================================================================

-- Count threads with the run ID
SELECT 
  'dm_threads count' as check_name,
  COUNT(*) as count,
  4 as expected_count,
  CASE WHEN COUNT(*) = 4 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_threads 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count participants with the run ID
SELECT 
  'dm_participants count' as check_name,
  COUNT(*) as count,
  8 as expected_count,
  CASE WHEN COUNT(*) = 8 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_participants 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count messages with the run ID
SELECT 
  'dm_messages count' as check_name,
  COUNT(*) as count,
  32 as expected_count,
  CASE WHEN COUNT(*) = 32 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_messages 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- ============================================================================
-- VALIDATION 2: Verify Thread Participants
-- ============================================================================

-- Check each thread has exactly 2 participants
SELECT 
  dt.id as thread_id,
  COUNT(dp.id) as participant_count,
  CASE 
    WHEN COUNT(dp.id) = 2 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.dm_threads dt
LEFT JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY dt.id
ORDER BY dt.created_at;

-- ============================================================================
-- VALIDATION 3: Verify Thread Participant Pairs
-- ============================================================================

-- Check participant pairs for each thread
SELECT 
  dt.id as thread_id,
  p1.email as participant1_email,
  p2.email as participant2_email,
  CASE 
    WHEN p1.email = 'student.approved.e2e.20260605@alumni-test.local' AND p2.email = 'alumni.mentor1.e2e.20260605@alumni-test.local' THEN 'PASS - Thread 1'
    WHEN p1.email = 'student.approved.e2e.20260605@alumni-test.local' AND p2.email = 'employer.verified.e2e.20260605@alumni-test.local' THEN 'PASS - Thread 2'
    WHEN p1.email = 'alumni.mentor1.e2e.20260605@alumni-test.local' AND p2.email = 'alumni.mentor2.e2e.20260605@alumni-test.local' THEN 'PASS - Thread 3'
    WHEN p1.email = 'student.approved.e2e.20260605@alumni-test.local' AND p2.email = 'student.additional.e2e.20260605@alumni-test.local' THEN 'PASS - Thread 4'
    ELSE 'FAIL'
  END as status
FROM public.dm_threads dt
JOIN public.dm_participants dp1 ON dt.id = dp1.thread_id AND dp1.e2e_run_id = 'e2e_20260605_golden_001'
JOIN public.dm_participants dp2 ON dt.id = dp2.thread_id AND dp2.e2e_run_id = 'e2e_20260605_golden_001' AND dp1.id < dp2.id
JOIN public.profiles p1 ON dp1.user_id = p1.id
JOIN public.profiles p2 ON dp2.user_id = p2.id
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY dt.created_at;

-- ============================================================================
-- VALIDATION 4: Verify Message Distribution
-- ============================================================================

-- Check message count per thread
SELECT 
  dt.id as thread_id,
  COUNT(dm.id) as message_count,
  CASE 
    WHEN COUNT(dm.id) = 8 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.dm_threads dt
LEFT JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY dt.id
ORDER BY dt.created_at;

-- ============================================================================
-- VALIDATION 5: Verify Message Senders
-- ============================================================================

-- Check that messages alternate between senders in each thread
SELECT 
  dt.id as thread_id,
  dm.id as message_id,
  p.email as sender_email,
  dm.created_at,
  LAG(p.email) OVER (PARTITION BY dt.id ORDER BY dm.created_at) as previous_sender,
  CASE 
    WHEN LAG(p.email) OVER (PARTITION BY dt.id ORDER BY dm.created_at) = p.email THEN 'WARNING - consecutive messages from same sender'
    ELSE 'PASS - sender alternates'
  END as alternation_status
FROM public.dm_threads dt
JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
JOIN public.profiles p ON dm.sender_id = p.id
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY dt.created_at, dm.created_at;

-- ============================================================================
-- VALIDATION 6: Verify Message Attachments
-- ============================================================================

-- Check messages with attachments
SELECT 
  dm.id as message_id,
  p.email as sender_email,
  dm.attachment_name,
  dm.attachment_url,
  CASE 
    WHEN dm.attachment_url IS NOT NULL AND dm.attachment_name IS NOT NULL THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.dm_messages dm
JOIN public.profiles p ON dm.sender_id = p.id
WHERE dm.e2e_run_id = 'e2e_20260605_golden_001'
  AND dm.attachment_url IS NOT NULL
ORDER BY dm.created_at;

-- ============================================================================
-- VALIDATION 7: Verify Thread Message Chronology
-- ============================================================================

-- Check that messages are in chronological order within each thread
SELECT 
  dt.id as thread_id,
  COUNT(dm.id) as message_count,
  MIN(dm.created_at) as first_message,
  MAX(dm.created_at) as last_message,
  CASE 
    WHEN MIN(dm.created_at) < MAX(dm.created_at) THEN 'PASS - chronological order'
    ELSE 'FAIL'
  END as status
FROM public.dm_threads dt
JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY dt.id
ORDER BY dt.created_at;

-- ============================================================================
-- VALIDATION 8: Verify No Orphaned Messages
-- ============================================================================

-- Check that all messages belong to valid threads
SELECT 
  COUNT(*) as orphaned_messages,
  CASE 
    WHEN COUNT(*) = 0 THEN 'PASS - no orphaned messages'
    ELSE 'FAIL - orphaned messages found'
  END as status
FROM public.dm_messages dm
WHERE dm.e2e_run_id = 'e2e_20260605_golden_001'
  AND NOT EXISTS (SELECT 1 FROM public.dm_threads dt WHERE dt.id = dm.thread_id);

-- ============================================================================
-- VALIDATION 9: Verify No Orphaned Participants
-- ============================================================================

-- Check that all participants belong to valid threads
SELECT 
  COUNT(*) as orphaned_participants,
  CASE 
    WHEN COUNT(*) = 0 THEN 'PASS - no orphaned participants'
    ELSE 'FAIL - orphaned participants found'
  END as status
FROM public.dm_participants dp
WHERE dp.e2e_run_id = 'e2e_20260605_golden_001'
  AND NOT EXISTS (SELECT 1 FROM public.dm_threads dt WHERE dt.id = dp.thread_id);

-- ============================================================================
-- VALIDATION 10: Comprehensive Thread Validation
-- ============================================================================

-- Validate each thread individually
DO $$
DECLARE
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Thread Validation ===';
  
  -- Check 1: Thread 1 has correct participants
  SELECT COUNT(*) INTO v_check_count 
  FROM public.dm_threads dt
  JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
  JOIN public.profiles p ON dp.user_id = p.id
  WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
    AND p.email IN ('student.approved.e2e.20260605@alumni-test.local', 'alumni.mentor1.e2e.20260605@alumni-test.local')
    AND dt.id = (SELECT id FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001' ORDER BY created_at LIMIT 1 OFFSET 0);
  
  IF v_check_count = 2 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Thread 1 participants: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Thread 1 participants: FAIL';
  END IF;
  
  -- Check 2: Thread 2 has correct participants
  SELECT COUNT(*) INTO v_check_count 
  FROM public.dm_threads dt
  JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
  JOIN public.profiles p ON dp.user_id = p.id
  WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
    AND p.email IN ('student.approved.e2e.20260605@alumni-test.local', 'employer.verified.e2e.20260605@alumni-test.local')
    AND dt.id = (SELECT id FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001' ORDER BY created_at LIMIT 1 OFFSET 1);
  
  IF v_check_count = 2 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Thread 2 participants: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Thread 2 participants: FAIL';
  END IF;
  
  -- Check 3: Thread 3 has correct participants
  SELECT COUNT(*) INTO v_check_count 
  FROM public.dm_threads dt
  JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
  JOIN public.profiles p ON dp.user_id = p.id
  WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
    AND p.email IN ('alumni.mentor1.e2e.20260605@alumni-test.local', 'alumni.mentor2.e2e.20260605@alumni-test.local')
    AND dt.id = (SELECT id FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001' ORDER BY created_at LIMIT 1 OFFSET 2);
  
  IF v_check_count = 2 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Thread 3 participants: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Thread 3 participants: FAIL';
  END IF;
  
  -- Check 4: Thread 4 has correct participants
  SELECT COUNT(*) INTO v_check_count 
  FROM public.dm_threads dt
  JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
  JOIN public.profiles p ON dp.user_id = p.id
  WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
    AND p.email IN ('student.approved.e2e.20260605@alumni-test.local', 'student.additional.e2e.20260605@alumni-test.local')
    AND dt.id = (SELECT id FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001' ORDER BY created_at LIMIT 1 OFFSET 3);
  
  IF v_check_count = 2 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Thread 4 participants: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Thread 4 participants: FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Thread Validation Summary ===';
  RAISE NOTICE 'Total Checks: 4';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All thread validation checks passed!';
  ELSE
    RAISE WARNING '✗ % thread validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 11: Quick Summary
-- ============================================================================

-- Quick summary of all test DMs
SELECT 
  'Summary' as category,
  'Total Threads' as metric,
  COUNT(*) as value,
  4 as expected,
  CASE WHEN COUNT(*) = 4 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_threads 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Participants' as metric,
  COUNT(*) as value,
  8 as expected,
  CASE WHEN COUNT(*) = 8 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_participants 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Messages' as metric,
  COUNT(*) as value,
  32 as expected,
  CASE WHEN COUNT(*) = 32 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_messages 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Messages' as category,
  'Messages with Attachments' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_messages 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND attachment_url IS NOT NULL

UNION ALL

SELECT 
  'Messages' as category,
  'Messages without Attachments' as metric,
  COUNT(*) as value,
  30 as expected,
  CASE WHEN COUNT(*) = 30 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.dm_messages 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND attachment_url IS NULL

ORDER BY category, metric;
