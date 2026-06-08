-- ============================================================================
-- Database Verification Queries for E2E Test Runs
-- ============================================================================
-- Purpose: Verify data integrity, test data isolation, and consistency after E2E tests
-- Usage: Run after each E2E test run to ensure database state is clean
-- Output: CSV report format with (table, expected_rows, actual_rows, status)
-- ============================================================================

-- Set the e2e_run_id to verify (replace with actual run ID)
\set e2e_run_id 'e2e-run-id-placeholder'

-- ============================================================================
-- SECTION 1: DATA INTEGRITY CHECKS
-- ============================================================================

-- 1.1 Check for orphaned records in job_applications (job_id references non-existent job)
SELECT 
    'job_applications' as table_name,
    'orphaned_job_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM job_applications ja
LEFT JOIN jobs j ON ja.job_id = j.id
WHERE j.id IS NULL;

-- Failure query: Find orphaned job applications
SELECT ja.id, ja.job_id, ja.applicant_id, ja.created_at
FROM job_applications ja
LEFT JOIN jobs j ON ja.job_id = j.id
WHERE j.id IS NULL;

-- 1.2 Check for orphaned records in event_attendees (event_id references non-existent event)
SELECT 
    'event_attendees' as table_name,
    'orphaned_event_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM event_attendees ea
LEFT JOIN events e ON ea.event_id = e.id
WHERE e.id IS NULL;

-- Failure query: Find orphaned event attendees
SELECT ea.id, ea.event_id, ea.user_id, ea.created_at
FROM event_attendees ea
LEFT JOIN events e ON ea.event_id = e.id
WHERE e.id IS NULL;

-- 1.3 Check for orphaned records in group_members (group_id references non-existent group)
SELECT 
    'group_members' as table_name,
    'orphaned_group_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM group_members gm
LEFT JOIN groups g ON gm.group_id = g.id
WHERE g.id IS NULL;

-- Failure query: Find orphaned group members
SELECT gm.id, gm.group_id, gm.user_id, gm.created_at
FROM group_members gm
LEFT JOIN groups g ON gm.group_id = g.id
WHERE g.id IS NULL;

-- 1.4 Check for orphaned records in group_members (user_id references non-existent profile)
SELECT 
    'group_members' as table_name,
    'orphaned_user_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM group_members gm
LEFT JOIN profiles p ON gm.user_id = p.id
WHERE p.id IS NULL;

-- Failure query: Find group members with invalid user references
SELECT gm.id, gm.group_id, gm.user_id, gm.created_at
FROM group_members gm
LEFT JOIN profiles p ON gm.user_id = p.id
WHERE p.id IS NULL;

-- 1.5 Check for orphaned records in messages (conversation_id references non-existent conversation)
SELECT 
    'messages' as table_name,
    'orphaned_conversation_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM messages m
LEFT JOIN conversations c ON m.conversation_id = c.id
WHERE c.id IS NULL;

-- Failure query: Find orphaned messages
SELECT m.id, m.conversation_id, m.sender_id, m.created_at
FROM messages m
LEFT JOIN conversations c ON m.conversation_id = c.id
WHERE c.id IS NULL;

-- 1.6 Check for orphaned records in conversation_participants (conversation_id references non-existent conversation)
SELECT 
    'conversation_participants' as table_name,
    'orphaned_conversation_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM conversation_participants cp
LEFT JOIN conversations c ON cp.conversation_id = c.id
WHERE c.id IS NULL;

-- Failure query: Find orphaned conversation participants
SELECT cp.id, cp.conversation_id, cp.user_id, cp.created_at
FROM conversation_participants cp
LEFT JOIN conversations c ON cp.conversation_id = c.id
WHERE c.id IS NULL;

-- 1.7 Check for orphaned records in mentorship_requests (mentee_id references non-existent profile)
SELECT 
    'mentorship_requests' as table_name,
    'orphaned_mentee_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM mentorship_requests mr
LEFT JOIN profiles p ON mr.mentee_id = p.id
WHERE p.id IS NULL;

-- Failure query: Find mentorship requests with invalid mentee references
SELECT mr.id, mr.mentee_id, mr.mentor_id, mr.created_at
FROM mentorship_requests mr
LEFT JOIN profiles p ON mr.mentee_id = p.id
WHERE p.id IS NULL;

-- 1.8 Check for orphaned records in mentorship_requests (mentor_id references non-existent profile)
SELECT 
    'mentorship_requests' as table_name,
    'orphaned_mentor_references' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM mentorship_requests mr
LEFT JOIN profiles p ON mr.mentor_id = p.id
WHERE p.id IS NULL;

-- Failure query: Find mentorship requests with invalid mentor references
SELECT mr.id, mr.mentee_id, mr.mentor_id, mr.created_at
FROM mentorship_requests mr
LEFT JOIN profiles p ON mr.mentor_id = p.id
WHERE p.id IS NULL;

-- 1.9 Check for NULL required fields in profiles
SELECT 
    'profiles' as table_name,
    'null_required_fields' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE email IS NULL 
   OR full_name IS NULL 
   OR role IS NULL;

-- Failure query: Find profiles with NULL required fields
SELECT id, email, full_name, role, created_at
FROM profiles
WHERE email IS NULL 
   OR full_name IS NULL 
   OR role IS NULL;

-- 1.10 Check for NULL required fields in jobs
SELECT 
    'jobs' as table_name,
    'null_required_fields' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM jobs
WHERE title IS NULL 
   OR description IS NULL 
   OR location IS NULL 
   OR posted_by IS NULL;

-- Failure query: Find jobs with NULL required fields
SELECT id, title, description, location, posted_by, created_at
FROM jobs
WHERE title IS NULL 
   OR description IS NULL 
   OR location IS NULL 
   OR posted_by IS NULL;

-- 1.11 Check for NULL required fields in events
SELECT 
    'events' as table_name,
    'null_required_fields' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM events
WHERE title IS NULL 
   OR start_date IS NULL 
   OR end_date IS NULL 
   OR organizer_id IS NULL;

-- Failure query: Find events with NULL required fields
SELECT id, title, start_date, end_date, organizer_id, created_at
FROM events
WHERE title IS NULL 
   OR start_date IS NULL 
   OR end_date IS NULL 
   OR organizer_id IS NULL;

-- 1.12 Check for future created_at timestamps (data integrity issue)
SELECT 
    'all_tables' as table_name,
    'future_created_at' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE created_at > NOW();

-- Failure query: Find records with future created_at
SELECT 'profiles' as table_name, id, created_at
FROM profiles
WHERE created_at > NOW()
UNION ALL
SELECT 'jobs' as table_name, id, created_at
FROM jobs
WHERE created_at > NOW()
UNION ALL
SELECT 'events' as table_name, id, created_at
FROM events
WHERE created_at > NOW()
UNION ALL
SELECT 'groups' as table_name, id, created_at
FROM groups
WHERE created_at > NOW();

-- 1.13 Check for very old timestamps (potential data corruption)
SELECT 
    'all_tables' as table_name,
    'ancient_created_at' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE created_at < '2020-01-01'::timestamp;

-- Failure query: Find records with ancient created_at
SELECT 'profiles' as table_name, id, created_at
FROM profiles
WHERE created_at < '2020-01-01'::timestamp
UNION ALL
SELECT 'jobs' as table_name, id, created_at
FROM jobs
WHERE created_at < '2020-01-01'::timestamp
UNION ALL
SELECT 'events' as table_name, id, created_at
FROM events
WHERE created_at < '2020-01-01'::timestamp;

-- ============================================================================
-- SECTION 2: TEST DATA ISOLATION CHECKS
-- ============================================================================

-- 2.1 Check that all test records are tagged with e2e_run_id
SELECT 
    'test_data_isolation' as table_name,
    'untagged_test_data' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM (
    SELECT id FROM jobs WHERE e2e_run_id IS NULL AND title LIKE '%E2E%'
    UNION ALL
    SELECT id FROM events WHERE e2e_run_id IS NULL AND title LIKE '%E2E%'
    UNION ALL
    SELECT id FROM groups WHERE e2e_run_id IS NULL AND name LIKE '%E2E%'
) as untagged_test_data;

-- Failure query: Find untagged test data
SELECT 'jobs' as table_name, id, title, e2e_run_id, created_at
FROM jobs
WHERE e2e_run_id IS NULL AND title LIKE '%E2E%'
UNION ALL
SELECT 'events' as table_name, id, title, e2e_run_id, created_at
FROM events
WHERE e2e_run_id IS NULL AND title LIKE '%E2E%'
UNION ALL
SELECT 'groups' as table_name, id, name, e2e_run_id, created_at
FROM groups
WHERE e2e_run_id IS NULL AND name LIKE '%E2E%';

-- 2.2 Check that production data is not tagged with e2e_run_id
SELECT 
    'production_data_protection' as table_name,
    'tagged_production_data' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM (
    SELECT id FROM jobs WHERE e2e_run_id IS NOT NULL AND title NOT LIKE '%E2E%'
    UNION ALL
    SELECT id FROM events WHERE e2e_run_id IS NOT NULL AND title NOT LIKE '%E2E%'
    UNION ALL
    SELECT id FROM groups WHERE e2e_run_id IS NOT NULL AND name NOT LIKE '%E2E%'
) as tagged_production_data;

-- Failure query: Find production data incorrectly tagged
SELECT 'jobs' as table_name, id, title, e2e_run_id, created_at
FROM jobs
WHERE e2e_run_id IS NOT NULL AND title NOT LIKE '%E2E%'
UNION ALL
SELECT 'events' as table_name, id, title, e2e_run_id, created_at
FROM events
WHERE e2e_run_id IS NOT NULL AND title NOT LIKE '%E2E%'
UNION ALL
SELECT 'groups' as table_name, id, name, e2e_run_id, created_at
FROM groups
WHERE e2e_run_id IS NOT NULL AND name NOT LIKE '%E2E%';

-- 2.3 Count test records by e2e_run_id
SELECT 
    'test_data_count' as table_name,
    'e2e_run_id: ' || COALESCE(e2e_run_id, 'NULL') as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM jobs
WHERE e2e_run_id IS NOT NULL
GROUP BY e2e_run_id;

-- 2.4 Verify cleanup script can find all test records
SELECT 
    'cleanup_verification' as table_name,
    'cleanup_eligible_records' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM (
    SELECT id FROM jobs WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM job_applications WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM events WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM event_attendees WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM groups WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM group_members WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM mentorship_requests WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM conversations WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM conversation_participants WHERE e2e_run_id = :'e2e_run_id'
    UNION ALL
    SELECT id FROM messages WHERE e2e_run_id = :'e2e_run_id'
) as cleanup_eligible;

-- ============================================================================
-- SECTION 3: USER STATE VALIDATION CHECKS
-- ============================================================================

-- 3.1 Check student accounts have required profile fields
SELECT 
    'profiles' as table_name,
    'students_missing_required_fields' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE role = 'student'
  AND (email IS NULL 
       OR full_name IS NULL 
       OR graduation_year IS NULL 
       OR degree_code IS NULL);

-- Failure query: Find students missing required fields
SELECT id, email, full_name, graduation_year, degree_code, role
FROM profiles
WHERE role = 'student'
  AND (email IS NULL 
       OR full_name IS NULL 
       OR graduation_year IS NULL 
       OR degree_code IS NULL);

-- 3.2 Check mentors have specialization filled (if field exists)
SELECT 
    'profiles' as table_name,
    'mentors_missing_specialization' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE role = 'alumni'
  AND (specialization IS NULL OR specialization = '');

-- Failure query: Find mentors missing specialization
SELECT id, email, full_name, role, specialization
FROM profiles
WHERE role = 'alumni'
  AND (specialization IS NULL OR specialization = '');

-- 3.3 Check employers have company_verified flag (if field exists)
SELECT 
    'profiles' as table_name,
    'employers_not_verified' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE role = 'employer'
  AND (company_verified IS NULL OR company_verified = false);

-- Failure query: Find employers not verified
SELECT id, email, full_name, role, company_verified, company_name
FROM profiles
WHERE role = 'employer'
  AND (company_verified IS NULL OR company_verified = false);

-- 3.4 Check all approved users have is_email_verified = true
SELECT 
    'profiles' as table_name,
    'approved_users_not_email_verified' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE (approval_status = 'approved' OR is_approved = true)
  AND (is_email_verified IS NULL OR is_email_verified = false);

-- Failure query: Find approved users not email verified
SELECT id, email, full_name, role, approval_status, is_approved, is_email_verified
FROM profiles
WHERE (approval_status = 'approved' OR is_approved = true)
  AND (is_email_verified IS NULL OR is_email_verified = false);

-- 3.5 Check rejected users have rejection status
SELECT 
    'profiles' as table_name,
    'rejected_users_inconsistent_status' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM profiles
WHERE approval_status = 'rejected'
  AND (is_approved = true OR is_email_verified = true);

-- Failure query: Find rejected users with inconsistent status
SELECT id, email, full_name, role, approval_status, is_approved, is_email_verified
FROM profiles
WHERE approval_status = 'rejected'
  AND (is_approved = true OR is_email_verified = true);

-- ============================================================================
-- SECTION 4: COUNTS VALIDATION CHECKS
-- ============================================================================

-- 4.1 Count jobs by status
SELECT 
    'jobs' as table_name,
    'jobs_by_status' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM jobs
GROUP BY is_active;

-- 4.2 Count applications by status
SELECT 
    'job_applications' as table_name,
    'applications_by_status' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM job_applications
GROUP BY status;

-- 4.3 Verify applications count matches expected (students × jobs ratio check)
SELECT 
    'job_applications' as table_name,
    'application_to_job_ratio' as check_name,
    ROUND(COUNT(ja.id)::numeric / NULLIF(COUNT(DISTINCT ja.job_id), 0), 2) as applications_per_job,
    'INFO' as status
FROM job_applications ja
GROUP BY ();

-- 4.4 Count mentorship relationships by status
SELECT 
    'mentorship_requests' as table_name,
    'mentorship_by_status' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM mentorship_requests
GROUP BY status;

-- 4.5 Count messages by conversation
SELECT 
    'messages' as table_name,
    'messages_per_conversation' as check_name,
    AVG(message_count) as avg_messages_per_conversation,
    MAX(message_count) as max_messages_in_conversation,
    'INFO' as status
FROM (
    SELECT conversation_id, COUNT(*) as message_count
    FROM messages
    GROUP BY conversation_id
) as conversation_stats;

-- 4.6 Count groups by privacy
SELECT 
    'groups' as table_name,
    'groups_by_privacy' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM groups
GROUP BY is_private;

-- 4.7 Count events by status
SELECT 
    'events' as table_name,
    'events_by_status' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM events
GROUP BY is_published;

-- 4.8 Count group members by role
SELECT 
    'group_members' as table_name,
    'members_by_role' as check_name,
    COUNT(*) as count,
    'INFO' as status
FROM group_members
GROUP BY role;

-- ============================================================================
-- SECTION 5: STATUS CONSISTENCY CHECKS
-- ============================================================================

-- 5.1 Check for applications with invalid status
SELECT 
    'job_applications' as table_name,
    'invalid_application_status' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM job_applications
WHERE status NOT IN ('pending', 'accepted', 'rejected', 'withdrawn', 'interview', 'offered');

-- Failure query: Find applications with invalid status
SELECT id, job_id, applicant_id, status, created_at
FROM job_applications
WHERE status NOT IN ('pending', 'accepted', 'rejected', 'withdrawn', 'interview', 'offered');

-- 5.2 Check for jobs with future created_at dates
SELECT 
    'jobs' as table_name,
    'future_created_at' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM jobs
WHERE created_at > NOW();

-- Failure query: Find jobs with future created_at
SELECT id, title, created_at, posted_by
FROM jobs
WHERE created_at > NOW();

-- 5.3 Check for events with future created_at dates
SELECT 
    'events' as table_name,
    'future_created_at' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM events
WHERE created_at > NOW();

-- Failure query: Find events with future created_at
SELECT id, title, created_at, organizer_id
FROM events
WHERE created_at > NOW();

-- 5.4 Check all notifications have valid recipient_id
SELECT 
    'notifications' as table_name,
    'invalid_recipient_id' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM notifications n
LEFT JOIN profiles p ON n.recipient_id = p.id
WHERE p.id IS NULL;

-- Failure query: Find notifications with invalid recipient_id
SELECT n.id, n.recipient_id, n.type, n.created_at
FROM notifications n
LEFT JOIN profiles p ON n.recipient_id = p.id
WHERE p.id IS NULL;

-- 5.5 Check for mentorship requests with invalid status
SELECT 
    'mentorship_requests' as table_name,
    'invalid_mentorship_status' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM mentorship_requests
WHERE status NOT IN ('pending', 'accepted', 'rejected', 'completed', 'cancelled');

-- Failure query: Find mentorship requests with invalid status
SELECT id, mentee_id, mentor_id, status, created_at
FROM mentorship_requests
WHERE status NOT IN ('pending', 'accepted', 'rejected', 'completed', 'cancelled');

-- 5.6 Check for group members with invalid status
SELECT 
    'group_members' as table_name,
    'invalid_member_status' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM group_members
WHERE status NOT IN ('active', 'pending', 'rejected', 'removed', 'inactive');

-- Failure query: Find group members with invalid status
SELECT id, group_id, user_id, role, status, created_at
FROM group_members
WHERE status NOT IN ('active', 'pending', 'rejected', 'removed', 'inactive');

-- 5.7 Check for event attendees with invalid status
SELECT 
    'event_attendees' as table_name,
    'invalid_attendance_status' as check_name,
    COUNT(*) as count,
    CASE 
        WHEN COUNT(*) = 0 THEN 'PASS'
        ELSE 'FAIL'
    END as status
FROM event_attendees
WHERE attendance_status NOT IN ('going', 'not_going', 'maybe', 'attended', 'no_show');

-- Failure query: Find event attendees with invalid status
SELECT id, event_id, user_id, attendance_status, created_at
FROM event_attendees
WHERE attendance_status NOT IN ('going', 'not_going', 'maybe', 'attended', 'no_show');

-- ============================================================================
-- SECTION 6: COMPREHENSIVE SUMMARY REPORT
-- ============================================================================

-- Generate summary report with all checks
WITH integrity_checks AS (
    SELECT 
        'job_applications' as table_name,
        'orphaned_job_references' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM job_applications ja
    LEFT JOIN jobs j ON ja.job_id = j.id
    WHERE j.id IS NULL
    
    UNION ALL
    
    SELECT 
        'event_attendees' as table_name,
        'orphaned_event_references' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM event_attendees ea
    LEFT JOIN events e ON ea.event_id = e.id
    WHERE e.id IS NULL
    
    UNION ALL
    
    SELECT 
        'group_members' as table_name,
        'orphaned_group_references' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM group_members gm
    LEFT JOIN groups g ON gm.group_id = g.id
    WHERE g.id IS NULL
    
    UNION ALL
    
    SELECT 
        'profiles' as table_name,
        'null_required_fields' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM profiles
    WHERE email IS NULL OR full_name IS NULL OR role IS NULL
    
    UNION ALL
    
    SELECT 
        'profiles' as table_name,
        'approved_users_not_email_verified' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM profiles
    WHERE (approval_status = 'approved' OR is_approved = true)
      AND (is_email_verified IS NULL OR is_email_verified = false)
    
    UNION ALL
    
    SELECT 
        'job_applications' as table_name,
        'invalid_application_status' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM job_applications
    WHERE status NOT IN ('pending', 'accepted', 'rejected', 'withdrawn', 'interview', 'offered')
    
    UNION ALL
    
    SELECT 
        'notifications' as table_name,
        'invalid_recipient_id' as check_name,
        COUNT(*) as count,
        CASE WHEN COUNT(*) = 0 THEN 'PASS' ELSE 'FAIL' END as status
    FROM notifications n
    LEFT JOIN profiles p ON n.recipient_id = p.id
    WHERE p.id IS NULL
)
SELECT 
    table_name,
    check_name,
    count as issue_count,
    status,
    CASE 
        WHEN status = 'PASS' THEN 0
        ELSE 1
    END as priority
FROM integrity_checks
ORDER BY priority DESC, table_name, check_name;

-- ============================================================================
-- SECTION 7: AUTOMATED CSV OUTPUT
-- ============================================================================

-- To generate CSV output, run:
-- \pset format csv
-- \o database_verification_report.csv
-- -- Then run the summary query above
-- \o

-- ============================================================================
-- SECTION 8: CLEANUP VERIFICATION
-- ============================================================================

-- Verify cleanup script can safely delete all test data
SELECT 
    'cleanup_verification' as operation,
    'jobs_to_delete' as table_name,
    COUNT(*) as count
FROM jobs
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'job_applications_to_delete' as table_name,
    COUNT(*) as count
FROM job_applications
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'events_to_delete' as table_name,
    COUNT(*) as count
FROM events
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'event_attendees_to_delete' as table_name,
    COUNT(*) as count
FROM event_attendees
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'groups_to_delete' as table_name,
    COUNT(*) as count
FROM groups
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'group_members_to_delete' as table_name,
    COUNT(*) as count
FROM group_members
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'mentorship_requests_to_delete' as table_name,
    COUNT(*) as count
FROM mentorship_requests
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'conversations_to_delete' as table_name,
    COUNT(*) as count
FROM conversations
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'conversation_participants_to_delete' as table_name,
    COUNT(*) as count
FROM conversation_participants
WHERE e2e_run_id = :'e2e_run_id'

UNION ALL

SELECT 
    'cleanup_verification' as operation,
    'messages_to_delete' as table_name,
    COUNT(*) as count
FROM messages
WHERE e2e_run_id = :'e2e_run_id';

-- ============================================================================
-- SECTION 9: DATABASE HEALTH CHECK
-- ============================================================================

-- Overall database health summary
SELECT 
    'database_health' as category,
    'total_profiles' as metric,
    COUNT(*) as value
FROM profiles

UNION ALL

SELECT 
    'database_health' as category,
    'total_jobs' as metric,
    COUNT(*) as value
FROM jobs

UNION ALL

SELECT 
    'database_health' as category,
    'total_events' as metric,
    COUNT(*) as value
FROM events

UNION ALL

SELECT 
    'database_health' as category,
    'total_groups' as metric,
    COUNT(*) as value
FROM groups

UNION ALL

SELECT 
    'database_health' as category,
    'total_messages' as metric,
    COUNT(*) as value
FROM messages

UNION ALL

SELECT 
    'database_health' as category,
    'total_applications' as metric,
    COUNT(*) as value
FROM job_applications

UNION ALL

SELECT 
    'database_health' as category,
    'total_mentorship_requests' as metric,
    COUNT(*) as value
FROM mentorship_requests

UNION ALL

SELECT 
    'database_health' as category,
    'total_test_records' as metric,
    COUNT(*) as value
FROM (
    SELECT id FROM jobs WHERE e2e_run_id IS NOT NULL
    UNION ALL
    SELECT id FROM events WHERE e2e_run_id IS NOT NULL
    UNION ALL
    SELECT id FROM groups WHERE e2e_run_id IS NOT NULL
) as test_records;

-- ============================================================================
-- END OF VERIFICATION QUERIES
-- ============================================================================
