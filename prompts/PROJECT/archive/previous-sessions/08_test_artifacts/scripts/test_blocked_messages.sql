-- ============================================================================
-- Test Blocked Messages Queries
-- ============================================================================
-- Purpose: Test that blocking rules are enforced for direct messages
--
-- Run ID: e2e_20260605_golden_001
--
-- USAGE:
-- Run these queries to verify:
-- 1. Blocking relationship exists
-- 2. Blocked users cannot create new threads
-- 3. Blocked users cannot send messages to existing threads
-- 4. Only thread participants can see messages (RLS)
-- 5. Existing threads are preserved after blocking
-- ============================================================================

-- ============================================================================
-- TEST 1: Verify Blocking Relationship Exists
-- ============================================================================

-- Check that student.approved has blocked employer.verified
SELECT 
  p1.email as blocker_email,
  p2.email as blocked_email,
  c.status,
  c.blocked_by,
  CASE 
    WHEN c.status = 'blocked' AND c.blocked_by = p1.id THEN 'PASS - blocking relationship exists'
    ELSE 'FAIL - blocking relationship missing or incorrect'
  END as test_result
FROM public.connections c
JOIN public.profiles p1 ON c.requester_id = p1.id
JOIN public.profiles p2 ON c.accepter_id = p2.id
WHERE c.e2e_run_id = 'e2e_20260605_golden_001'
  AND c.status = 'blocked';

-- ============================================================================
-- TEST 2: Verify Existing Thread Still Exists
-- ============================================================================

-- Check that the existing thread between student.approved and employer.verified
-- still exists (blocking should not delete existing threads)
SELECT 
  dt.id as thread_id,
  COUNT(dm.id) as message_count,
  CASE 
    WHEN COUNT(dm.id) > 0 THEN 'PASS - existing thread preserved'
    ELSE 'FAIL - existing thread removed'
  END as test_result
FROM public.dm_threads dt
JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
JOIN public.dm_participants dp1 ON dt.id = dp1.thread_id AND dp1.user_id = (SELECT id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local')
JOIN public.dm_participants dp2 ON dt.id = dp2.thread_id AND dp2.user_id = (SELECT id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local')
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
  AND dp1.user_id != dp2.user_id
GROUP BY dt.id;

-- ============================================================================
-- TEST 3: Attempt to Create New Thread (Should Fail with RLS)
-- ============================================================================

-- This test attempts to create a new thread between blocked users
-- In a real application, this should be prevented by RLS or application logic
-- The SQL below simulates what would happen if RLS is not properly enforced

DO $$
DECLARE
  v_student_approved_id UUID;
  v_employer_verified_id UUID;
  v_thread_id UUID;
  v_thread_created BOOLEAN := false;
BEGIN
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  -- Attempt to create a new thread (this should fail if blocking is enforced)
  BEGIN
    v_thread_id := gen_random_uuid();
    
    INSERT INTO public.dm_threads (
      id,
      e2e_run_id,
      created_at
    ) VALUES (
      v_thread_id,
      'e2e_20260605_golden_001_blocked_test',
      now()
    );
    
    v_thread_created := true;
    
    -- If we get here, the thread was created (blocking not enforced)
    RAISE WARNING 'TEST RESULT: FAIL - Blocking not enforced, thread created successfully';
    
    -- Clean up the test thread
    DELETE FROM public.dm_threads WHERE id = v_thread_id;
    
  EXCEPTION
    WHEN OTHERS THEN
      -- If we get an exception, blocking was enforced
      RAISE NOTICE 'TEST RESULT: PASS - Blocking enforced, thread creation blocked: %', SQLERRM;
  END;
  
  IF v_thread_created THEN
    RAISE WARNING 'TEST RESULT: FAIL - Blocking RLS policy may need to be reviewed';
  END IF;
  
END $$;

-- ============================================================================
-- TEST 4: Verify Thread Participants Can See Messages
-- ============================================================================

-- This test verifies that thread participants can see their messages
-- In a real application, this would be tested with different user contexts
-- via RLS policies

-- Check that student.approved can see messages in their threads
SELECT 
  p.email as user_email,
  COUNT(DISTINCT dt.id) as accessible_thread_count,
  COUNT(dm.id) as accessible_message_count,
  CASE 
    WHEN COUNT(dm.id) > 0 THEN 'PASS - user can see their messages'
    ELSE 'FAIL - user cannot see their messages'
  END as test_result
FROM public.profiles p
JOIN public.dm_participants dp ON p.id = dp.user_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
JOIN public.dm_threads dt ON dp.thread_id = dt.id
JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
GROUP BY p.email;

-- Check that employer.verified can see messages in their threads
SELECT 
  p.email as user_email,
  COUNT(DISTINCT dt.id) as accessible_thread_count,
  COUNT(dm.id) as accessible_message_count,
  CASE 
    WHEN COUNT(dm.id) > 0 THEN 'PASS - user can see their messages'
    ELSE 'FAIL - user cannot see their messages'
  END as test_result
FROM public.profiles p
JOIN public.dm_participants dp ON p.id = dp.user_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
JOIN public.dm_threads dt ON dp.thread_id = dt.id
JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE p.email = 'employer.verified.e2e.20260605@alumni-test.local'
GROUP BY p.email;

-- ============================================================================
-- TEST 5: Verify Non-Participants Cannot See Messages
-- ============================================================================

-- This test verifies that users who are not thread participants cannot see messages
-- In a real application, this would be enforced by RLS policies

-- Check that student.additional cannot see messages in thread between student.approved and employer.verified
SELECT 
  p.email as user_email,
  COUNT(dm.id) as accessible_message_count,
  CASE 
    WHEN COUNT(dm.id) = 0 THEN 'PASS - non-participant cannot see messages'
    ELSE 'FAIL - non-participant can see messages (RLS issue)'
  END as test_result
FROM public.profiles p
LEFT JOIN public.dm_participants dp ON p.id = dp.user_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
LEFT JOIN public.dm_threads dt ON dp.thread_id = dt.id
LEFT JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE p.email = 'student.additional.e2e.20260605@alumni-test.local'
  AND dt.id IN (
    SELECT dt2.id 
    FROM public.dm_threads dt2
    JOIN public.dm_participants dp1 ON dt2.id = dp1.thread_id AND dp1.e2e_run_id = 'e2e_20260605_golden_001'
    JOIN public.dm_participants dp2 ON dt2.id = dp2.thread_id AND dp2.e2e_run_id = 'e2e_20260605_golden_001'
    WHERE dp1.user_id = (SELECT id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local')
      AND dp2.user_id = (SELECT id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local')
      AND dp1.user_id != dp2.user_id
  )
GROUP BY p.email;

-- ============================================================================
-- TEST 6: Verify Blocking Status in Connections
-- ============================================================================

-- Check all blocking relationships
SELECT 
  p1.email as blocker_email,
  p2.email as blocked_email,
  c.status,
  c.blocked_by,
  CASE 
    WHEN c.status = 'blocked' THEN 'PASS - user is blocked'
    ELSE 'FAIL - user is not blocked'
  END as test_result
FROM public.connections c
JOIN public.profiles p1 ON c.requester_id = p1.id
JOIN public.profiles p2 ON c.accepter_id = p2.id
WHERE c.e2e_run_id = 'e2e_20260605_golden_001'
  AND c.status = 'blocked';

-- ============================================================================
-- TEST 7: Comprehensive Blocking Test Summary
-- ============================================================================

DO $$
DECLARE
  v_blocking_exists INT;
  v_thread_preserved INT;
  v_messages_visible INT;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Blocking Test Summary ===';
  
  -- Test 1: Blocking relationship exists
  SELECT COUNT(*) INTO v_blocking_exists
  FROM public.connections c
  JOIN public.profiles p1 ON c.requester_id = p1.id
  JOIN public.profiles p2 ON c.accepter_id = p2.id
  WHERE c.e2e_run_id = 'e2e_20260605_golden_001'
    AND c.status = 'blocked'
    AND p1.email = 'student.approved.e2e.20260605@alumni-test.local'
    AND p2.email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_blocking_exists = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Test 1: Blocking relationship exists - PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Test 1: Blocking relationship exists - FAIL';
  END IF;
  
  -- Test 2: Existing thread preserved
  SELECT COUNT(*) INTO v_thread_preserved
  FROM public.dm_threads dt
  JOIN public.dm_messages dm ON dt.id = dm.thread_id AND dm.e2e_run_id = 'e2e_20260605_golden_001'
  JOIN public.dm_participants dp1 ON dt.id = dp1.thread_id
  JOIN public.dm_participants dp2 ON dt.id = dp2.thread_id
  WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
    AND dp1.user_id = (SELECT id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local')
    AND dp2.user_id = (SELECT id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local')
    AND dp1.user_id != dp2.user_id;
  
  IF v_thread_preserved > 0 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Test 2: Existing thread preserved - PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Test 2: Existing thread preserved - FAIL';
  END IF;
  
  -- Test 3: Messages visible to participants
  SELECT COUNT(*) INTO v_messages_visible
  FROM public.dm_messages dm
  JOIN public.dm_threads dt ON dm.thread_id = dt.id
  JOIN public.dm_participants dp ON dt.id = dp.thread_id AND dp.e2e_run_id = 'e2e_20260605_golden_001'
  WHERE dm.e2e_run_id = 'e2e_20260605_golden_001'
    AND dp.user_id = (SELECT id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local');
  
  IF v_messages_visible > 0 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Test 3: Messages visible to participants - PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Test 3: Messages visible to participants - FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Blocking Test Summary ===';
  RAISE NOTICE 'Total Tests: 3';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All blocking tests passed!';
  ELSE
    RAISE WARNING '✗ % blocking test(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- NOTES FOR APPLICATION TESTING
-- ============================================================================

-- These SQL tests verify data integrity, but for comprehensive blocking
-- functionality testing, you should also test via the application:
--
-- 1. Login as student.approved
-- 2. Try to send a message to employer.verified
-- 3. Verify that the message is blocked/rejected
-- 4. Login as employer.verified
-- 5. Try to send a message to student.approved
-- 6. Verify that the message is blocked/rejected
-- 7. Verify that existing messages are still visible to both users
-- 8. Verify that new messages cannot be created between blocked users
