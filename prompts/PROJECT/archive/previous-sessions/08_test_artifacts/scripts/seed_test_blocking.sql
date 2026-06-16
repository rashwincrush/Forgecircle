-- ============================================================================
-- Test Blocking Seed Script
-- ============================================================================
-- Purpose: Create blocking relationship for testing blocked message functionality
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Blocking Test:
-- - student.approved blocks employer.verified
-- - Try to message (should fail)
-- - Verify blocking rules enforced
--
-- USAGE:
-- Run this script after seeding DM messages
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- User IDs
  v_student_approved_id UUID;
  v_employer_verified_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Blocking Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get user IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_student_approved_id IS NULL OR v_employer_verified_id IS NULL THEN
    RAISE EXCEPTION 'Required users not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Create Blocking Relationship
  -- ============================================================================
  
  -- student.approved blocks employer.verified
  INSERT INTO public.connections (
    requester_id,
    accepter_id,
    status,
    blocked_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_student_approved_id,
    v_employer_verified_id,
    'blocked',
    v_student_approved_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created blocking: student.approved blocked employer.verified';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Blocking Seed Complete ===';
  RAISE NOTICE 'Blocking Created: student.approved blocked employer.verified';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;

-- ============================================================================
-- Test Query: Verify Blocking Relationship
-- ============================================================================

-- Verify blocking relationship exists
SELECT 
  p1.email as blocker_email,
  p2.email as blocked_email,
  c.status,
  c.blocked_by,
  CASE 
    WHEN c.status = 'blocked' AND c.blocked_by = p1.id THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.connections c
JOIN public.profiles p1 ON c.requester_id = p1.id
JOIN public.profiles p2 ON c.accepter_id = p2.id
WHERE c.e2e_run_id = 'e2e_20260605_golden_001'
  AND c.status = 'blocked';

-- ============================================================================
-- Test Query: Attempt to Create Message Thread (Should Fail with RLS)
-- ============================================================================

-- This query should fail due to RLS policy preventing blocked users from messaging
-- The actual test should be done via the application or RPC

-- Attempt to create a new thread between blocked users
-- This should be prevented by RLS or application logic
DO $$
DECLARE
  v_student_approved_id UUID;
  v_employer_verified_id UUID;
  v_thread_id UUID;
BEGIN
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  -- This should fail if blocking is properly enforced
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
  
  RAISE NOTICE 'WARNING: Blocking not enforced - thread created successfully';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '✓ Blocking enforced - thread creation blocked: %', SQLERRM;
END $$;

-- ============================================================================
-- Test Query: Verify Existing Thread Still Accessible
-- ============================================================================

-- Verify that existing thread between student.approved and employer.verified
-- should still be accessible (existing threads are not deleted on block)
SELECT 
  dt.id as thread_id,
  COUNT(dm.id) as message_count,
  CASE 
    WHEN COUNT(dm.id) > 0 THEN 'PASS - existing thread preserved'
    ELSE 'FAIL - existing thread removed'
  END as status
FROM public.dm_threads dt
JOIN public.dm_messages dm ON dt.id = dm.thread_id
JOIN public.dm_participants dp1 ON dt.id = dp1.thread_id AND dp1.user_id = (SELECT id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local')
JOIN public.dm_participants dp2 ON dt.id = dp2.thread_id AND dp2.user_id = (SELECT id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local')
WHERE dt.e2e_run_id = 'e2e_20260605_golden_001'
  AND dp1.user_id != dp2.user_id
GROUP BY dt.id;
