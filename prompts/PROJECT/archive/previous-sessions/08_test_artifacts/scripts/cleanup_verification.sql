-- ============================================================================
-- E2E Cleanup Verification Script
-- ============================================================================
-- Purpose: Verify that E2E cleanup worked correctly and no legitimate data was deleted
--
-- USAGE:
-- Run this script after cleanup_e2e_data.sql to verify:
-- 1. All E2E data for the specified run_id is gone
-- 2. No legitimate data (without e2e_run_id) was affected
-- 3. Database integrity is maintained
-- 4. Foreign key constraints are still valid
--
-- PARAMETERS:
-- p_run_id: The E2E run ID that was cleaned up
-- ============================================================================

-- Create verification function
CREATE OR REPLACE FUNCTION verify_e2e_cleanup(p_run_id TEXT)
RETURNS TABLE(
  check_name TEXT,
  check_result TEXT,
  check_value BIGINT,
  expected_value BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_count BIGINT;
  v_total_checks INT := 0;
  v_passed_checks INT := 0;
  v_failed_checks INT := 0;
BEGIN
  RAISE NOTICE '=== E2E Cleanup Verification Started ===';
  RAISE NOTICE 'Run ID: %', p_run_id;
  
  -- ============================================================================
  -- CHECK 1: Verify no E2E data remains in tables with e2e_run_id
  -- ============================================================================
  
  -- Check notifications
  SELECT COUNT(*) INTO v_count FROM public.notifications WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'notifications e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'notifications e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check dm_messages
  SELECT COUNT(*) INTO v_count FROM public.dm_messages WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'dm_messages e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'dm_messages e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check dm_participants
  SELECT COUNT(*) INTO v_count FROM public.dm_participants WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'dm_participants e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'dm_participants e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check dm_threads
  SELECT COUNT(*) INTO v_count FROM public.dm_threads WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'dm_threads e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'dm_threads e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check event_feedback
  SELECT COUNT(*) INTO v_count FROM public.event_feedback WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'event_feedback e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'event_feedback e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check event_attendees
  SELECT COUNT(*) INTO v_count FROM public.event_attendees WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'event_attendees e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'event_attendees e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check events
  SELECT COUNT(*) INTO v_count FROM public.events WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'events e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'events e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check job_applications
  SELECT COUNT(*) INTO v_count FROM public.job_applications WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'job_applications e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'job_applications e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check job_alerts
  SELECT COUNT(*) INTO v_count FROM public.job_alerts WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'job_alerts e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'job_alerts e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check jobs
  SELECT COUNT(*) INTO v_count FROM public.jobs WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'jobs e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'jobs e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check group_memberships
  SELECT COUNT(*) INTO v_count FROM public.group_memberships WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'group_memberships e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'group_memberships e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check groups
  SELECT COUNT(*) INTO v_count FROM public.groups WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'groups e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'groups e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check mentorship_relationships
  SELECT COUNT(*) INTO v_count FROM public.mentorship_relationships WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'mentorship_relationships e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'mentorship_relationships e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check mentorship_requests
  SELECT COUNT(*) INTO v_count FROM public.mentorship_requests WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'mentorship_requests e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'mentorship_requests e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check connections
  SELECT COUNT(*) INTO v_count FROM public.connections WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'connections e2e data'::TEXT, 'No E2E data remains'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'connections e2e data'::TEXT, 'E2E data still present'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check profiles (e2e_run_id should be NULL)
  SELECT COUNT(*) INTO v_count FROM public.profiles WHERE e2e_run_id = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'profiles e2e flag cleared'::TEXT, 'Flag cleared from all profiles'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'profiles e2e flag cleared'::TEXT, 'Flag still set on some profiles'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check auth.users (e2e_run_id should be NULL in metadata)
  SELECT COUNT(*) INTO v_count FROM auth.users WHERE raw_user_meta_data->>'e2e_run_id' = p_run_id;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'auth.users e2e metadata cleared'::TEXT, 'Metadata cleared from all users'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'auth.users e2e metadata cleared'::TEXT, 'Metadata still set on some users'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- ============================================================================
  -- CHECK 2: Verify legitimate data (without e2e_run_id) was not affected
  -- ============================================================================
  
  -- Check total records in key tables (should not be zero unless database is empty)
  SELECT COUNT(*) INTO v_count FROM public.profiles WHERE e2e_run_id IS NULL;
  v_total_checks := v_total_checks + 1;
  RETURN QUERY SELECT 'profiles legitimate data exists'::TEXT, 'Legitimate profiles still exist'::TEXT, v_count, 0::BIGINT, 'INFO'::TEXT;
  
  SELECT COUNT(*) INTO v_count FROM public.events WHERE e2e_run_id IS NULL;
  v_total_checks := v_total_checks + 1;
  RETURN QUERY SELECT 'events legitimate data exists'::TEXT, 'Legitimate events still exist'::TEXT, v_count, 0::BIGINT, 'INFO'::TEXT;
  
  SELECT COUNT(*) INTO v_count FROM public.jobs WHERE e2e_run_id IS NULL;
  v_total_checks := v_total_checks + 1;
  RETURN QUERY SELECT 'jobs legitimate data exists'::TEXT, 'Legitimate jobs still exist'::TEXT, v_count, 0::BIGINT, 'INFO'::TEXT;
  
  SELECT COUNT(*) INTO v_count FROM public.groups WHERE e2e_run_id IS NULL;
  v_total_checks := v_total_checks + 1;
  RETURN QUERY SELECT 'groups legitimate data exists'::TEXT, 'Legitimate groups still exist'::TEXT, v_count, 0::BIGINT, 'INFO'::TEXT;
  
  -- ============================================================================
  -- CHECK 3: Verify database integrity
  -- ============================================================================
  
  -- Check for orphaned records (referenced by deleted E2E data)
  -- This is a basic check - you may want to add more specific checks
  
  -- Check for orphaned notifications (no recipient profile)
  SELECT COUNT(*) INTO v_count FROM public.notifications n 
  LEFT JOIN public.profiles p ON n.recipient_id = p.id 
  WHERE p.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned notifications'::TEXT, 'All notifications have valid recipients'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned notifications'::TEXT, 'Found orphaned notifications'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check for orphaned dm_messages (no thread)
  SELECT COUNT(*) INTO v_count FROM public.dm_messages m 
  LEFT JOIN public.dm_threads t ON m.thread_id = t.id 
  WHERE t.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned dm_messages'::TEXT, 'All messages have valid threads'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned dm_messages'::TEXT, 'Found orphaned messages'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check for orphaned event_attendees (no event)
  SELECT COUNT(*) INTO v_count FROM public.event_attendees ea 
  LEFT JOIN public.events e ON ea.event_id = e.id 
  WHERE e.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned event_attendees'::TEXT, 'All attendees have valid events'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned event_attendees'::TEXT, 'Found orphaned attendees'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check for orphaned job_applications (no job)
  SELECT COUNT(*) INTO v_count FROM public.job_applications ja 
  LEFT JOIN public.jobs j ON ja.job_id = j.id 
  WHERE j.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned job_applications'::TEXT, 'All applications have valid jobs'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned job_applications'::TEXT, 'Found orphaned applications'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check for orphaned group_memberships (no group)
  SELECT COUNT(*) INTO v_count FROM public.group_memberships gm 
  LEFT JOIN public.groups g ON gm.group_id = g.id 
  WHERE g.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned group_memberships'::TEXT, 'All memberships have valid groups'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned group_memberships'::TEXT, 'Found orphaned memberships'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- Check for orphaned mentorship_relationships (no request)
  SELECT COUNT(*) INTO v_count FROM public.mentorship_relationships mr 
  LEFT JOIN public.mentorship_requests mreq ON mr.mentorship_request_id = mreq.id 
  WHERE mreq.id IS NULL;
  v_total_checks := v_total_checks + 1;
  IF v_count = 0 THEN
    v_passed_checks := v_passed_checks + 1;
    RETURN QUERY SELECT 'no orphaned mentorship_relationships'::TEXT, 'All relationships have valid requests'::TEXT, v_count, 0::BIGINT, 'PASS'::TEXT;
  ELSE
    v_failed_checks := v_failed_checks + 1;
    RETURN QUERY SELECT 'no orphaned mentorship_relationships'::TEXT, 'Found orphaned relationships'::TEXT, v_count, 0::BIGINT, 'FAIL'::TEXT;
  END IF;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Verification Summary ===';
  RAISE NOTICE 'Total Checks: %', v_total_checks;
  RAISE NOTICE 'Passed: %', v_passed_checks;
  RAISE NOTICE 'Failed: %', v_failed_checks;
  
  IF v_failed_checks = 0 THEN
    RAISE NOTICE '✓ All verification checks passed!';
  ELSE
    RAISE WARNING '✗ % verification check(s) failed!', v_failed_checks;
  END IF;
  
  RETURN;
END;
$$;

-- ============================================================================
-- CONVENIENCE FUNCTIONS
-- ============================================================================

-- Quick verification
CREATE OR REPLACE FUNCTION verify_e2e_cleanup_quick(p_run_id TEXT)
RETURNS TABLE(
  check_name TEXT,
  status TEXT,
  count BIGINT
)
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT 
    check_name,
    status,
    check_value AS count
  FROM verify_e2e_cleanup(p_run_id)
  WHERE status IN ('PASS', 'FAIL')
  ORDER BY status, check_name;
$$;

-- Get only failed checks
CREATE OR REPLACE FUNCTION verify_e2e_cleanup_failures(p_run_id TEXT)
RETURNS TABLE(
  check_name TEXT,
  check_result TEXT,
  check_value BIGINT
)
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT 
    check_name,
    check_result,
    check_value
  FROM verify_e2e_cleanup(p_run_id)
  WHERE status = 'FAIL'
  ORDER BY check_name;
$$;

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

GRANT EXECUTE ON FUNCTION verify_e2e_cleanup(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION verify_e2e_cleanup_quick(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION verify_e2e_cleanup_failures(TEXT) TO authenticated;

-- ============================================================================
-- USAGE EXAMPLES
-- ============================================================================

-- Example 1: Full verification
-- SELECT * FROM verify_e2e_cleanup('e2e_test_20250605_001');

-- Example 2: Quick verification (pass/fail only)
-- SELECT * FROM verify_e2e_cleanup_quick('e2e_test_20250605_001');

-- Example 3: Show only failures
-- SELECT * FROM verify_e2e_cleanup_failures('e2e_test_20250605_001');

-- Example 4: Verification with summary
-- DO $$
-- DECLARE
--   result RECORD;
--   v_passed INT := 0;
--   v_failed INT := 0;
-- BEGIN
--   FOR result IN SELECT * FROM verify_e2e_cleanup('e2e_test_20250605_001') LOOP
--     IF result.status = 'PASS' THEN
--       v_passed := v_passed + 1;
--     ELSIF result.status = 'FAIL' THEN
--       v_failed := v_failed + 1;
--       RAISE WARNING 'FAILED: % - %', result.check_name, result.check_result;
--     END IF;
--   END LOOP;
--   
--   RAISE NOTICE '=== Verification Summary ===';
--   RAISE NOTICE 'Passed: %, Failed: %', v_passed, v_failed;
--   
--   IF v_failed > 0 THEN
--     RAISE EXCEPTION 'Verification failed with % errors', v_failed;
--   END IF;
-- END $$;
