-- ============================================================================
-- Test Jobs Validation Queries
-- ============================================================================
-- Purpose: Verify that test jobs and applications were created correctly
--
-- Run ID: e2e_20260605_golden_001
--
-- USAGE:
-- Run these queries after seeding test jobs and applications to verify:
-- 1. All jobs exist in jobs table
-- 2. All applications exist in job_applications table
-- 3. Correct job details
-- 4. Correct application statuses
-- 5. Correct applicant-job mappings
-- ============================================================================

-- ============================================================================
-- VALIDATION 1: Count Jobs by Run ID
-- ============================================================================

-- Count jobs with the run ID
SELECT 
  'jobs count' as check_name,
  COUNT(*) as count,
  5 as expected_count,
  CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.jobs 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count applications with the run ID
SELECT 
  'job_applications count' as check_name,
  COUNT(*) as count,
  8 as expected_count,
  CASE WHEN COUNT(*) = 8 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- ============================================================================
-- VALIDATION 2: Verify All Jobs Exist
-- ============================================================================

-- Check each job exists with correct details
SELECT 
  id,
  title,
  company_name,
  location,
  job_type,
  experience_level,
  salary_min,
  salary_max,
  status,
  is_remote,
  created_by
FROM public.jobs 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY title;

-- ============================================================================
-- VALIDATION 3: Verify Job Posters
-- ============================================================================

-- Verify jobs are posted by correct users
SELECT 
  j.title,
  j.company_name,
  p.email as poster_email,
  p.role as poster_role,
  CASE 
    WHEN j.title = 'Senior Engineer - Backend' AND p.email = 'employer.verified.e2e.20260605@alumni-test.local' THEN 'PASS'
    WHEN j.title = 'Product Manager Internship' AND p.email = 'alumni.mentor1.e2e.20260605@alumni-test.local' THEN 'PASS'
    WHEN j.title = 'Data Scientist' AND p.email = 'employer.unverified.e2e.20260605@alumni-test.local' THEN 'PASS'
    WHEN j.title = 'Marketing Coordinator' AND p.email = 'alumni.mentor2.e2e.20260605@alumni-test.local' THEN 'PASS'
    WHEN j.title = 'Junior Developer' AND p.email = 'employer.verified.e2e.20260605@alumni-test.local' THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.jobs j
JOIN public.profiles p ON j.created_by = p.id
WHERE j.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY j.title;

-- ============================================================================
-- VALIDATION 4: Verify All Applications Exist
-- ============================================================================

-- Check each application exists with correct details
SELECT 
  ja.id,
  ja.applicant_id,
  p.email as applicant_email,
  j.title as job_title,
  ja.status,
  ja.applied_at,
  ja.updated_at,
  ja.resume_url
FROM public.job_applications ja
JOIN public.profiles p ON ja.applicant_id = p.id
JOIN public.jobs j ON ja.job_id = j.id
WHERE ja.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY p.email, j.title;

-- ============================================================================
-- VALIDATION 5: Verify Application Status Distribution
-- ============================================================================

-- Count applications by status
SELECT 
  status,
  COUNT(*) as count,
  CASE 
    WHEN status = 'pending' AND COUNT(*) = 6 THEN 'PASS'
    WHEN status = 'accepted' AND COUNT(*) = 1 THEN 'PASS'
    WHEN status = 'rejected' AND COUNT(*) = 1 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY status
ORDER BY status;

-- ============================================================================
-- VALIDATION 6: Verify Applicant Distribution
-- ============================================================================

-- Count applications by applicant
SELECT 
  p.email as applicant_email,
  COUNT(*) as application_count,
  CASE 
    WHEN p.email = 'student.approved.e2e.20260605@alumni-test.local' AND COUNT(*) = 5 THEN 'PASS'
    WHEN p.email = 'student.pending.e2e.20260605@alumni-test.local' AND COUNT(*) = 3 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.job_applications ja
JOIN public.profiles p ON ja.applicant_id = p.id
WHERE ja.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY p.email
ORDER BY p.email;

-- ============================================================================
-- VALIDATION 7: Verify student.approved Applications
-- ============================================================================

-- Verify student.approved applied to all 5 jobs
SELECT 
  j.title,
  ja.status,
  CASE 
    WHEN ja.status IN ('pending', 'accepted', 'rejected') THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.job_applications ja
JOIN public.profiles p ON ja.applicant_id = p.id
JOIN public.jobs j ON ja.job_id = j.id
WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
  AND ja.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY j.title;

-- ============================================================================
-- VALIDATION 8: Verify student.pending Applications
-- ============================================================================

-- Verify student.pending applied to 3 specific jobs
SELECT 
  j.title,
  ja.status,
  CASE 
    WHEN ja.status = 'pending' THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.job_applications ja
JOIN public.profiles p ON ja.applicant_id = p.id
JOIN public.jobs j ON ja.job_id = j.id
WHERE p.email = 'student.pending.e2e.20260605@alumni-test.local'
  AND ja.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY j.title;

-- ============================================================================
-- VALIDATION 9: Verify Resume URLs
-- ============================================================================

-- Check that all applications have resume URLs
SELECT 
  p.email as applicant_email,
  j.title as job_title,
  ja.resume_url,
  CASE 
    WHEN ja.resume_url IS NOT NULL AND ja.resume_url != '' THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.job_applications ja
JOIN public.profiles p ON ja.applicant_id = p.id
JOIN public.jobs j ON ja.job_id = j.id
WHERE ja.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY p.email, j.title;

-- ============================================================================
-- VALIDATION 10: Comprehensive Job-by-Job Validation
-- ============================================================================

-- Validate each job individually
DO $$
DECLARE
  v_check_name TEXT;
  v_check_result TEXT;
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Job Validation ===';
  
  -- Check 1: Senior Engineer - Backend exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.jobs 
  WHERE title = 'Senior Engineer - Backend'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND company_name = 'Verified Company Inc'
    AND location = 'Chennai'
    AND job_type = 'full-time'
    AND experience_level = 'senior';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Senior Engineer - Backend: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Senior Engineer - Backend: FAIL';
  END IF;
  
  -- Check 2: Product Manager Internship exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.jobs 
  WHERE title = 'Product Manager Internship'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND company_name = 'Tech Corp'
    AND location = 'Bangalore'
    AND job_type = 'internship'
    AND experience_level = 'entry';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Product Manager Internship: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Product Manager Internship: FAIL';
  END IF;
  
  -- Check 3: Data Scientist exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.jobs 
  WHERE title = 'Data Scientist'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND company_name = 'Unverified Company LLC'
    AND location = 'Hyderabad'
    AND job_type = 'full-time'
    AND experience_level = 'mid';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Data Scientist: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Data Scientist: FAIL';
  END IF;
  
  -- Check 4: Marketing Coordinator exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.jobs 
  WHERE title = 'Marketing Coordinator'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND company_name = 'AI Labs'
    AND location = 'Mumbai'
    AND job_type = 'full-time'
    AND experience_level = 'entry';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Marketing Coordinator: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Marketing Coordinator: FAIL';
  END IF;
  
  -- Check 5: Junior Developer exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.jobs 
  WHERE title = 'Junior Developer'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND company_name = 'Verified Company Inc'
    AND location = 'Chennai'
    AND job_type = 'full-time'
    AND experience_level = 'entry';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Junior Developer: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Junior Developer: FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Job Validation Summary ===';
  RAISE NOTICE 'Total Checks: 5';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All job validation checks passed!';
  ELSE
    RAISE WARNING '✗ % job validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 11: Comprehensive Application-by-Application Validation
-- ============================================================================

-- Validate each application individually
DO $$
DECLARE
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Application Validation ===';
  
  -- Check student.approved has 5 applications
  SELECT COUNT(*) INTO v_check_count 
  FROM public.job_applications ja
  JOIN public.profiles p ON ja.applicant_id = p.id
  WHERE p.email = 'student.approved.e2e.20260605@alumni-test.local'
    AND ja.e2e_run_id = 'e2e_20260605_golden_001';
  
  IF v_check_count = 5 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ student.approved has 5 applications: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ student.approved has 5 applications: FAIL (found %)', v_check_count;
  END IF;
  
  -- Check student.pending has 3 applications
  SELECT COUNT(*) INTO v_check_count 
  FROM public.job_applications ja
  JOIN public.profiles p ON ja.applicant_id = p.id
  WHERE p.email = 'student.pending.e2e.20260605@alumni-test.local'
    AND ja.e2e_run_id = 'e2e_20260605_golden_001';
  
  IF v_check_count = 3 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ student.pending has 3 applications: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ student.pending has 3 applications: FAIL (found %)', v_check_count;
  END IF;
  
  -- Check status distribution
  SELECT COUNT(*) INTO v_check_count 
  FROM public.job_applications 
  WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'pending';
  
  IF v_check_count = 6 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ 6 pending applications: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ 6 pending applications: FAIL (found %)', v_check_count;
  END IF;
  
  SELECT COUNT(*) INTO v_check_count 
  FROM public.job_applications 
  WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'accepted';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ 1 accepted application: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ 1 accepted application: FAIL (found %)', v_check_count;
  END IF;
  
  SELECT COUNT(*) INTO v_check_count 
  FROM public.job_applications 
  WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'rejected';
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ 1 rejected application: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ 1 rejected application: FAIL (found %)', v_check_count;
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Application Validation Summary ===';
  RAISE NOTICE 'Total Checks: 5';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All application validation checks passed!';
  ELSE
    RAISE WARNING '✗ % application validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 12: Quick Summary
-- ============================================================================

-- Quick summary of all test jobs and applications
SELECT 
  'Summary' as category,
  'Total Jobs' as metric,
  COUNT(*) as value,
  5 as expected,
  CASE WHEN COUNT(*) = 5 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.jobs 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Applications' as metric,
  COUNT(*) as value,
  8 as expected,
  CASE WHEN COUNT(*) = 8 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Jobs' as category,
  'By Employer Verified' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.jobs j
JOIN public.profiles p ON j.created_by = p.id
WHERE j.e2e_run_id = 'e2e_20260605_golden_001' AND p.email = 'employer.verified.e2e.20260605@alumni-test.local'

UNION ALL

SELECT 
  'Jobs' as category,
  'By Alumni Mentors' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.jobs j
JOIN public.profiles p ON j.created_by = p.id
WHERE j.e2e_run_id = 'e2e_20260605_golden_001' AND p.email LIKE 'alumni.mentor%'

UNION ALL

SELECT 
  'Jobs' as category,
  'By Employer Unverified' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.jobs j
JOIN public.profiles p ON j.created_by = p.id
WHERE j.e2e_run_id = 'e2e_20260605_golden_001' AND p.email = 'employer.unverified.e2e.20260605@alumni-test.local'

UNION ALL

SELECT 
  'Applications' as category,
  'Pending Status' as metric,
  COUNT(*) as value,
  6 as expected,
  CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'pending'

UNION ALL

SELECT 
  'Applications' as category,
  'Accepted Status' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'accepted'

UNION ALL

SELECT 
  'Applications' as category,
  'Rejected Status' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.job_applications 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'rejected'

ORDER BY category, metric;
