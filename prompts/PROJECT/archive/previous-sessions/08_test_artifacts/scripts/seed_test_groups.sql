-- ============================================================================
-- Test Groups Seed Script
-- ============================================================================
-- Purpose: Create 2 test groups for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Groups Created:
-- 1. Public: "Tech Discussion Forum"
-- 2. Private: "Mentorship Circle"
--
-- USAGE:
-- Run this script after seeding golden test users
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Group IDs
  v_group1_id UUID; -- Tech Discussion Forum (public)
  v_group2_id UUID; -- Mentorship Circle (private)
  
  -- Creator ID (admin)
  v_admin_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Groups Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get admin ID
  SELECT id INTO v_admin_id 
  FROM public.profiles 
  WHERE email = 'admin.e2e.20260605@alumni-test.local';
  
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Admin user not found. Please run seed_golden_test_users.sql first.';
  END IF;
  
  -- ============================================================================
  -- Group 1: Tech Discussion Forum (Public)
  -- ============================================================================
  
  v_group1_id := gen_random_uuid();
  
  INSERT INTO public.groups (
    id,
    name,
    description,
    is_private,
    is_alumni_only,
    tags,
    image_url,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_group1_id,
    'Tech Discussion Forum',
    'A public group for discussing technology trends, sharing knowledge, and networking with fellow tech enthusiasts. Topics include software development, AI/ML, cloud computing, and more. Open to all approved users.',
    false, -- Public
    false, -- Not alumni only
    ARRAY['technology', 'software', 'ai', 'networking']::text[],
    'group_images/e2e/e2e_20260605_golden_001/tech_discussion_forum.jpg',
    v_admin_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Group 1: Tech Discussion Forum (Public)';
  
  -- ============================================================================
  -- Group 2: Mentorship Circle (Private)
  -- ============================================================================
  
  v_group2_id := gen_random_uuid();
  
  INSERT INTO public.groups (
    id,
    name,
    description,
    is_private,
    is_alumni_only,
    tags,
    image_url,
    created_by,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_group2_id,
    'Mentorship Circle',
    'A private group for mentors and mentees to connect, share experiences, and facilitate mentorship relationships. This group provides a safe space for discussing mentorship topics, sharing resources, and building meaningful professional relationships. Membership requires approval.',
    true, -- Private
    false, -- Not alumni only
    ARRAY['mentorship', 'career', 'networking', 'professional']::text[],
    'group_images/e2e/e2e_20260605_golden_001/mentorship_circle.jpg',
    v_admin_id,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Group 2: Mentorship Circle (Private)';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Groups Seed Complete ===';
  RAISE NOTICE 'Total Groups Created: 2';
  RAISE NOTICE 'Public Groups: 1';
  RAISE NOTICE 'Private Groups: 1';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
