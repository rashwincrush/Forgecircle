-- FORGECIRCLE GOLDEN TEST DATA SEEDING SCRIPT
-- This script creates or configures test users and data for E2E testing
-- Run this script on your staging/local Supabase database before running E2E tests
-- Usage: supabase db execute --file scripts/e2e/seed-golden-test-data.sql

-- IMPORTANT: Replace the placeholder passwords with secure test passwords
-- These are TEST passwords only - never use in production

-- Test User Credentials (Replace placeholders with actual secure passwords)
-- DO NOT use these in production

-- Test Users Configuration
DO $$
DECLARE
  student_email TEXT := 'e2e.student@forgecircle.test';
  student_password TEXT := 'E2E_StudentPass123!'; -- REPLACE WITH SECURE PASSWORD
  student_display_name TEXT := 'E2E Student';
  
  alumni_email TEXT := 'e2e.alumni@forgecircle.test';
  alumni_password TEXT := 'E2E_AlumniPass123!'; -- REPLACE WITH SECURE PASSWORD
  alumni_display_name TEXT := 'E2E Alumni';
  
  employer_email TEXT := 'e2e.employer@forgecircle.test';
  employer_password TEXT := 'E2E_EmployerPass123!'; -- REPLACE WITH SECURE PASSWORD
  employer_display_name TEXT := 'E2E Employer';
  
  admin_email TEXT := 'e2e.admin@forgecircle.test';
  admin_password TEXT := 'E2E_AdminPass123!'; -- REPLACE WITH SECURE PASSWORD
  admin_display_name TEXT := 'E2E Admin';
  
  super_admin_email TEXT := 'e2e.superadmin@forgecircle.test';
  super_admin_password TEXT := 'E2E_SuperAdminPass123!'; -- REPLACE WITH SECURE PASSWORD
  super_admin_display_name TEXT := 'E2E Super Admin';
  
  pending_email TEXT := 'e2e.pending@forgecircle.test';
  pending_password TEXT := 'E2E_PendingPass123!'; -- REPLACE WITH SECURE PASSWORD
  pending_display_name TEXT := 'E2E Pending User';
  
  rejected_email TEXT := 'e2e.rejected@forgecircle.test';
  rejected_password TEXT := 'E2E_RejectedPass123!'; -- REPLACE WITH SECURE PASSWORD
  rejected_display_name TEXT := 'E2E Rejected User';
  
  mentor_email TEXT := 'e2e.mentor@forgecircle.test';
  mentor_password TEXT := 'E2E_MentorPass123!'; -- REPLACE WITH SECURE PASSWORD
  mentor_display_name TEXT := 'E2E Mentor';
  
  student2_email TEXT := 'e2e.student2@forgecircle.test';
  student2_password TEXT := 'E2E_Student2Pass123!'; -- REPLACE WITH SECURE PASSWORD
  student2_display_name TEXT := 'E2E Student 2';
  
  alumni2_email TEXT := 'e2e.alumni2@forgecircle.test';
  alumni2_password TEXT := 'E2E_Alumni2Pass123!'; -- REPLACE WITH SECURE PASSWORD
  alumni2_display_name TEXT := 'E2E Alumni 2';
$$;

-- Delete existing test users if they exist (cleanup before seeding)
DELETE FROM auth.users WHERE email LIKE 'e2e.%@forgecircle.test';

-- Create or update test users using Supabase Auth
-- Note: This requires Supabase CLI access to auth.users table
-- If you cannot access auth.users directly, create users via UI and then update their profiles

-- APPROVED STUDENT
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved, 
  graduation_year, batch, alumni_verification_status, 
  skills, bio, linkedin_url, github_url, twitter_url, location, 
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  student_email,
  student_display_name,
  'student',
  'approved',
  true,
  2024,
  '2024',
  'approved',
  'JavaScript, React, Node.js, PostgreSQL',
  'E2E test student account for runtime testing',
  'https://linkedin.com/in/e2e-student',
  'https://github.com/e2e-student',
  'https://twitter.com/e2e-student',
  'San Francisco, CA',
  '+1-555-010-5555',
  'available',
  false,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  updated_at = NOW();

-- APPROVED ALUMNI
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  alumni_email,
  alumni_display_name,
  'alumni',
  'approved',
  true,
  2020,
  '2020',
  'approved',
  'Python, Django, AWS, Kubernetes, DevOps',
  'E2E test alumni account for runtime testing',
  'https://linkedin.com/in/e2e-alumni',
  'https://github.com/e2e-alumni',
  'https://twitter.com/e2e-alumni',
  'New York, NY',
  '+1-555-010-5556',
  'available',
  true,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  mentorship_status = EXCLUDED.mentorship_status,
  is_mentor = EXCLUDED.is_mentor,
  updated_at = NOW();

-- APPROVED EMPLOYER
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  company_name, company_website, company_size, industry,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  employer_email,
  employer_display_name,
  'employer',
  'approved',
  true,
  'E2E Test Company',
  'https://e2e-test-company.com',
  '50-100',
  'Technology',
  'Software Development, Product Management',
  'E2E test employer account for runtime testing',
  'https://linkedin.com/company/e2e-test-company',
  'https://github.com/e2e-test-company',
  'https://twitter.com/e2e-test-company',
  'Austin, TX',
  '+1-555-010-5557',
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  company_name = EXCLUDED.company_name,
  updated_at = NOW();

-- ADMIN
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  is_admin, graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  admin_email,
  admin_display_name,
  'admin',
  'approved',
  true,
  true,
  2022,
  '2022',
  'approved',
  'System Administration, Database Management, Security',
  'E2E test admin account for runtime testing',
  'https://linkedin.com/in/e2e-admin',
  'https://github.com/e2e-admin',
  'https://twitter.com/e2e-admin',
  'Chicago, IL',
  '+1-555-010-5558',
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  is_admin = EXCLUDED.is_admin,
  updated_at = NOW();

-- SUPER ADMIN
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  is_admin, is_super_admin, graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  super_admin_email,
  super_admin_display_name,
  'super_admin',
  'approved',
  true,
  true,
  true,
  2021,
  '2021',
  'approved',
  'System Architecture, DevOps, Security Auditing',
  'E2E test super admin account for runtime testing',
  'https://linkedin.com/in/e2e-superadmin',
  'https://github.com/e2e-superadmin',
  'https://twitter.com/e2e-superadmin',
  'Seattle, WA',
  '+1-555-010-5559',
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  is_admin = ECOXCLUDED.is_admin,
  is_super_admin = EXCLUDED.is_super_admin,
  updated_at = NOW();

-- PENDING USER
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  pending_email,
  pending_display_name,
  'student',
  'pending',
  false,
  2025,
  '2025',
  'pending',
  'Web Development, UI/UX Design',
  'E2E test pending user account for runtime testing',
  'https://linkedin.com/in/e2e-pending',
  'https://github.com/e2e-pending',
  'https://twitter.com/e2e-pending',
  'Los Angeles, CA',
  '+1-555-010-5560',
  'available',
  false,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  updated_at = NOW();

-- REJECTED USER (TRULY REJECTED)
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  rejection_reason, graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  rejected_email,
  rejected_display_name,
  'student',
  'rejected',
  false,
  'Rejected during manual review: Profile information incomplete and could not be verified',
  2025,
  '2025',
  'rejected',
  'Marketing, Sales',
  'E2E test rejected user account for runtime testing',
  'https://linkedin.com/in/e2e-rejected',
  'https://github.com/e2e-rejected',
  'https://twitter.com/e2e-rejected',
  'Miami, FL',
  '+1-555-010-5561',
  'available',
  false,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  rejection_reason = EXCLUDED.rejection_reason,
  updated_at = NOW();

-- MENTOR USER (APPROVED)
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  mentor_email,
  mentor_display_name,
  'alumni',
  'approved',
  true,
  2018,
  '2018',
  'approved',
  'Machine Learning, Data Science, Python, TensorFlow, AWS',
  'E2E test mentor account for runtime testing',
  'https://linkedin.com/in/e2e-mentor',
  'https://github.com/e2e-mentor',
  'https://twitter.com/e2e-mentor',
  'Boston, MA',
  '+1-555-010-5562',
  'available',
  true,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  mentorship_status = EXCLUDED.mentorship_status,
  is_mentor = EXCLUDED.is_mentor,
  updated_at = NOW();

-- SECOND STUDENT (for messaging/connection testing)
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  student2_email,
  student2_display_name,
  'student',
  'approved',
  true,
  2024,
  '2024',
  'approved',
  'TypeScript, React, Node.js, GraphQL',
  'E2E test student 2 account for messaging/connection testing',
  'https://linkedin.com/in/e2e-student2',
  'https://github.com/e2e-student2',
  'https://twitter.com/e2e-student2',
  'Denver, CO',
  '+1-555-010-5563',
  'available',
  false,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  updated_at = NOW();

-- SECOND ALUMNI (for messaging/connection testing)
INSERT INTO profiles (
  id, email, display_name, role, approval_status, is_approved,
  graduation_year, batch, alumni_verification_status,
  skills, bio, linkedin_url, github_url, twitter_url, location,
  phone, mentorship_status, is_mentor, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  alumni2_email,
  alumni2_display_name,
  'alumni',
  'approved',
  true,
  2019,
  '2019',
  'approved',
  'Java, Spring Boot, Microservices, AWS',
  'E2E test alumni 2 account for messaging/connection testing',
  'https://linkedin.com/in/e2e-alumni2',
  'https://github.com/e2e-alumni2',
  'https://twitter.com/e2e-alumni2',
  'Phoenix, AZ',
  '+1-555-010-5564',
  'available',
  false,
  NOW(),
  NOW()
) ON CONFLICT (email) DO UPDATE SET
  display_name = EXCLUDED.display_name,
  role = EXCLUDED.role,
  approval_status = EXCLUDED.approval_status,
  is_approved = EXCLUDED.is_approved,
  updated_at = NOW();

-- ACTIVE TEST JOB
INSERT INTO jobs (
  id, title, description, location, job_type, salary_range, 
  company_id, company_name, application_url, application_deadline,
  status, created_by, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  'E2E Test Software Engineer Position',
  'We are looking for a talented Software Engineer to join our team. Required skills: JavaScript, React, Node.js, PostgreSQL. Experience with cloud platforms like AWS is a plus.',
  'Remote',
  'Full-time',
  '$80k - $120k',
  (SELECT id FROM profiles WHERE email = employer_email LIMIT 1),
  'E2E Test Company',
  'https://e2e-test-company.com/apply',
  NOW() + INTERVAL '30 days',
  'active',
  (SELECT id FROM profiles WHERE email = employer_email LIMIT 1),
  NOW(),
  NOW()
);

-- OPEN TEST EVENT
INSERT INTO events (
  id, title, description, event_date, event_time, location, 
  max_attendees, current_attendees, status, created_by, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  'E2E Test Networking Event',
  'Join us for an evening of networking with alumni and industry professionals. Refreshments provided.',
  NOW() + INTERVAL '7 days',
  '18:00:00',
  'San Francisco, CA',
  50,
  0,
  'open',
  (SELECT id FROM profiles WHERE email = admin_email LIMIT 1),
  NOW(),
  NOW()
);

-- PUBLIC TEST GROUP
INSERT INTO groups (
  id, name, description, type, visibility, member_count, 
  created_by, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  'E2E Test Professional Network',
  'A professional networking group for E2E testing purposes',
  'professional',
  'public',
  0,
  (SELECT id FROM profiles WHERE email = admin_email LIMIT 1),
  NOW(),
  NOW()
);

-- MESSAGEABLE USER PAIR (student2 -> alumni2)
INSERT INTO messages (
  id, sender_id, receiver_id, content, status, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  (SELECT id FROM profiles WHERE email = student2_email LIMIT 1),
  (SELECT id FROM profiles WHERE email = alumni2_email LIMIT 1),
  'Hello! I saw your profile and would like to connect to discuss career opportunities.',
  'sent',
  NOW(),
  NOW()
);

-- CONNECTION CANDIDATE PAIR (student2 -> alumni2)
INSERT INTO connections (
  id, requester_id, receiver_id, status, message, created_at, updated_at
) VALUES (
  gen_random_uuid(),
  (SELECT id FROM profiles WHERE email = student2_email LIMIT 1),
  (SELECT id FROM profiles WHERE email = alumni2_email LIMIT 1),
  'pending',
  'I would like to connect with you to discuss your experience in the industry.',
  NOW(),
  NOW()
);

-- NOTE: After running this script, you need to create the actual Supabase Auth users
-- for each test user using the Supabase CLI or the UI registration flow
-- The passwords above are placeholders - replace with secure test passwords

-- To create users via Supabase CLI (if you have access):
-- supabase auth signup --email e2e.student@forgecircle.test --password YOUR_SECURE_PASSWORD --data '{"display_name": "E2E Student", "email_confirm": true}'

-- Or use the UI registration flow for each test user
