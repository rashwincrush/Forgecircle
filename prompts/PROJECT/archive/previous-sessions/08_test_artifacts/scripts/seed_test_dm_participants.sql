-- ============================================================================
-- Test DM Participants Seed Script
-- ============================================================================
-- Purpose: Create DM participants for test threads
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Participants Created:
-- - Thread 1: student.approved ↔ alumni.mentor1 (2 participants)
-- - Thread 2: student.approved ↔ employer.verified (2 participants)
-- - Thread 3: alumni.mentor1 ↔ alumni.mentor2 (2 participants)
-- - Thread 4: student.approved ↔ student.additional (2 participants)
--
-- USAGE:
-- Run this script after seeding DM threads
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Thread IDs
  v_thread1_id UUID;
  v_thread2_id UUID;
  v_thread3_id UUID;
  v_thread4_id UUID;
  
  -- User IDs
  v_student_approved_id UUID;
  v_student_additional_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_employer_verified_id UUID;
  
  -- Participant ID
  v_participant_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test DM Participants Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get thread IDs
  SELECT id INTO v_thread1_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 0;
  SELECT id INTO v_thread2_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 1;
  SELECT id INTO v_thread3_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 2;
  SELECT id INTO v_thread4_id FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id ORDER BY created_at LIMIT 1 OFFSET 3;
  
  -- Get user IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_additional_id FROM public.profiles WHERE email = 'student.additional.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor1_id FROM public.profiles WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor2_id FROM public.profiles WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_thread1_id IS NULL OR v_thread2_id IS NULL OR v_thread3_id IS NULL OR v_thread4_id IS NULL THEN
    RAISE EXCEPTION 'Required threads not found. Please run seed_test_dm_threads.sql first.';
  END IF;
  
  -- ============================================================================
  -- Thread 1: student.approved ↔ alumni.mentor1
  -- ============================================================================
  
  -- student.approved
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread1_id,
    v_student_approved_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: student.approved -> Thread 1';
  
  -- alumni.mentor1
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread1_id,
    v_alumni_mentor1_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: alumni.mentor1 -> Thread 1';
  
  -- ============================================================================
  -- Thread 2: student.approved ↔ employer.verified
  -- ============================================================================
  
  -- student.approved
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread2_id,
    v_student_approved_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: student.approved -> Thread 2';
  
  -- employer.verified
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread2_id,
    v_employer_verified_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: employer.verified -> Thread 2';
  
  -- ============================================================================
  -- Thread 3: alumni.mentor1 ↔ alumni.mentor2
  -- ============================================================================
  
  -- alumni.mentor1
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread3_id,
    v_alumni_mentor1_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: alumni.mentor1 -> Thread 3';
  
  -- alumni.mentor2
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread3_id,
    v_alumni_mentor2_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: alumni.mentor2 -> Thread 3';
  
  -- ============================================================================
  -- Thread 4: student.approved ↔ student.additional
  -- ============================================================================
  
  -- student.approved
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread4_id,
    v_student_approved_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: student.approved -> Thread 4';
  
  -- student.additional
  v_participant_id := gen_random_uuid();
  INSERT INTO public.dm_participants (
    id,
    thread_id,
    user_id,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_participant_id,
    v_thread4_id,
    v_student_additional_id,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added participant: student.additional -> Thread 4';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test DM Participants Seed Complete ===';
  RAISE NOTICE 'Total Participants Created: 8';
  RAISE NOTICE 'Thread 1: 2 participants';
  RAISE NOTICE 'Thread 2: 2 participants';
  RAISE NOTICE 'Thread 3: 2 participants';
  RAISE NOTICE 'Thread 4: 2 participants';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
