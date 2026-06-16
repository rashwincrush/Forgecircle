-- ============================================================================
-- Golden Test Users Seed Script
-- ============================================================================
-- Purpose: Create 10 test users for E2E testing with various roles and states
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- Users Created:
-- 1. Super Admin (approved, verified)
-- 2. Admin (approved, verified)
-- 3. Alumni Mentor 1 (approved, verified, is_mentor: true)
-- 4. Alumni Mentor 2 (approved, verified, is_mentor: true)
-- 5. Student Approved (approved, verified)
-- 6. Student Pending (pending, unverified)
-- 7. Student Unverified (pending, unverified)
-- 8. Employer Verified (company_verified: true)
-- 9. Employer Unverified (company_verified: false)
-- 10. Additional Student (approved, verified)
--
-- USAGE:
-- Run this script in a test environment to seed golden test users
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_password TEXT := 'SecureTest123!@';
  v_password_hash TEXT;
  
  -- User IDs
  v_super_admin_id UUID;
  v_admin_id UUID;
  v_alumni_mentor1_id UUID;
  v_alumni_mentor2_id UUID;
  v_student_approved_id UUID;
  v_student_pending_id UUID;
  v_student_unverified_id UUID;
  v_employer_verified_id UUID;
  v_employer_unverified_id UUID;
  v_student_additional_id UUID;
  
  -- Profile IDs (same as user IDs)
  v_super_admin_profile_id UUID;
  v_admin_profile_id UUID;
  v_alumni_mentor1_profile_id UUID;
  v_alumni_mentor2_profile_id UUID;
  v_student_approved_profile_id UUID;
  v_student_pending_profile_id UUID;
  v_student_unverified_profile_id UUID;
  v_employer_verified_profile_id UUID;
  v_employer_unverified_profile_id UUID;
  v_student_additional_profile_id UUID;
  
  -- Mentor IDs
  v_alumni_mentor1_mentor_id UUID;
  v_alumni_mentor2_mentor_id UUID;
  
  v_timestamp TIMESTAMP := now();
BEGIN
  RAISE NOTICE '=== Golden Test Users Seed Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE 'Timestamp: %', v_timestamp;
  
  -- Generate password hash (bcrypt)
  v_password_hash := crypt(v_password, gen_salt('bf'));
  
  -- ============================================================================
  -- 1. Super Admin
  -- ============================================================================
  
  v_super_admin_id := gen_random_uuid();
  v_super_admin_profile_id := v_super_admin_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_super_admin_id,
    'superadmin.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Super Admin Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'super_admin'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_super_admin_profile_id,
    'Super Admin Test',
    'superadmin.e2e.20260605@alumni-test.local',
    'super_admin',
    'approved',
    true,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Super Admin: %', v_super_admin_id;
  
  -- ============================================================================
  -- 2. Admin
  -- ============================================================================
  
  v_admin_id := gen_random_uuid();
  v_admin_profile_id := v_admin_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_admin_id,
    'admin.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Admin Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'admin'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_admin_profile_id,
    'Admin Test',
    'admin.e2e.20260605@alumni-test.local',
    'admin',
    'approved',
    true,
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Admin: %', v_admin_id;
  
  -- ============================================================================
  -- 3. Alumni Mentor 1
  -- ============================================================================
  
  v_alumni_mentor1_id := gen_random_uuid();
  v_alumni_mentor1_profile_id := v_alumni_mentor1_id;
  v_alumni_mentor1_mentor_id := gen_random_uuid();
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor1_id,
    'alumni.mentor1.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Alumni Mentor 1 Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'alumni'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    current_job_title,
    company_name,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor1_profile_id,
    'Alumni Mentor 1 Test',
    'alumni.mentor1.e2e.20260605@alumni-test.local',
    'alumni',
    'approved',
    true,
    v_e2e_run_id,
    2020,
    'B.Tech Computer Science',
    'Computer Science',
    'Senior Software Engineer',
    'Tech Corp',
    v_timestamp,
    v_timestamp
  );
  
  -- Create mentor profile
  INSERT INTO public.mentors (
    id,
    user_id,
    headline,
    expertise_areas,
    experience_years,
    bio,
    availability,
    max_mentees,
    status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor1_mentor_id,
    v_alumni_mentor1_profile_id,
    'Senior Software Engineer Mentor',
    'React, Node.js, System Design, Career Guidance',
    10,
    '10 years experience in software development, specializing in frontend and backend technologies. Passionate about mentoring junior developers.',
    'flexible',
    5,
    'active',
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Alumni Mentor 1: %', v_alumni_mentor1_id;
  
  -- ============================================================================
  -- 4. Alumni Mentor 2
  -- ============================================================================
  
  v_alumni_mentor2_id := gen_random_uuid();
  v_alumni_mentor2_profile_id := v_alumni_mentor2_id;
  v_alumni_mentor2_mentor_id := gen_random_uuid();
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor2_id,
    'alumni.mentor2.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Alumni Mentor 2 Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'alumni'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    current_job_title,
    company_name,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor2_profile_id,
    'Alumni Mentor 2 Test',
    'alumni.mentor2.e2e.20260605@alumni-test.local',
    'alumni',
    'approved',
    true,
    v_e2e_run_id,
    2019,
    'M.Tech AI',
    'Artificial Intelligence',
    'AI Research Scientist',
    'AI Labs',
    v_timestamp,
    v_timestamp
  );
  
  -- Create mentor profile
  INSERT INTO public.mentors (
    id,
    user_id,
    headline,
    expertise_areas,
    experience_years,
    bio,
    availability,
    max_mentees,
    status,
    e2e_run_id,
    created_at,
    updated_at
  ) VALUES (
    v_alumni_mentor2_mentor_id,
    v_alumni_mentor2_profile_id,
    'AI/ML Mentor',
    'Machine Learning, Deep Learning, Python, Data Science, AI Ethics',
    8,
    'AI Research Scientist with expertise in machine learning and deep learning. Experienced in mentoring data science students.',
    'weekends',
    3,
    'active',
    v_e2e_run_id,
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Alumni Mentor 2: %', v_alumni_mentor2_id;
  
  -- ============================================================================
  -- 5. Student Approved
  -- ============================================================================
  
  v_student_approved_id := gen_random_uuid();
  v_student_approved_profile_id := v_student_approved_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_student_approved_id,
    'student.approved.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Student Approved Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'student'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    created_at,
    updated_at
  ) VALUES (
    v_student_approved_profile_id,
    'Student Approved Test',
    'student.approved.e2e.20260605@alumni-test.local',
    'student',
    'approved',
    true,
    v_e2e_run_id,
    2026,
    'B.Tech Computer Science',
    'Computer Science',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Student Approved: %', v_student_approved_id;
  
  -- ============================================================================
  -- 6. Student Pending
  -- ============================================================================
  
  v_student_pending_id := gen_random_uuid();
  v_student_pending_profile_id := v_student_pending_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_student_pending_id,
    'student.pending.e2e.20260605@alumni-test.local',
    v_password_hash,
    NULL, -- Not verified
    jsonb_build_object(
      'full_name', 'Student Pending Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'student'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    created_at,
    updated_at
  ) VALUES (
    v_student_pending_profile_id,
    'Student Pending Test',
    'student.pending.e2e.20260605@alumni-test.local',
    'student',
    'pending', -- Not approved
    false, -- Not verified
    v_e2e_run_id,
    2026,
    'B.Tech Mechanical',
    'Mechanical Engineering',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Student Pending: %', v_student_pending_id;
  
  -- ============================================================================
  -- 7. Student Unverified
  -- ============================================================================
  
  v_student_unverified_id := gen_random_uuid();
  v_student_unverified_profile_id := v_student_unverified_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_student_unverified_id,
    'student.unverified.e2e.20260605@alumni-test.local',
    v_password_hash,
    NULL, -- Not verified
    jsonb_build_object(
      'full_name', 'Student Unverified Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'student'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    created_at,
    updated_at
  ) VALUES (
    v_student_unverified_profile_id,
    'Student Unverified Test',
    'student.unverified.e2e.20260605@alumni-test.local',
    'student',
    'pending', -- Not approved
    false, -- Not verified
    v_e2e_run_id,
    2027,
    'B.Tech Electrical',
    'Electrical Engineering',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Student Unverified: %', v_student_unverified_id;
  
  -- ============================================================================
  -- 8. Employer Verified
  -- ============================================================================
  
  v_employer_verified_id := gen_random_uuid();
  v_employer_verified_profile_id := v_employer_verified_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_employer_verified_id,
    'employer.verified.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Employer Verified Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'employer'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    company_verified,
    e2e_run_id,
    current_job_title,
    company_name,
    created_at,
    updated_at
  ) VALUES (
    v_employer_verified_profile_id,
    'Employer Verified Test',
    'employer.verified.e2e.20260605@alumni-test.local',
    'employer',
    'approved',
    true,
    true, -- Company verified
    v_e2e_run_id,
    'HR Manager',
    'Verified Company Inc',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Employer Verified: %', v_employer_verified_id;
  
  -- ============================================================================
  -- 9. Employer Unverified
  -- ============================================================================
  
  v_employer_unverified_id := gen_random_uuid();
  v_employer_unverified_profile_id := v_employer_unverified_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_employer_unverified_id,
    'employer.unverified.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Employer Unverified Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'employer'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    company_verified,
    e2e_run_id,
    current_job_title,
    company_name,
    created_at,
    updated_at
  ) VALUES (
    v_employer_unverified_profile_id,
    'Employer Unverified Test',
    'employer.unverified.e2e.20260605@alumni-test.local',
    'employer',
    'approved',
    true,
    false, -- Company not verified
    v_e2e_run_id,
    'Recruiter',
    'Unverified Company LLC',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Employer Unverified: %', v_employer_unverified_id;
  
  -- ============================================================================
  -- 10. Additional Student (for testing connections, messaging, etc.)
  -- ============================================================================
  
  v_student_additional_id := gen_random_uuid();
  v_student_additional_profile_id := v_student_additional_id;
  
  INSERT INTO auth.users (
    id,
    email,
    encrypted_password,
    email_confirmed_at,
    raw_user_meta_data,
    created_at,
    updated_at
  ) VALUES (
    v_student_additional_id,
    'student.additional.e2e.20260605@alumni-test.local',
    v_password_hash,
    v_timestamp,
    jsonb_build_object(
      'full_name', 'Student Additional Test',
      'e2e_run_id', v_e2e_run_id,
      'is_test_user', true,
      'role', 'student'
    ),
    v_timestamp,
    v_timestamp
  );
  
  INSERT INTO public.profiles (
    id,
    full_name,
    email,
    role,
    approval_status,
    is_email_verified,
    e2e_run_id,
    graduation_year,
    degree,
    department,
    created_at,
    updated_at
  ) VALUES (
    v_student_additional_profile_id,
    'Student Additional Test',
    'student.additional.e2e.20260605@alumni-test.local',
    'student',
    'approved',
    true,
    v_e2e_run_id,
    2025,
    'B.Tech Information Technology',
    'Information Technology',
    v_timestamp,
    v_timestamp
  );
  
  RAISE NOTICE '✓ Created Student Additional: %', v_student_additional_id;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Golden Test Users Seed Complete ===';
  RAISE NOTICE 'Total Users Created: 10';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE 'Password: %', v_password;
  RAISE NOTICE '=== Seed Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    RAISE NOTICE '=== Seed Failed ===';
    RAISE NOTICE 'Error: %', SQLERRM;
    RAISE;
END $$;
