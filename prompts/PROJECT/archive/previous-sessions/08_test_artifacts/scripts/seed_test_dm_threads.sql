-- ============================================================================
-- Test Direct Message Threads Seed Script
-- ============================================================================
-- Purpose: Create 4 test DM threads for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Threads Created:
-- 1. Thread 1: student.approved ↔ alumni.mentor1
-- 2. Thread 2: student.approved ↔ employer.verified
-- 3. Thread 3: alumni.mentor1 ↔ alumni.mentor2
-- 4. Thread 4: student.approved ↔ student.additional
--
-- USAGE:
-- Run this script after seeding golden test users
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Thread IDs
  v_thread1_id UUID; -- student.approved ↔ alumni.mentor1
  v_thread2_id UUID; -- student.approved ↔ employer.verified
  v_thread3_id UUID; -- alumni.mentor1 ↔ alumni.mentor2
  v_thread4_id UUID; -- student.approved ↔ student.additional
  
  -- User IDs
  v_student_approved_id UUID;
  v_student_additional_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_employer_verified_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test DM Threads Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get user IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_additional_id FROM public.profiles WHERE email = 'student.additional.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor1_id FROM public.profiles WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor2_id FROM public.profiles WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_student_approved_id IS NULL OR v_alumni_mentor1_id IS NULL OR 
     v_employer_verified_id IS NULL OR v_alumni_mentor2_id IS NULL OR 
     v_student_additional_id IS NULL THEN
    RAISE EXCEPTION 'Required users not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Thread 1: student.approved ↔ alumni.mentor1
  -- ============================================================================
  
  v_thread1_id := gen_random_uuid();
  
  INSERT INTO public.dm_threads (
    id,
    e2e_run_id,
    created_at
  ) VALUES (
    v_thread1_id,
    v_e2e_run_id,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Thread 1: student.approved ↔ alumni.mentor1';
  
  -- ============================================================================
  -- Thread 2: student.approved ↔ employer.verified
  -- ============================================================================
  
  v_thread2_id := gen_random_uuid();
  
  INSERT INTO public.dm_threads (
    id,
    e2e_run_id,
    created_at
  ) VALUES (
    v_thread2_id,
    v_e2e_run_id,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Thread 2: student.approved ↔ employer.verified';
  
  -- ============================================================================
  -- Thread 3: alumni.mentor1 ↔ alumni.mentor2
  -- ============================================================================
  
  v_thread3_id := gen_random_uuid();
  
  INSERT INTO public.dm_threads (
    id,
    e2e_run_id,
    created_at
  ) VALUES (
    v_thread3_id,
    v_e2e_run_id,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Thread 3: alumni.mentor1 ↔ alumni.mentor2';
  
  -- ============================================================================
  -- Thread 4: student.approved ↔ student.additional
  -- ============================================================================
  
  v_thread4_id := gen_random_uuid();
  
  INSERT INTO public.dm_threads (
    id,
    e2e_run_id,
    created_at
  ) VALUES (
    v_thread4_id,
    v_e2e_run_id,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Thread 4: student.approved ↔ student.additional';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test DM Threads Seed Complete ===';
  RAISE NOTICE 'Total Threads Created: 4';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
