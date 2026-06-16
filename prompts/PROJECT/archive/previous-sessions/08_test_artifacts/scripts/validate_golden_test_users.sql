-- ============================================================================
-- Golden Test Users Validation Queries
-- ============================================================================
-- Purpose: Verify that all golden test users were created correctly
--
-- Run ID: e2e_20260605_golden_001
--
-- USAGE:
-- Run these queries after seeding the golden test users to verify:
-- 1. All users exist in auth.users
-- 2. All profiles created
-- 3. Correct roles assigned
-- 4. Approval/verification states correct
-- 5. Mentor profiles created for mentors
-- ============================================================================

-- ============================================================================
-- VALIDATION 1: Count Users by Run ID
-- ============================================================================

-- Count users in auth.users with the run ID
SELECT 
  'auth.users count' as check_name,
  COUNT(*) as count,
  10 as expected_count,
  CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END as status
FROM auth.users 
WHERE raw_user_meta_data->>'e2e_run_id' = 'e2e_20260605_golden_001';

-- Count profiles with the run ID
SELECT 
  'profiles count' as check_name,
  COUNT(*) as count,
  10 as expected_count,
  CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- ============================================================================
-- VALIDATION 2: Verify All Specific Users Exist
-- ============================================================================

-- Check each user exists in auth.users
SELECT 
  email,
  raw_user_meta_data->>'full_name' as full_name,
  raw_user_meta_data->>'role' as role,
  email_confirmed_at as email_verified,
  CASE WHEN email_confirmed_at IS NOT NULL THEN 'verified' ELSE 'unverified' END as verification_status
FROM auth.users 
WHERE raw_user_meta_data->>'e2e_run_id' = 'e2e_20260605_golden_001'
ORDER BY email;

-- ============================================================================
-- VALIDATION 3: Verify All Profiles Created
-- ============================================================================

-- Check each profile exists with correct data
SELECT 
  id,
  full_name,
  email,
  role,
  approval_status,
  is_email_verified,
  company_verified,
  graduation_year,
  degree,
  department,
  current_job_title,
  company_name
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY role, email;

-- ============================================================================
-- VALIDATION 4: Verify Role Distribution
-- ============================================================================

-- Count users by role
SELECT 
  role,
  COUNT(*) as count,
  CASE 
    WHEN role = 'super_admin' AND COUNT(*) = 1 THEN 'PASS'
    WHEN role = 'admin' AND COUNT(*) = 1 THEN 'PASS'
    WHEN role = 'alumni' AND COUNT(*) = 2 THEN 'PASS'
    WHEN role = 'student' AND COUNT(*) = 3 THEN 'PASS'
    WHEN role = 'employer' AND COUNT(*) = 2 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY role
ORDER BY role;

-- ============================================================================
-- VALIDATION 5: Verify Approval/Verification States
-- ============================================================================

-- Check approval and verification states
SELECT 
  email,
  role,
  approval_status,
  is_email_verified,
  company_verified,
  CASE 
    WHEN email = 'superadmin.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true THEN 'PASS'
    WHEN email = 'admin.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true THEN 'PASS'
    WHEN email LIKE 'alumni.mentor%' AND approval_status = 'approved' AND is_email_verified = true THEN 'PASS'
    WHEN email = 'student.approved.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true THEN 'PASS'
    WHEN email = 'student.pending.e2e.20260605@alumni-test.local' AND approval_status = 'pending' AND is_email_verified = false THEN 'PASS'
    WHEN email = 'student.unverified.e2e.20260605@alumni-test.local' AND approval_status = 'pending' AND is_email_verified = false THEN 'PASS'
    WHEN email = 'employer.verified.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true AND company_verified = true THEN 'PASS'
    WHEN email = 'employer.unverified.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true AND company_verified = false THEN 'PASS'
    WHEN email = 'student.additional.e2e.20260605@alumni-test.local' AND approval_status = 'approved' AND is_email_verified = true THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY role, email;

-- ============================================================================
-- VALIDATION 6: Verify Mentor Profiles Created
-- ============================================================================

-- Check mentor profiles for alumni mentors
SELECT 
  p.email,
  p.full_name,
  m.id as mentor_id,
  m.headline,
  m.expertise_areas,
  m.experience_years,
  m.availability,
  m.max_mentees,
  m.status,
  CASE WHEN m.status = 'active' THEN 'PASS' ELSE 'FAIL' END as mentor_status
FROM public.profiles p
LEFT JOIN public.mentors m ON p.id = m.user_id
WHERE p.e2e_run_id = 'e2e_20260605_golden_001'
  AND p.role = 'alumni'
ORDER BY p.email;

-- ============================================================================
-- VALIDATION 7: Verify Password Hashes
-- ============================================================================

-- Check that all users have password hashes (not empty)
SELECT 
  email,
  CASE 
    WHEN encrypted_password IS NOT NULL AND encrypted_password != '' THEN 'PASS'
    ELSE 'FAIL'
  END as password_status
FROM auth.users 
WHERE raw_user_meta_data->>'e2e_run_id' = 'e2e_20260605_golden_001'
ORDER BY email;

-- ============================================================================
-- VALIDATION 8: Verify Metadata
-- ============================================================================

-- Check that all users have correct metadata
SELECT 
  email,
  raw_user_meta_data->>'full_name' as metadata_name,
  raw_user_meta_data->>'role' as metadata_role,
  raw_user_meta_data->>'e2e_run_id' as metadata_run_id,
  raw_user_meta_data->>'is_test_user' as is_test_user,
  CASE 
    WHEN raw_user_meta_data->>'e2e_run_id' = 'e2e_20260605_golden_001' 
     AND raw_user_meta_data->>'is_test_user' = 'true' THEN 'PASS'
    ELSE 'FAIL'
  END as metadata_status
FROM auth.users 
WHERE raw_user_meta_data->>'e2e_run_id' = 'e2e_20260605_golden_001'
ORDER BY email;

-- ============================================================================
-- VALIDATION 9: Comprehensive User-by-User Validation
-- ============================================================================

-- Validate each user individually
DO $$
DECLARE
  v_check_name TEXT;
  v_check_result TEXT;
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive User Validation ===';
  
  -- Check 1: Super Admin
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'superadmin.e2e.20260605@alumni-test.local'
    AND role = 'super_admin'
    AND approval_status = 'approved'
    AND is_email_verified = true;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Super Admin: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Super Admin: FAIL';
  END IF;
  
  -- Check 2: Admin
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'admin.e2e.20260605@alumni-test.local'
    AND role = 'admin'
    AND approval_status = 'approved'
    AND is_email_verified = true;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Admin: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Admin: FAIL';
  END IF;
  
  -- Check 3: Alumni Mentor 1
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles p
  LEFT JOIN public.mentors m ON p.id = m.user_id
  WHERE p.email = 'alumni.mentor1.e2e.20260605@alumni-test.local'
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND p.is_email_verified = true
    AND m.id IS NOT NULL
    AND m.status = 'active';
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Alumni Mentor 1: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Alumni Mentor 1: FAIL';
  END IF;
  
  -- Check 4: Alumni Mentor 2
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles p
  LEFT JOIN public.mentors m ON p.id = m.user_id
  WHERE p.email = 'alumni.mentor2.e2e.20260605@alumni-test.local'
    AND p.role = 'alumni'
    AND p.approval_status = 'approved'
    AND p.is_email_verified = true
    AND m.id IS NOT NULL
    AND m.status = 'active';
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Alumni Mentor 2: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Alumni Mentor 2: FAIL';
  END IF;
  
  -- Check 5: Student Approved
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'student.approved.e2e.20260605@alumni-test.local'
    AND role = 'student'
    AND approval_status = 'approved'
    AND is_email_verified = true;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Student Approved: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Student Approved: FAIL';
  END IF;
  
  -- Check 6: Student Pending
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'student.pending.e2e.20260605@alumni-test.local'
    AND role = 'student'
    AND approval_status = 'pending'
    AND is_email_verified = false;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Student Pending: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Student Pending: FAIL';
  END IF;
  
  -- Check 7: Student Unverified
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'student.unverified.e2e.20260605@alumni-test.local'
    AND role = 'student'
    AND approval_status = 'pending'
    AND is_email_verified = false;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Student Unverified: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Student Unverified: FAIL';
  END IF;
  
  -- Check 8: Employer Verified
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'employer.verified.e2e.20260605@alumni-test.local'
    AND role = 'employer'
    AND approval_status = 'approved'
    AND is_email_verified = true
    AND company_verified = true;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Employer Verified: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Employer Verified: FAIL';
  END IF;
  
  -- Check 9: Employer Unverified
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'employer.unverified.e2e.20260605@alumni-test.local'
    AND role = 'employer'
    AND approval_status = 'approved'
    AND is_email_verified = true
    AND company_verified = false;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Employer Unverified: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Employer Unverified: FAIL';
  END IF;
  
  -- Check 10: Student Additional
  SELECT COUNT(*) INTO v_check_count 
  FROM public.profiles 
  WHERE email = 'student.additional.e2e.20260605@alumni-test.local'
    AND role = 'student'
    AND approval_status = 'approved'
    AND is_email_verified = true;
  
  v_check_count := v_check_count + 1;
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Student Additional: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Student Additional: FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Validation Summary ===';
  RAISE NOTICE 'Total Checks: %', v_check_count;
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All validation checks passed!';
  ELSE
    RAISE WARNING '✗ % validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 10: Quick Summary
-- ============================================================================

-- Quick summary of all test users
SELECT 
  'Summary' as category,
  'Total Users' as metric,
  COUNT(*) as value,
  10 as expected,
  CASE WHEN COUNT(*) = 10 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Roles' as category,
  'Super Admin' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND role = 'super_admin'

UNION ALL

SELECT 
  'Roles' as category,
  'Admin' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND role = 'admin'

UNION ALL

SELECT 
  'Roles' as category,
  'Alumni' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND role = 'alumni'

UNION ALL

SELECT 
  'Roles' as category,
  'Students' as metric,
  COUNT(*) as value,
  3 as expected,
  CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND role = 'student'

UNION ALL

SELECT 
  'Roles' as category,
  'Employers' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND role = 'employer'

UNION ALL

SELECT 
  'Approval' as category,
  'Approved' as metric,
  COUNT(*) as value,
  7 as expected,
  CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND approval_status = 'approved'

UNION ALL

SELECT 
  'Approval' as category,
  'Pending' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND approval_status = 'pending'

UNION ALL

SELECT 
  'Verification' as category,
  'Email Verified' as metric,
  COUNT(*) as value,
  7 as expected,
  CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_email_verified = true

UNION ALL

SELECT 
  'Verification' as category,
  'Email Unverified' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.profiles 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_email_verified = false

UNION ALL

SELECT 
  'Mentors' as category,
  'Active Mentors' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.mentors m
JOIN public.profiles p ON m.user_id = p.id
WHERE p.e2e_run_id = 'e2e_20260605_golden_001' AND m.status = 'active'

ORDER BY category, metric;
