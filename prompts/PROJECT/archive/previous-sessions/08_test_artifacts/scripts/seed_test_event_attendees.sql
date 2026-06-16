-- ============================================================================
-- Test Event Attendees Seed Script
-- ============================================================================
-- Purpose: Create 15+ event attendees for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Attendees Created:
-- - Multiple students RSVP to events
-- - Multiple alumni RSVP to events
-- - Track attending: true/false
--
-- USAGE:
-- Run this script after seeding test events
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Event IDs
  v_event1_id UUID; -- Alumni Networking Dinner
  v_event2_id UUID; -- Tech Talk: AI/ML
  v_event3_id UUID; -- Career Fair
  
  -- User IDs
  v_student_approved_id UUID;
  v_student_additional_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_employer_verified_id UUID;
  v_employer_unverified_id UUID;
  
  -- Attendee IDs
  v_attendee_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Event Attendees Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get event IDs
  SELECT id INTO v_event1_id FROM public.events WHERE title = 'Alumni Networking Dinner' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_event2_id FROM public.events WHERE title = 'Tech Talk: AI/ML' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_event3_id FROM public.events WHERE title = 'Career Fair' AND e2e_run_id = v_e2e_run_id;
  
  -- Get user IDs
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_additional_id FROM public.profiles WHERE email = 'student.additional.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor1_id FROM public.profiles WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor2_id FROM public.profiles WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_unverified_id FROM public.profiles WHERE email = 'employer.unverified.e2e.20260605@alumni-test.local';
  
  IF v_event1_id IS NULL OR v_event2_id IS NULL OR v_event3_id IS NULL THEN
    RAISE EXCEPTION 'Required events not found. Please run seed_test_events.sql first.';
  END IF;
  
  -- ============================================================================
  -- Event 1: Alumni Networking Dinner (6 attendees)
  -- ============================================================================
  
  -- student.approved - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_student_approved_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.approved -> Networking Dinner (attending)';
  
  -- student.additional - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_student_additional_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.additional -> Networking Dinner (attending)';
  
  -- alumni.mentor1 - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_alumni_mentor1_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: alumni.mentor1 -> Networking Dinner (attending)';
  
  -- alumni.mentor2 - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_alumni_mentor2_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: alumni.mentor2 -> Networking Dinner (attending)';
  
  -- employer.verified - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_employer_verified_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: employer.verified -> Networking Dinner (attending)';
  
  -- employer.unverified - not attending (RSVPed but declined)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event1_id,
    v_employer_unverified_id,
    false,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: employer.unverified -> Networking Dinner (not attending)';
  
  -- ============================================================================
  -- Event 2: Tech Talk: AI/ML (5 attendees)
  -- ============================================================================
  
  -- student.approved - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event2_id,
    v_student_approved_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.approved -> Tech Talk (attending)';
  
  -- student.additional - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event2_id,
    v_student_additional_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.additional -> Tech Talk (attending)';
  
  -- alumni.mentor1 - attending (speaker)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event2_id,
    v_alumni_mentor1_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: alumni.mentor1 -> Tech Talk (attending)';
  
  -- alumni.mentor2 - attending (speaker)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event2_id,
    v_alumni_mentor2_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: alumni.mentor2 -> Tech Talk (attending)';
  
  -- employer.verified - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event2_id,
    v_employer_verified_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: employer.verified -> Tech Talk (attending)';
  
  -- ============================================================================
  -- Event 3: Career Fair (5 attendees)
  -- ============================================================================
  
  -- student.approved - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event3_id,
    v_student_approved_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.approved -> Career Fair (attending)';
  
  -- student.additional - attending
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event3_id,
    v_student_additional_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: student.additional -> Career Fair (attending)';
  
  -- alumni.mentor1 - attending (recruiter)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event3_id,
    v_alumni_mentor1_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: alumni.mentor1 -> Career Fair (attending)';
  
  -- employer.verified - attending (recruiter)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event3_id,
    v_employer_verified_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: employer.verified -> Career Fair (attending)';
  
  -- employer.unverified - attending (recruiter)
  v_attendee_id := gen_random_uuid();
  INSERT INTO public.event_attendees (
    id,
    event_id,
    user_id,
    attending,
    rsvped_at,
    e2e_run_id
  ) VALUES (
    v_attendee_id,
    v_event3_id,
    v_employer_unverified_id,
    true,
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added attendee: employer.unverified -> Career Fair (attending)';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Event Attendees Seed Complete ===';
  RAISE NOTICE 'Total Attendees Created: 16';
  RAISE NOTICE 'Event 1 (Networking Dinner): 6 attendees';
  RAISE NOTICE 'Event 2 (Tech Talk): 5 attendees';
  RAISE NOTICE 'Event 3 (Career Fair): 5 attendees';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
