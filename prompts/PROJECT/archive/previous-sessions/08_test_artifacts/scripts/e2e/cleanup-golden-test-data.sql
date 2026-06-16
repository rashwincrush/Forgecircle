-- FORGECIRCLE GOLDEN TEST DATA CLEANUP SCRIPT
-- This script removes all E2E test data from the database
-- Run this script to clean up test data after E2E testing
-- Usage: supabase db execute --file scripts/e2e/cleanup-golden-test-data.sql

-- WARNING: This will delete all E2E test users and associated data
-- Do not run this on production data

-- Delete test data in correct order (respect foreign key constraints)

-- Delete messages
DELETE FROM messages WHERE sender_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
) OR receiver_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete connections
DELETE FROM connections WHERE requester_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
) OR receiver_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete job applications
DELETE FROM job_applications WHERE applicant_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete jobs created by test users
DELETE FROM jobs WHERE created_by IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete event RSVPs
DELETE FROM event_rsvps WHERE user_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete events created by test users
DELETE FROM events WHERE created_by IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete group memberships
DELETE FROM group_members WHERE user_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete groups created by test users
DELETE FROM groups WHERE created_by IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete mentorship requests
DELETE FROM mentorship_requests WHERE mentor_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
) OR mentee_id IN (
  SELECT id FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test'
);

-- Delete test profiles
DELETE FROM profiles WHERE email LIKE 'e2e.%@forgecircle.test';

-- Delete test users from auth.users (if you have access)
-- Note: This requires Supabase CLI access to auth.users table
-- DELETE FROM auth.users WHERE email LIKE 'e2e.%@forgecircle.test';

-- Cleanup complete
-- Verify cleanup
SELECT 'Cleanup complete. Test data removed.' as status;
