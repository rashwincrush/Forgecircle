-- ============================================================================
-- Test Group Memberships Seed Script
-- ============================================================================
-- Purpose: Create group memberships for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Memberships Created:
-- - Tech Discussion Forum (public): 6 members (all roles)
-- - Mentorship Circle (private): 4 members (mentors and students)
-- - Different roles: admin, member
-- - Different statuses: active, pending
--
-- USAGE:
-- Run this script after seeding test groups
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_timestamp TIMESTAMP := now();
  
  -- Group IDs
  v_group1_id UUID; -- Tech Discussion Forum (public)
  v_group2_id UUID; -- Mentorship Circle (private)
  
  -- User IDs
  v_admin_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_student_approved_id UUID;
  v_student_additional_id UUID;
  v_employer_verified_id UUID;
  
  -- Membership IDs
  v_membership_id UUID;
  
BEGIN
  RAISE NOTICE '=== Test Group Memberships Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  
  -- Get group IDs
  SELECT id INTO v_group1_id FROM public.groups WHERE name = 'Tech Discussion Forum' AND e2e_run_id = v_e2e_run_id;
  SELECT id INTO v_group2_id FROM public.groups WHERE name = 'Mentorship Circle' AND e2e_run_id = v_e2e_run_id;
  
  -- Get user IDs
  SELECT id INTO v_admin_id FROM public.profiles WHERE email = 'admin.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor1_id FROM public.profiles WHERE email = 'alumni.mentor1.e2e.20260605@alumni-test.local';
  SELECT id INTO v_alumni_mentor2_id FROM public.profiles WHERE email = 'alumni.mentor2.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_approved_id FROM public.profiles WHERE email = 'student.approved.e2e.20260605@alumni-test.local';
  SELECT id INTO v_student_additional_id FROM public.profiles WHERE email = 'student.additional.e2e.20260605@alumni-test.local';
  SELECT id INTO v_employer_verified_id FROM public.profiles WHERE email = 'employer.verified.e2e.20260605@alumni-test.local';
  
  IF v_group1_id IS NULL OR v_group2_id IS NULL THEN
    RAISE EXCEPTION 'Required groups not found. Please run seed_test_groups.sql first.';
  END IF;
  
  -- ============================================================================
  -- Group 1: Tech Discussion Forum (Public) - 6 members
  -- ============================================================================
  
  -- admin - admin role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_admin_id,
    'admin',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: admin -> Tech Discussion Forum (admin, active)';
  
  -- alumni.mentor1 - member role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_alumni_mentor1_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: alumni.mentor1 -> Tech Discussion Forum (member, active)';
  
  -- alumni.mentor2 - member role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_alumni_mentor2_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: alumni.mentor2 -> Tech Discussion Forum (member, active)';
  
  -- student.approved - member role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_student_approved_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: student.approved -> Tech Discussion Forum (member, active)';
  
  -- student.additional - member role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_student_additional_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: student.additional -> Tech Discussion Forum (member, active)';
  
  -- employer.verified - member role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group1_id,
    v_employer_verified_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: employer.verified -> Tech Discussion Forum (member, active)';
  
  -- ============================================================================
  -- Group 2: Mentorship Circle (Private) - 4 members
  -- ============================================================================
  
  -- admin - admin role
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group2_id,
    v_admin_id,
    'admin',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: admin -> Mentorship Circle (admin, active)';
  
  -- alumni.mentor1 - member role (mentor)
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group2_id,
    v_alumni_mentor1_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: alumni.mentor1 -> Mentorship Circle (member, active)';
  
  -- alumni.mentor2 - member role (mentor)
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group2_id,
    v_alumni_mentor2_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: alumni.mentor2 -> Mentorship Circle (member, active)';
  
  -- student.approved - member role (mentee)
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group2_id,
    v_student_approved_id,
    'member',
    'active',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: student.approved -> Mentorship Circle (member, active)';
  
  -- student.additional - pending (request to join)
  v_membership_id := gen_random_uuid();
  INSERT INTO public.group_memberships (
    id,
    group_id,
    user_id,
    role,
    status,
    joined_at,
    e2e_run_id
  ) VALUES (
    v_membership_id,
    v_group2_id,
    v_student_additional_id,
    'member',
    'pending',
    v_timestamp,
    v_e2e_run_id
  );
  RAISE NOTICE '✓ Added member: student.additional -> Mentorship Circle (member, pending)';
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Group Memberships Seed Complete ===';
  RAISE NOTICE 'Total Memberships Created: 7';
  RAISE NOTICE 'Tech Discussion Forum (public): 6 members';
  RAISE NOTICE 'Mentorship Circle (private): 4 members (1 pending)';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
