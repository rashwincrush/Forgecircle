-- FORGECIRCLE DB/RLS VERIFICATION SCRIPT
-- This script verifies database integrity and RLS enforcement after UI actions
-- Run this script after E2E tests to verify data was created correctly and RLS policies are enforced
-- Usage: supabase db execute --file scripts/e2e/verify-db-rls-after-ui-actions.sql

-- Set role to test RLS policies from different perspectives
-- This script should be run with different role contexts to verify RLS

-- =================================================================
-- SECTION 1: VERIFY TEST DATA EXISTS
-- =================================================================

SELECT 'SECTION 1: VERIFY TEST DATA EXISTS' as verification_section;

-- Verify approved student exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved 
FROM profiles 
WHERE email = 'e2e.student@forgecircle.test';

-- Verify approved alumni exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  is_mentor 
FROM profiles 
WHERE email = 'e2e.alumni@forgecircle.test';

-- Verify approved employer exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  company_name 
FROM profiles 
WHERE email = 'e2e.employer@forgecircle.test';

-- Verify admin exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  is_admin 
FROM profiles 
WHERE email = 'e2e.admin@forgecircle.test';

-- Verify super_admin exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  is_admin,
  is_super_admin 
FROM profiles 
WHERE email = 'e2e.superadmin@forgecircle.test';

-- Verify pending user exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved 
FROM profiles 
WHERE email = 'e2e.pending@forgecircle.test';

-- Verify rejected user exists (CRITICAL FOR E2E TESTS)
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  rejection_reason 
FROM profiles 
WHERE email = 'e2e.rejected@forgecircle.test';

-- Verify mentor user exists
SELECT 
  email, 
  display_name, 
  role, 
  approval_status, 
  is_approved,
  is_mentor,
  mentorship_status 
FROM profiles 
WHERE email = 'e2e.mentor@forgecircle.test';

-- =================================================================
-- SECTION 2: VERIFY JOB DATA
-- =================================================================

SELECT 'SECTION 2: VERIFY JOB DATA' as verification_section;

-- Verify test job exists
SELECT 
  id, 
  title, 
  location, 
  job_type, 
  salary_range, 
  company_name, 
  status 
FROM jobs 
WHERE title = 'E2E Test Software Engineer Position';

-- =================================================================
-- SECTION 3: VERIFY EVENT DATA
-- =================================================================

SELECT 'SECTION 3: VERIFY EVENT DATA' as verification_section;

-- Verify test event exists
SELECT 
  id, 
  title, 
  event_date, 
  event_time, 
  location, 
  max_attendees, 
  current_attendees, 
  status 
FROM events 
WHERE title = 'E2E Test Networking Event';

-- =================================================================
-- SECTION 4: VERIFY GROUP DATA
-- =================================================================

SELECT 'SECTION 4: VERIFY GROUP DATA' as verification_section;

-- Verify test group exists
SELECT 
  id, 
  name, 
  description, 
  type, 
  visibility, 
  member_count 
FROM groups 
WHERE name = 'E2E Test Professional Network';

-- =================================================================
-- SECTION 5: VERIFY MESSAGE DATA
-- =================================================================

SELECT 'SECTION 5: VERIFY MESSAGE DATA' as verification_section;

-- Verify messageable user pair exists
SELECT 
  m.id,
  p1.email as sender_email,
  p2.email as receiver_email,
  m.content,
  m.status,
  m.created_at
FROM messages m
JOIN profiles p1 ON m.sender_id = p1.id
JOIN profiles p2 ON m.receiver_id = p2.id
WHERE p1.email = 'e2e.student2@forgecircle.test'
  AND p2.email = 'e2e.alumni2@forgecircle.test';

-- =================================================================
-- SECTION 6: VERIFY CONNECTION DATA
-- =================================================================

SELECT 'SECTION 6: VERIFY CONNECTION DATA' as verification_section;

-- Verify connection candidate pair exists
SELECT 
  c.id,
  p1.email as requester_email,
  p2.email as receiver_email,
  c.status,
  c.message,
  c.created_at
FROM connections c
JOIN profiles p1 ON c.requester_id = p1.id
JOIN profiles p2 ON c.receiver_id = p2.id
WHERE p1.email = 'e2e.student2@forgecircle.test'
  AND p2.email = 'e2e.alumni2@forgecircle.test';

-- =================================================================
-- SECTION 7: RLS POLICY VERIFICATION
-- =================================================================

SELECT 'SECTION 7: RLS POLICY VERIFICATION' as verification_section;

-- Check if RLS is enabled on tables
SELECT 
  schemaname,
  tablename,
  rowsecurity as rls_enabled
FROM pg_tables
WHERE schemaname = 'public'
  AND tablename IN ('profiles', 'jobs', 'events', 'groups', 'messages', 'connections', 'job_applications', 'event_rsvps', 'group_members', 'mentorship_requests')
ORDER BY tablename;

-- List RLS policies on profiles table
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'profiles';

-- List RLS policies on jobs table
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'jobs';

-- List RLS policies on messages table
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'messages';

-- List RLS policies on connections table
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'connections';

-- =================================================================
-- SECTION 8: DATA INTEGRITY CHECKS
-- =================================================================

SELECT 'SECTION 8: DATA INTEGRITY CHECKS' as verification_section;

-- Check for orphaned records (messages without valid sender/receiver)
SELECT 
  'Orphaned messages (invalid sender)' as check_type,
  COUNT(*) as count
FROM messages m
LEFT JOIN profiles p ON m.sender_id = p.id
WHERE p.id IS NULL;

SELECT 
  'Orphaned messages (invalid receiver)' as check_type,
  COUNT(*) as count
FROM messages m
LEFT JOIN profiles p ON m.receiver_id = p.id
WHERE p.id IS NULL;

-- Check for orphaned connections
SELECT 
  'Orphaned connections (invalid requester)' as check_type,
  COUNT(*) as count
FROM connections c
LEFT JOIN profiles p ON c.requester_id = p.id
WHERE p.id IS NULL;

SELECT 
  'Orphaned connections (invalid receiver)' as check_type,
  COUNT(*) as count
FROM connections c
LEFT JOIN profiles p ON c.receiver_id = p.id
WHERE p.id IS NULL;

-- Check for jobs without valid company
SELECT 
  'Jobs without valid company_id' as check_type,
  COUNT(*) as count
FROM jobs j
LEFT JOIN profiles p ON j.company_id = p.id
WHERE p.id IS NULL;

-- =================================================================
-- SECTION 9: ACCESS CONTROL MATRIX VERIFICATION
-- =================================================================

SELECT 'SECTION 9: ACCESS CONTROL MATRIX VERIFICATION' as verification_section;

-- Verify approved users can access their own profiles
-- This should be run with role set to each test user
-- Example: SET ROLE authenticated; (requires JWT token in real scenario)

-- Count users by role and approval status
SELECT 
  role,
  approval_status,
  is_approved,
  COUNT(*) as user_count
FROM profiles
WHERE email LIKE 'e2e.%@forgecircle.test'
GROUP BY role, approval_status, is_approved
ORDER BY role, approval_status;

-- Verify rejected user has correct status (CRITICAL)
SELECT 
  CASE 
    WHEN approval_status = 'rejected' AND is_approved = false AND rejection_reason IS NOT NULL
    THEN 'PASS: Rejected user correctly configured'
    ELSE 'FAIL: Rejected user not correctly configured'
  END as verification_result,
  email,
  approval_status,
  is_approved,
  rejection_reason
FROM profiles
WHERE email = 'e2e.rejected@forgecircle.test';

-- Verify pending user has correct status
SELECT 
  CASE 
    WHEN approval_status = 'pending' AND is_approved = false
    THEN 'PASS: Pending user correctly configured'
    ELSE 'FAIL: Pending user not correctly configured'
  END as verification_result,
  email,
  approval_status,
  is_approved
FROM profiles
WHERE email = 'e2e.pending@forgecircle.test';

-- Verify approved users have correct status
SELECT 
  CASE 
    WHEN approval_status = 'approved' AND is_approved = true
    THEN 'PASS: Approved user correctly configured'
    ELSE 'FAIL: Approved user not correctly configured'
  END as verification_result,
  email,
  role,
  approval_status,
  is_approved
FROM profiles
WHERE email LIKE 'e2e.%@forgecircle.test'
  AND approval_status = 'approved';

-- =================================================================
-- SECTION 10: SUMMARY
-- =================================================================

SELECT 'SECTION 10: VERIFICATION SUMMARY' as verification_section;

SELECT 
  'Test Users' as category,
  COUNT(*) as count
FROM profiles
WHERE email LIKE 'e2e.%@forgecircle.test';

SELECT 
  'Test Jobs' as category,
  COUNT(*) as count
FROM jobs
WHERE title LIKE 'E2E%';

SELECT 
  'Test Events' as category,
  COUNT(*) as count
FROM events
WHERE title LIKE 'E2E%';

SELECT 
  'Test Groups' as category,
  COUNT(*) as count
FROM groups
WHERE name LIKE 'E2E%';

SELECT 
  'Test Messages' as category,
  COUNT(*) as count
FROM messages m
JOIN profiles p1 ON m.sender_id = p1.id
JOIN profiles p2 ON m.receiver_id = p2.id
WHERE p1.email LIKE 'e2e.%@forgecircle.test'
  OR p2.email LIKE 'e2e.%@forgecircle.test';

SELECT 
  'Test Connections' as category,
  COUNT(*) as count
FROM connections c
JOIN profiles p1 ON c.requester_id = p1.id
JOIN profiles p2 ON c.receiver_id = p2.id
WHERE p1.email LIKE 'e2e.%@forgecircle.test'
  OR p2.email LIKE 'e2e.%@forgecircle.test';

-- Verification complete
SELECT 'DB/RLS verification complete. Review results above.' as status;
