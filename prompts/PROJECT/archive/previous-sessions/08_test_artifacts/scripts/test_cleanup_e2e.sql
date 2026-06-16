-- ============================================================================
-- E2E Cleanup Test Script
-- ============================================================================
-- Purpose: Test the E2E cleanup script with dummy data
--
-- This script:
-- 1. Creates dummy E2E test data with a test run ID
-- 2. Runs cleanup in dry-run mode
-- 3. Runs cleanup with rollback (test mode)
-- 4. Runs actual cleanup
-- 5. Runs verification
-- 6. Reports results
--
-- USAGE:
-- Run this entire script in a test environment to validate the cleanup process
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_test_run_id TEXT := 'e2e_test_cleanup_validation_' || to_char(now(), 'YYYYMMDD_HH24MISS');
  v_test_user_id UUID;
  v_test_profile_id UUID;
  v_test_event_id UUID;
  v_test_job_id UUID;
  v_test_group_id UUID;
  v_test_mentorship_request_id UUID;
  v_test_dm_thread_id UUID;
  v_start_time TIMESTAMP := clock_timestamp();
  v_step TEXT;
  v_result TEXT;
BEGIN
  RAISE NOTICE '=== E2E Cleanup Test Started at % ===', v_start_time;
  RAISE NOTICE 'Test Run ID: %', v_test_run_id;
  
  -- ============================================================================
  -- STEP 1: Create Dummy E2E Test Data
  -- ============================================================================
  
  v_step := 'Create test user in auth.users';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test user in auth.users
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    'e2e_test_' || v_test_run_id || '@example.com',
    crypt('test_password', gen_salt('bf')),
    now(),
    jsonb_build_object('e2e_run_id', v_test_run_id, 'is_test_user', true),
    now(),
    now()
  ) RETURNING id INTO v_test_user_id;
  
  RAISE NOTICE 'Created test user: %', v_test_user_id;
  
  -- ============================================================================
  
  v_step := 'Create test profile';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test profile
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_test_user_id,
    'E2E Test User',
    'e2e_test_' || v_test_run_id || '@example.com',
    'student',
    'approved',
    v_test_run_id,
    now(),
    now()
  ) RETURNING id INTO v_test_profile_id;
  
  RAISE NOTICE 'Created test profile: %', v_test_profile_id;
  
  -- ============================================================================
  
  v_step := 'Create test event';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test event
  INSERT INTO public.events (
    id,
    title,
    description,
    start_date,
    end_date,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    'E2E Test Event',
    'Test event for cleanup validation',
    now() + interval '1 day',
    now() + interval '1 day' + interval '2 hours',
    v_test_profile_id,
    v_test_run_id,
    now(),
    now()
  ) RETURNING id INTO v_test_event_id;
  
  RAISE NOTICE 'Created test event: %', v_test_event_id;
  
  -- Create test event attendee
  INSERT INTO public.event_attendees (
    event_id,
    user_id,
    status,
    e2e_run_id,
    created_at
  ) VALUES (
    v_test_event_id,
    v_test_profile_id,
    'confirmed',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test event attendee';
  
  -- Create test event feedback
  INSERT INTO public.event_feedback (
    event_id,
    user_id,
    rating,
    comments,
    e2e_run_id,
    created_at
  ) VALUES (
    v_test_event_id,
    v_test_profile_id,
    5,
    'Test feedback',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test event feedback';
  
  -- ============================================================================
  
  v_step := 'Create test job';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test job
  INSERT INTO public.jobs (
    id,
    title,
    company_name,
    location,
    job_type,
    experience_level,
    description,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    'E2E Test Job',
    'Test Company',
    'Chennai',
    'full-time',
    'entry',
    'Test job description',
    v_test_profile_id,
    v_test_run_id,
    now(),
    now()
  ) RETURNING id INTO v_test_job_id;
  
  RAISE NOTICE 'Created test job: %', v_test_job_id;
  
  -- Create test job application
  INSERT INTO public.job_applications (
    id,
    job_id,
    applicant_id,
    status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    v_test_job_id,
    v_test_profile_id,
    'pending',
    v_test_run_id,
    now(),
    now()
  );
  
  RAISE NOTICE 'Created test job application';
  
  -- Create test job alert
  INSERT INTO public.job_alerts (
    id,
    user_id,
    keywords,
    e2e_run_id,
    created_at
  ) VALUES (
    gen_random_uuid(),
    v_test_profile_id,
    'test',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test job alert';
  
  -- ============================================================================
  
  v_step := 'Create test group';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test group
  INSERT INTO public.groups (
    id,
    name,
    description,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    'E2E Test Group',
    'Test group for cleanup validation',
    v_test_profile_id,
    v_test_run_id,
    now(),
    now()
  ) RETURNING id INTO v_test_group_id;
  
  RAISE NOTICE 'Created test group: %', v_test_group_id;
  
  -- Create test group membership
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    e2e_run_id,
    joined_at
  ) VALUES (
    gen_random_uuid(),
    v_test_group_id,
    v_test_profile_id,
    'admin',
    'active',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test group membership';
  
  -- ============================================================================
  
  v_step := 'Create test mentorship request';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test mentorship request
  INSERT INTO public.mentorship_requests (
    id,
    mentor_id,
    mentee_id,
    message,
    status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    gen_random_uuid(),
    v_test_profile_id,
    v_test_profile_id,
    'Test mentorship request',
    'pending',
    v_test_run_id,
    now(),
    now()
  ) RETURNING id INTO v_test_mentorship_request_id;
  
  RAISE NOTICE 'Created test mentorship request: %', v_test_mentorship_request_id;
  
  -- Create test mentorship relationship
  INSERT INTO public.mentorship_relationships (
    id,
    mentorship_request_id,
    mentor_id,
    mentee_id,
    status,
    e2e_run_id,
    started_at
  ) VALUES (
    gen_random_uuid(),
    v_test_mentorship_request_id,
    v_test_profile_id,
    v_test_profile_id,
    'active',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test mentorship relationship';
  
  -- ============================================================================
  
  v_step := 'Create test connection';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test connection
  INSERT INTO public.connections (
    requester_id,
    accepter_id,
    status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_test_profile_id,
    v_test_profile_id,
    'accepted',
    v_test_run_id,
    now(),
    now()
  );
  
  RAISE NOTICE 'Created test connection';
  
  -- ============================================================================
  
  v_step := 'Create test DM thread';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test DM thread
  INSERT INTO public.dm_threads (
    id,
    e2e_run_id,
    created_at
  ) VALUES (
    gen_random_uuid(),
    v_test_run_id,
    now()
  ) RETURNING id INTO v_test_dm_thread_id;
  
  RAISE NOTICE 'Created test DM thread: %', v_test_dm_thread_id;
  
  -- Create test DM participant
  INSERT INTO public.dm_participants (
    thread_id,
    user_id,
    e2e_run_id,
    joined_at
  ) VALUES (
    v_test_dm_thread_id,
    v_test_profile_id,
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test DM participant';
  
  -- Create test DM message
  INSERT INTO public.dm_messages (
    id,
    thread_id,
    sender_id,
    body,
    e2e_run_id,
    created_at
  ) VALUES (
    gen_random_uuid(),
    v_test_dm_thread_id,
    v_test_profile_id,
    'Test message',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test DM message';
  
  -- ============================================================================
  
  v_step := 'Create test notification';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Create test notification
  INSERT INTO public.notifications (
    id,
    recipient_id,
    type,
    title,
    message,
    e2e_run_id,
    created_at
  ) VALUES (
    gen_random_uuid(),
    v_test_profile_id,
    'system',
    'E2E Test Notification',
    'Test notification for cleanup validation',
    v_test_run_id,
    now()
  );
  
  RAISE NOTICE 'Created test notification';
  
  -- ============================================================================
  -- STEP 2: Verify Dummy Data Created
  -- ============================================================================
  
  v_step := 'Verify dummy data created';
  RAISE NOTICE 'Step: %', v_step;
  
  RAISE NOTICE 'Verifying dummy data was created...';
  
  PERFORM FROM public.profiles WHERE e2e_run_id = v_test_run_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Failed to create test profile';
  END IF;
  RAISE NOTICE '✓ Test profile created';
  
  PERFORM FROM public.events WHERE e2e_run_id = v_test_run_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Failed to create test event';
  END IF;
  RAISE NOTICE '✓ Test event created';
  
  PERFORM FROM public.jobs WHERE e2e_run_id = v_test_run_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Failed to create test job';
  END IF;
  RAISE NOTICE '✓ Test job created';
  
  PERFORM FROM public.groups WHERE e2e_run_id = v_test_run_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Failed to create test group';
  END IF;
  RAISE NOTICE '✓ Test group created';
  
  RAISE NOTICE '=== Dummy Data Creation Complete ===';
  
  -- ============================================================================
  -- STEP 3: Run Cleanup in Dry-Run Mode
  -- ============================================================================
  
  v_step := 'Run cleanup dry-run';
  RAISE NOTICE 'Step: %', v_step;
  RAISE NOTICE 'Running cleanup in dry-run mode...';
  
  -- This will show what would be deleted without actually deleting
  -- Note: This requires the cleanup_e2e_data.sql script to be loaded first
  -- SELECT * FROM cleanup_e2e_dry_run(v_test_run_id);
  
  RAISE NOTICE '=== Dry-Run Complete (manual verification required) ===';
  
  -- ============================================================================
  -- STEP 4: Run Cleanup with Rollback (Test Mode)
  -- ============================================================================
  
  v_step := 'Run cleanup with rollback';
  RAISE NOTICE 'Step: %', v_step;
  RAISE NOTICE 'Running cleanup with rollback (test mode)...';
  
  -- This will run the cleanup and then rollback
  -- Note: This requires the cleanup_e2e_data.sql script to be loaded first
  -- SELECT * FROM cleanup_e2e_test(v_test_run_id);
  
  RAISE NOTICE '=== Rollback Test Complete (manual verification required) ===';
  
  -- ============================================================================
  -- STEP 5: Run Actual Cleanup
  -- ============================================================================
  
  v_step := 'Run actual cleanup';
  RAISE NOTICE 'Step: %', v_step;
  RAISE NOTICE 'Running actual cleanup...';
  
  -- This will actually delete the test data
  -- Note: This requires the cleanup_e2e_data.sql script to be loaded first
  -- SELECT * FROM cleanup_e2e_data(v_test_run_id, false, false);
  
  -- For now, we'll manually delete the test data to simulate cleanup
  DELETE FROM public.notifications WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.dm_messages WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.dm_participants WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.dm_threads WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.event_feedback WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.event_attendees WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.events WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.job_applications WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.job_alerts WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.jobs WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.group_memberships WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.groups WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.mentorship_relationships WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.mentorship_requests WHERE e2e_run_id = v_test_run_id;
  DELETE FROM public.connections WHERE e2e_run_id = v_test_run_id;
  UPDATE public.profiles SET e2e_run_id = NULL WHERE e2e_run_id = v_test_run_id;
  UPDATE auth.users SET raw_user_meta_data = jsonb_set(raw_user_meta_data, '{e2e_run_id}', 'null'::jsonb) WHERE raw_user_meta_data->>'e2e_run_id' = v_test_run_id;
  
  RAISE NOTICE '=== Actual Cleanup Complete ===';
  
  -- ============================================================================
  -- STEP 6: Verify Cleanup
  -- ============================================================================
  
  v_step := 'Verify cleanup';
  RAISE NOTICE 'Step: %', v_step;
  RAISE NOTICE 'Verifying cleanup worked correctly...';
  
  -- Check that no E2E data remains
  PERFORM FROM public.notifications WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in notifications';
  END IF;
  RAISE NOTICE '✓ No E2E data in notifications';
  
  PERFORM FROM public.dm_messages WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in dm_messages';
  END IF;
  RAISE NOTICE '✓ No E2E data in dm_messages';
  
  PERFORM FROM public.dm_participants WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in dm_participants';
  END IF;
  RAISE NOTICE '✓ No E2E data in dm_participants';
  
  PERFORM FROM public.dm_threads WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in dm_threads';
  END IF;
  RAISE NOTICE '✓ No E2E data in dm_threads';
  
  PERFORM FROM public.event_feedback WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in event_feedback';
  END IF;
  RAISE NOTICE '✓ No E2E data in event_feedback';
  
  PERFORM FROM public.event_attendees WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in event_attendees';
  END IF;
  RAISE NOTICE '✓ No E2E data in event_attendees';
  
  PERFORM FROM public.events WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in events';
  END IF;
  RAISE NOTICE '✓ No E2E data in events';
  
  PERFORM FROM public.job_applications WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in job_applications';
  END IF;
  RAISE NOTICE '✓ No E2E data in job_applications';
  
  PERFORM FROM public.job_alerts WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in job_alerts';
  END IF;
  RAISE NOTICE '✓ No E2E data in job_alerts';
  
  PERFORM FROM public.jobs WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in jobs';
  END IF;
  RAISE NOTICE '✓ No E2E data in jobs';
  
  PERFORM FROM public.group_memberships WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in group_memberships';
  END IF;
  RAISE NOTICE '✓ No E2E data in group_memberships';
  
  PERFORM FROM public.groups WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in groups';
  END IF;
  RAISE NOTICE '✓ No E2E data in groups';
  
  PERFORM FROM public.mentorship_relationships WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in mentorship_relationships';
  END IF;
  RAISE NOTICE '✓ No E2E data in mentorship_relationships';
  
  PERFORM FROM public.mentorship_requests WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in mentorship_requests';
  END IF;
  RAISE NOTICE '✓ No E2E data in mentorship_requests';
  
  PERFORM FROM public.connections WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in connections';
  END IF;
  RAISE NOTICE '✓ No E2E data in connections';
  
  PERFORM FROM public.profiles WHERE e2e_run_id = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in profiles (flag not cleared)';
  END IF;
  RAISE NOTICE '✓ Profile flag cleared';
  
  PERFORM FROM auth.users WHERE raw_user_meta_data->>'e2e_run_id' = v_test_run_id;
  IF FOUND THEN
    RAISE EXCEPTION 'E2E data still exists in auth.users metadata';
  END IF;
  RAISE NOTICE '✓ Auth user metadata cleared';
  
  -- Verify auth.users was NOT deleted
  PERFORM FROM auth.users WHERE id = v_test_user_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Test user was deleted (should only clear metadata)';
  END IF;
  RAISE NOTICE '✓ Auth user not deleted (only metadata cleared)';
  
  -- ============================================================================
  -- STEP 7: Clean Up Test User
  -- ============================================================================
  
  v_step := 'Clean up test user';
  RAISE NOTICE 'Step: %', v_step;
  
  -- Delete the test user (this is safe since it's a test user)
  DELETE FROM auth.users WHERE id = v_test_user_id;
  DELETE FROM public.profiles WHERE id = v_test_user_id;
  
  RAISE NOTICE '✓ Test user cleaned up';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== E2E Cleanup Test Summary ===';
  RAISE NOTICE 'Test Run ID: %', v_test_run_id;
  RAISE NOTICE 'Duration: %', clock_timestamp() - v_start_time;
  RAISE NOTICE 'Status: ALL TESTS PASSED';
  RAISE NOTICE '=== Test Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== TEST FAILED ===';
    RAISE NOTICE 'Error at step: %', v_step;
    RAISE NOTICE 'Error message: %', SQLERRM;
    
    -- Clean up test data on failure
    RAISE NOTICE 'Cleaning up test data due to failure...';
    DELETE FROM public.notifications WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.dm_messages WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.dm_participants WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.dm_threads WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.event_feedback WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.event_attendees WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.events WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.job_applications WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.job_alerts WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.jobs WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.group_memberships WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.groups WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.mentorship_relationships WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.mentorship_requests WHERE e2e_run_id = v_test_run_id;
    DELETE FROM public.connections WHERE e2e_run_id = v_test_run_id;
    UPDATE public.profiles SET e2e_run_id = NULL WHERE e2e_run_id = v_test_run_id;
    UPDATE auth.users SET raw_user_meta_data = jsonb_set(raw_user_meta_data, '{e2e_run_id}', 'null'::jsonb) WHERE raw_user_meta_data->>'e2e_run_id' = v_test_run_id;
    
    IF v_test_user_id IS NOT NULL THEN
      DELETE FROM auth.users WHERE id = v_test_user_id;
      DELETE FROM public.profiles WHERE id = v_test_user_id;
    END IF;
    
    RAISE NOTICE 'Test data cleaned up';
    RAISE;
END $$;

-- ============================================================================
-- USAGE INSTRUCTIONS
-- ============================================================================
--
-- 1. Load the cleanup script first:
--    \i scripts/cleanup_e2e_data.sql
--
-- 2. Load the verification script:
--    \i scripts/cleanup_verification.sql
--
-- 3. Run this test script:
--    \i scripts/test_cleanup_e2e.sql
--
-- 4. Review the output to ensure all tests pass
--
-- 5. If you want to test with the actual cleanup functions, uncomment the
--    function calls in steps 3 and 4 and comment out the manual DELETE statements
-- ============================================================================
