-- ============================================================================
-- Test Events and Groups Validation Queries
-- ============================================================================
-- Purpose: Verify that test events and groups were created correctly
--
-- Run ID: e2e_20260605_golden_001
--
-- USAGE:
-- Run these queries after seeding test events and groups to verify:
-- 1. All events exist in events table
-- 2. All event attendees exist
-- 3. All groups exist in groups table
-- 4. All group memberships exist
-- 5. Correct event details
-- 6. Correct group details
-- 7. Correct attendee statuses
-- 8. Correct membership roles
-- ============================================================================

-- ============================================================================
-- VALIDATION 1: Count Events and Groups by Run ID
-- ============================================================================

-- Count events with the run ID
SELECT 
  'events count' as check_name,
  COUNT(*) as count,
  3 as expected_count,
  CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count event attendees with the run ID
SELECT 
  'event_attendees count' as check_name,
  COUNT(*) as count,
  16 as expected_count,
  CASE WHEN COUNT(*) = 16 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.event_attendees 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count groups with the run ID
SELECT 
  'groups count' as check_name,
  COUNT(*) as count,
  2 as expected_count,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- Count group memberships with the run ID
SELECT 
  'group_memberships count' as check_name,
  COUNT(*) as count,
  7 as expected_count,
  CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.group_memberships 
WHERE e2e_run_id = 'e2e_20260605_golden_001';

-- ============================================================================
-- VALIDATION 2: Verify All Events Exist
-- ============================================================================

-- Check each event exists with correct details
SELECT 
  id,
  title,
  start_date,
  end_date,
  venue,
  location,
  is_online,
  max_attendees,
  status,
  created_by
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY start_date;

-- ============================================================================
-- VALIDATION 3: Verify Event Types
-- ============================================================================

-- Verify event types (online vs in-person)
SELECT 
  title,
  is_online,
  location,
  CASE 
    WHEN title = 'Alumni Networking Dinner' AND is_online = false AND location = 'Bangalore' THEN 'PASS'
    WHEN title = 'Tech Talk: AI/ML' AND is_online = true AND location = 'Online' THEN 'PASS'
    WHEN title = 'Career Fair' AND is_online = false AND location = 'Bangalore' THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY start_date;

-- ============================================================================
-- VALIDATION 4: Verify Event Attendees
-- ============================================================================

-- Check event attendees distribution
SELECT 
  e.title as event_title,
  COUNT(ea.id) as attendee_count,
  SUM(CASE WHEN ea.attending = true THEN 1 ELSE 0 END) as attending_count,
  SUM(CASE WHEN ea.attending = false THEN 1 ELSE 0 END) as not_attending_count,
  CASE 
    WHEN e.title = 'Alumni Networking Dinner' AND COUNT(ea.id) = 6 THEN 'PASS'
    WHEN e.title = 'Tech Talk: AI/ML' AND COUNT(ea.id) = 5 THEN 'PASS'
    WHEN e.title = 'Career Fair' AND COUNT(ea.id) = 5 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.events e
LEFT JOIN public.event_attendees ea ON e.id = ea.event_id AND ea.e2e_run_id = 'e2e_20260605_golden_001'
WHERE e.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY e.id, e.title
ORDER BY e.start_date;

-- ============================================================================
-- VALIDATION 5: Verify All Groups Exist
-- ============================================================================

-- Check each group exists with correct details
SELECT 
  id,
  name,
  description,
  is_private,
  is_alumni_only,
  created_by,
  image_url
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY name;

-- ============================================================================
-- VALIDATION 6: Verify Group Privacy Settings
-- ============================================================================

-- Verify group privacy settings
SELECT 
  name,
  is_private,
  CASE 
    WHEN name = 'Tech Discussion Forum' AND is_private = false THEN 'PASS'
    WHEN name = 'Mentorship Circle' AND is_private = true THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY name;

-- ============================================================================
-- VALIDATION 7: Verify Group Memberships
-- ============================================================================

-- Check group memberships distribution
SELECT 
  g.name as group_name,
  COUNT(gm.id) as member_count,
  SUM(CASE WHEN gm.role = 'admin' THEN 1 ELSE 0 END) as admin_count,
  SUM(CASE WHEN gm.role = 'member' THEN 1 ELSE 0 END) as member_count_by_role,
  SUM(CASE WHEN gm.status = 'active' THEN 1 ELSE 0 END) as active_count,
  SUM(CASE WHEN gm.status = 'pending' THEN 1 ELSE 0 END) as pending_count,
  CASE 
    WHEN g.name = 'Tech Discussion Forum' AND COUNT(gm.id) = 6 THEN 'PASS'
    WHEN g.name = 'Mentorship Circle' AND COUNT(gm.id) = 4 THEN 'PASS'
    ELSE 'FAIL'
  END as status
FROM public.groups g
LEFT JOIN public.group_memberships gm ON g.id = gm.group_id AND gm.e2e_run_id = 'e2e_20260605_golden_001'
WHERE g.e2e_run_id = 'e2e_20260605_golden_001'
GROUP BY g.id, g.name
ORDER BY g.name;

-- ============================================================================
-- VALIDATION 8: Verify Event Attendee Details
-- ============================================================================

-- Check attendee details
SELECT 
  e.title as event_title,
  p.email as attendee_email,
  p.role as attendee_role,
  ea.attending,
  ea.rsvped_at
FROM public.event_attendees ea
JOIN public.profiles p ON ea.user_id = p.id
JOIN public.events e ON ea.event_id = e.id
WHERE ea.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY e.start_date, p.email;

-- ============================================================================
-- VALIDATION 9: Verify Group Membership Details
-- ============================================================================

-- Check membership details
SELECT 
  g.name as group_name,
  p.email as member_email,
  p.role as member_role,
  gm.role as group_role,
  gm.status as membership_status,
  gm.joined_at
FROM public.group_memberships gm
JOIN public.profiles p ON gm.user_id = p.id
JOIN public.groups g ON gm.group_id = g.id
WHERE gm.e2e_run_id = 'e2e_20260605_golden_001'
ORDER BY g.name, p.email;

-- ============================================================================
-- VALIDATION 10: Comprehensive Event Validation
-- ============================================================================

-- Validate each event individually
DO $$
DECLARE
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Event Validation ===';
  
  -- Check 1: Alumni Networking Dinner exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.events 
  WHERE title = 'Alumni Networking Dinner'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND start_date = '2026-06-15 19:00:00'::timestamp
    AND venue = 'Bangalore Grand Hotel, MG Road'
    AND is_online = false;
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Alumni Networking Dinner: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Alumni Networking Dinner: FAIL';
  END IF;
  
  -- Check 2: Tech Talk: AI/ML exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.events 
  WHERE title = 'Tech Talk: AI/ML'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND start_date = '2026-06-20 18:00:00'::timestamp
    AND venue = 'Online (Zoom)'
    AND is_online = true;
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Tech Talk: AI/ML: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Tech Talk: AI/ML: FAIL';
  END IF;
  
  -- Check 3: Career Fair exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.events 
  WHERE title = 'Career Fair'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND start_date = '2026-06-25 10:00:00'::timestamp
    AND venue = 'Alumni University Convention Center'
    AND is_online = false;
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Career Fair: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Career Fair: FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Event Validation Summary ===';
  RAISE NOTICE 'Total Checks: 3';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All event validation checks passed!';
  ELSE
    RAISE WARNING '✗ % event validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 11: Comprehensive Group Validation
-- ============================================================================

-- Validate each group individually
DO $$
DECLARE
  v_check_count INT := 0;
  v_passed_count INT := 0;
  v_failed_count INT := 0;
BEGIN
  RAISE NOTICE '=== Comprehensive Group Validation ===';
  
  -- Check 1: Tech Discussion Forum exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.groups 
  WHERE name = 'Tech Discussion Forum'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND is_private = false
    AND is_alumni_only = false;
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Tech Discussion Forum: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Tech Discussion Forum: FAIL';
  END IF;
  
  -- Check 2: Mentorship Circle exists
  SELECT COUNT(*) INTO v_check_count 
  FROM public.groups 
  WHERE name = 'Mentorship Circle'
    AND e2e_run_id = 'e2e_20260605_golden_001'
    AND is_private = true
    AND is_alumni_only = false;
  
  IF v_check_count = 1 THEN
    v_passed_count := v_passed_count + 1;
    RAISE NOTICE '✓ Mentorship Circle: PASS';
  ELSE
    v_failed_count := v_failed_count + 1;
    RAISE NOTICE '✗ Mentorship Circle: FAIL';
  END IF;
  
  -- Summary
  RAISE NOTICE '=== Group Validation Summary ===';
  RAISE NOTICE 'Total Checks: 2';
  RAISE NOTICE 'Passed: %', v_passed_count;
  RAISE NOTICE 'Failed: %', v_failed_count;
  
  IF v_failed_count = 0 THEN
    RAISE NOTICE '✓ All group validation checks passed!';
  ELSE
    RAISE WARNING '✗ % group validation check(s) failed!', v_failed_count;
  END IF;
  
END $$;

-- ============================================================================
-- VALIDATION 12: Quick Summary
-- ============================================================================

-- Quick summary of all test events and groups
SELECT 
  'Summary' as category,
  'Total Events' as metric,
  COUNT(*) as value,
  3 as expected,
  CASE WHEN COUNT(*) = 3 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Event Attendees' as metric,
  COUNT(*) as value,
  16 as expected,
  CASE WHEN COUNT(*) = 16 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.event_attendees 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Groups' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Summary' as category,
  'Total Group Memberships' as metric,
  COUNT(*) as value,
  7 as expected,
  CASE WHEN COUNT(*) = 7 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.group_memberships 
WHERE e2e_run_id = 'e2e_20260605_golden_001'

UNION ALL

SELECT 
  'Events' as category,
  'In-Person Events' as metric,
  COUNT(*) as value,
  2 as expected,
  CASE WHEN COUNT(*) = 2 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_online = false

UNION ALL

SELECT 
  'Events' as category,
  'Online Events' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.events 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_online = true

UNION ALL

SELECT 
  'Groups' as category,
  'Public Groups' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_private = false

UNION ALL

SELECT 
  'Groups' as category,
  'Private Groups' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.groups 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND is_private = true

UNION ALL

SELECT 
  'Attendees' as category,
  'Attending (true)' as metric,
  COUNT(*) as value,
  15 as expected,
  CASE WHEN COUNT(*) = 15 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.event_attendees 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND attending = true

UNION ALL

SELECT 
  'Attendees' as category,
  'Not Attending (false)' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.event_attendees 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND attending = false

UNION ALL

SELECT 
  'Memberships' as category,
  'Active Memberships' as metric,
  COUNT(*) as value,
  6 as expected,
  CASE WHEN COUNT(*) = 6 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.group_memberships 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'active'

UNION ALL

SELECT 
  'Memberships' as category,
  'Pending Memberships' as metric,
  COUNT(*) as value,
  1 as expected,
  CASE WHEN COUNT(*) = 1 THEN 'PASS' ELSE 'FAIL' END as status
FROM public.group_memberships 
WHERE e2e_run_id = 'e2e_20260605_golden_001' AND status = 'pending'

ORDER BY category, metric;
