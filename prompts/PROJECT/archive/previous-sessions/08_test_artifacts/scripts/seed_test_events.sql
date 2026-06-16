-- ============================================================================
-- Test Events Seed Script
-- ============================================================================
-- Purpose: Create 3 test events for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Events Created:
-- 1. Alumni Networking Dinner (2026-06-15, venue: Bangalore)
-- 2. Tech Talk: AI/ML (2026-06-20, online)
-- 3. Career Fair (2026-06-25, Bangalore)
--
-- USAGE:
-- Run this script after seeding golden test users
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Event IDs
  v_event1_id UUID;
  v_event2_id UUID;
  v_event3_id UUID;
  
  -- Creator ID (admin)
  v_admin_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Events Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get admin ID
  SELECT id INTO v_admin_id 
  FROM public.profiles 
  WHERE email = 'admin.e2e.20260605@alumni-test.local';
  
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Admin user not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Event 1: Alumni Networking Dinner (2026-06-15, venue: Bangalore)
  -- ============================================================================
  
  v_event1_id := gen_random_uuid();
  
  INSERT INTO public.events (
    id,
    title,
    description,
    start_date,
    end_date,
    venue,
    location,
    is_online,
    max_attendees,
    image_url,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_event1_id,
    'Alumni Networking Dinner',
    'Join us for an exclusive alumni networking dinner at the Bangalore Grand Hotel. This is a great opportunity to reconnect with fellow alumni, expand your professional network, and share experiences. Dinner will be served. Dress code: Business Casual.',
    '2026-06-15 19:00:00'::timestamp,
    '2026-06-15 22:00:00'::timestamp,
    'Bangalore Grand Hotel, MG Road',
    'Bangalore',
    false,
    100,
    'event_images/e2e/e2e_20260605_golden_001/networking_dinner.jpg',
    v_admin_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Event 1: Alumni Networking Dinner';
  
  -- ============================================================================
  -- Event 2: Tech Talk: AI/ML (2026-06-20, online)
  -- ============================================================================
  
  v_event2_id := gen_random_uuid();
  
  INSERT INTO public.events (
    id,
    title,
    description,
    start_date,
    end_date,
    venue,
    location,
    is_online,
    max_attendees,
    image_url,
    meeting_link,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_event2_id,
    'Tech Talk: AI/ML',
    'Join us for an exciting tech talk on Artificial Intelligence and Machine Learning. Our guest speakers from leading tech companies will share insights on the latest AI/ML trends, practical applications, and career opportunities in this rapidly evolving field. Open to all alumni and students.',
    '2026-06-20 18:00:00'::timestamp,
    '2026-06-20 20:00:00'::timestamp,
    'Online (Zoom)',
    'Online',
    true,
    500,
    'event_images/e2e/e2e_20260605_golden_001/tech_talk_ai_ml.jpg',
    'https://zoom.us/j/1234567890',
    v_admin_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Event 2: Tech Talk: AI/ML';
  
  -- ============================================================================
  -- Event 3: Career Fair (2026-06-25, Bangalore)
  -- ============================================================================
  
  v_event3_id := gen_random_uuid();
  
  INSERT INTO public.events (
    id,
    title,
    description,
    start_date,
    end_date,
    venue,
    location,
    is_online,
    max_attendees,
    image_url,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_event3_id,
    'Career Fair',
    'Annual Career Fair bringing together top employers and talented alumni/students. Meet recruiters from leading companies, explore job opportunities, attend workshops on resume building and interview skills, and network with industry professionals. Don''t miss this chance to advance your career!',
    '2026-06-25 10:00:00'::timestamp,
    '2026-06-25 17:00:00'::timestamp,
    'Alumni University Convention Center',
    'Bangalore',
    false,
    200,
    'event_images/e2e/e2e_20260605_golden_001/career_fair.jpg',
    v_admin_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Event 3: Career Fair';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Events Seed Complete ===';
  RAISE NOTICE 'Total Events Created: 3';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
