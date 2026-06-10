-- ============================================================================
-- LOCAL ONLY: Seed Mock UAT Data for Founder Manual Testing
-- Branch: chore/local-production-clone-founder-uat
-- Date: 2026-06-10
-- SAFETY: Must only run on local.
-- NOTE: Auth users (supabase.auth.users) must be created separately via
--       Supabase Studio (http://127.0.0.1:54323) or Auth API for login.
--       This script seeds public.profiles and related data only.
-- ============================================================================

DO $$
DECLARE
  env_name text;
  is_prod boolean;
BEGIN
  SELECT environment, is_production
  INTO env_name, is_prod
  FROM public.environment_marker
  WHERE id = 1;

  IF env_name IS DISTINCT FROM 'local' OR is_prod IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'BLOCKED: This script must only run on the local UAT database.';
  END IF;
END $$;

-- ── Mock Users / Profiles (valid UUID hex only: 0-9, a-f) ──────────────────
INSERT INTO public.profiles (
  id, email, full_name, first_name, last_name, role, approval_status, is_approved,
  is_active, is_verified, graduation_year, degree, department, current_job_title,
  company_name, location, bio, created_at, updated_at
) VALUES
  ('a1111111-1111-1111-1111-111111111111', 'uat.student@forgecircle.test', 'UAT Student', 'UAT', 'Student', 'student', 'approved', true, true, true, 2025, 'B.Tech', 'Computer Science', NULL, NULL, 'Chennai', 'Mock student for UAT testing.', now(), now()),
  ('a2222222-2222-2222-2222-222222222222', 'uat.alumni@forgecircle.test', 'UAT Alumni', 'UAT', 'Alumni', 'alumni', 'approved', true, true, true, 2020, 'B.Tech', 'Computer Science', 'Software Engineer', 'Google', 'Bangalore', 'Mock alumni for UAT testing.', now(), now()),
  ('a3333333-3333-3333-3333-333333333333', 'uat.employer@forgecircle.test', 'UAT Employer', 'UAT', 'Employer', 'employer', 'approved', true, true, true, NULL, NULL, NULL, 'HR Manager', 'TechCorp India', 'Hyderabad', 'Mock employer for UAT testing.', now(), now()),
  ('a4444444-4444-4444-4444-444444444444', 'uat.admin@forgecircle.test', 'UAT Admin', 'UAT', 'Admin', 'admin', 'approved', true, true, true, 2018, 'MBA', 'Management', 'Operations Lead', 'ForgeCircle', 'Delhi', 'Mock admin for UAT testing.', now(), now()),
  ('a5555555-5555-5555-5555-555555555555', 'uat.mentor@forgecircle.test', 'UAT Mentor', 'UAT', 'Mentor', 'alumni', 'approved', true, true, true, 2019, 'B.Tech', 'Electronics', 'Senior Engineer', 'Intel', 'Bangalore', 'Mock mentor for UAT testing. Available for mentorship.', now(), now()),
  ('a6666666-6666-6666-6666-666666666666', 'uat.pending@forgecircle.test', 'UAT Pending', 'UAT', 'Pending', 'student', 'pending', false, true, false, 2026, 'B.Tech', 'Mechanical', NULL, NULL, 'Mumbai', 'Mock pending approval user.', now(), now()),
  ('a7777777-7777-7777-7777-777777777777', 'uat.rejected@forgecircle.test', 'UAT Rejected', 'UAT', 'Rejected', 'student', 'rejected', false, true, false, 2024, 'B.Tech', 'Civil', NULL, NULL, 'Pune', 'Mock rejected user.', now(), now()),
  ('a8888888-8888-8888-8888-888888888888', 'uat.blocked@forgecircle.test', 'UAT Blocked', 'UAT', 'Blocked', 'alumni', 'approved', true, false, true, 2021, 'B.Tech', 'IT', 'Developer', 'StartupX', 'Chennai', 'Mock blocked/inactive user.', now(), now())
ON CONFLICT (id) DO NOTHING;

-- ── Mentor Profile ─────────────────────────────────────────────────────────
INSERT INTO public.mentor_profiles (
  id, user_id, bio, expertise, max_mentees, is_available, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  'a5555555-5555-5555-5555-555555555555',
  'Experienced engineer offering career guidance in embedded systems and VLSI.',
  ARRAY['Career Growth', 'Embedded Systems', 'VLSI Design'],
  3,
  true,
  now(),
  now()
WHERE EXISTS (
  SELECT 1 FROM public.profiles WHERE id = 'a5555555-5555-5555-5555-555555555555'
);

-- ── Mock Events ───────────────────────────────────────────────────────────
INSERT INTO public.events (
  id, title, description, start_date, end_date, venue, is_virtual, is_published,
  category, max_attendees, slug, event_type, price, price_type, status, is_public,
  registration_required, location, approval_status, is_approved, created_by, user_id,
  created_at, updated_at, has_cost
) VALUES
  ('e1111111-1111-1111-1111-111111111111', 'Alumni Networking Night', 'Free networking event for all alumni to reconnect and share experiences.', now() + interval '7 days', now() + interval '7 days 3 hours', 'Campus Auditorium', false, true, 'Networking', 100, 'alumni-networking-night', 'in_person', 0, 'free', 'published', true, true, 'Chennai', 'approved', true, 'a4444444-4444-4444-4444-444444444444', 'a4444444-4444-4444-4444-444444444444', now(), now(), false),
  ('e2222222-2222-2222-2222-222222222222', 'Mock Paid Workshop: Resume Building', 'Interactive workshop on building standout resumes. Mock payment ₹500.', now() + interval '14 days', now() + interval '14 days 2 hours', 'Virtual Zoom', true, true, 'Workshop', 50, 'resume-building-workshop', 'virtual', 500, 'paid', 'published', true, true, 'Online', 'approved', true, 'a4444444-4444-4444-4444-444444444444', 'a4444444-4444-4444-4444-444444444444', now(), now(), true),
  ('e3333333-3333-3333-3333-333333333333', 'Career Fair 2026', 'Annual placement and career guidance fair with top companies.', now() + interval '21 days', now() + interval '21 days 5 hours', 'Main Hall', false, true, 'Career', 200, 'career-fair-2026', 'hybrid', 0, 'free', 'published', true, true, 'Bangalore', 'approved', true, 'a4444444-4444-4444-4444-444444444444', 'a4444444-4444-4444-4444-444444444444', now(), now(), false),
  ('e4444444-4444-4444-4444-444444444444', 'Past Tech Talk: AI in Industry', 'Recorded session on AI adoption in manufacturing. Event completed.', now() - interval '30 days', now() - interval '30 days 1 hour', 'Virtual', true, true, 'Tech Talk', 150, 'ai-in-industry-tech-talk', 'virtual', 0, 'free', 'completed', true, false, 'Online', 'approved', true, 'a4444444-4444-4444-4444-444444444444', 'a4444444-4444-4444-4444-444444444444', now(), now(), false)
ON CONFLICT (id) DO NOTHING;

-- Event payment settings for the paid event
INSERT INTO public.event_payment_settings (
  event_id, payment_mode, amount, currency, upi_id, bank_account_name,
  bank_account_number, bank_ifsc, bank_name, instructions, created_at, updated_at
)
SELECT
  'e2222222-2222-2222-2222-222222222222',
  'manual',
  500,
  'INR',
  'forgecircle@upi',
  'ForgeCircle Events',
  '1234567890',
  'IFSC0001234',
  'Test Bank',
  'Please mention your email in the UPI note. Mock payments only.',
  now(),
  now()
WHERE EXISTS (
  SELECT 1 FROM public.events WHERE id = 'e2222222-2222-2222-2222-222222222222'
);

-- ── Mock Groups ───────────────────────────────────────────────────────────
INSERT INTO public.groups (
  id, name, description, created_by, is_private, is_admin_only_posts,
  is_approved, approval_status, visibility, alumni_only, created_at, updated_at
) VALUES
  ('b1111111-1111-1111-1111-111111111111', 'CSE Alumni Chapter', 'Official CSE department alumni chapter. Open to all CSE grads.', 'a2222222-2222-2222-2222-222222222222', false, false, true, 'approved', 'public', true, now(), now()),
  ('b2222222-2222-2222-2222-222222222222', 'Chennai Alumni Chapter', 'Local meetup group for alumni based in Chennai.', 'a2222222-2222-2222-2222-222222222222', false, false, true, 'approved', 'public', false, now(), now()),
  ('b3333333-3333-3333-3333-333333333333', 'Career Referrals', 'Share and request job referrals within the alumni network.', 'a2222222-2222-2222-2222-222222222222', false, false, true, 'approved', 'public', false, now(), now()),
  ('b4444444-4444-4444-4444-444444444444', 'Private Moderated Group', 'Admin-moderated private group for select members.', 'a4444444-4444-4444-4444-444444444444', true, true, true, 'approved', 'private', false, now(), now())
ON CONFLICT (id) DO NOTHING;

-- Group members
INSERT INTO public.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at) VALUES
  ('b1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'admin', 'active', now(), now(), now()),
  ('b1111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'member', 'active', now(), now(), now()),
  ('b1111111-1111-1111-1111-111111111111', 'a5555555-5555-5555-5555-555555555555', 'member', 'active', now(), now(), now()),
  ('b2222222-2222-2222-2222-222222222222', 'a2222222-2222-2222-2222-222222222222', 'admin', 'active', now(), now(), now()),
  ('b2222222-2222-2222-2222-222222222222', 'a3333333-3333-3333-3333-333333333333', 'member', 'active', now(), now(), now()),
  ('b3333333-3333-3333-3333-333333333333', 'a2222222-2222-2222-2222-222222222222', 'admin', 'active', now(), now(), now()),
  ('b3333333-3333-3333-3333-333333333333', 'a3333333-3333-3333-3333-333333333333', 'member', 'active', now(), now(), now()),
  ('b4444444-4444-4444-4444-444444444444', 'a4444444-4444-4444-4444-444444444444', 'admin', 'active', now(), now(), now()),
  ('b4444444-4444-4444-4444-444444444444', 'a2222222-2222-2222-2222-222222222222', 'member', 'active', now(), now(), now())
ON CONFLICT (group_id, user_id) DO NOTHING;

-- Group posts
INSERT INTO public.group_posts (id, group_id, user_id, content, title, status, created_at, updated_at) VALUES
  (gen_random_uuid(), 'b1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'Welcome to the CSE Alumni Chapter! Introduce yourself here.', 'Welcome Post', 'published', now(), now()),
  (gen_random_uuid(), 'b3333333-3333-3333-3333-333333333333', 'a3333333-3333-3333-3333-333333333333', 'We are hiring backend engineers at TechCorp. DM for referral!', 'Job Referral: Backend Engineer', 'published', now(), now()),
  (gen_random_uuid(), 'b2222222-2222-2222-2222-222222222222', 'a2222222-2222-2222-2222-222222222222', 'Monthly Chennai meetup this Saturday at 6 PM. RSVP here!', 'Chennai Meetup - June', 'published', now(), now())
ON CONFLICT DO NOTHING;

-- ── Mock Group Campaigns ────────────────────────────────────────────────────
INSERT INTO public.group_campaigns (
  id, group_id, created_by, title, description, goal_amount, currency,
  status, starts_at, ends_at, compliance_disclaimer, allow_anonymous,
  created_at, updated_at
) VALUES
  ('d1111111-1111-1111-1111-111111111111', 'b1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'Scholarship Support 2026', 'Fund scholarships for underprivileged CSE students.', 500000, 'INR', 'active', now(), now() + interval '90 days', 'Manual/mock contribution tracking only. No real payment processed. No tax benefit enabled.', false, now(), now()),
  ('d2222222-2222-2222-2222-222222222222', 'b2222222-2222-2222-2222-222222222222', 'a2222222-2222-2222-2222-222222222222', 'Alumni Meetup Sponsorship', 'Sponsor the annual alumni reunion event.', 100000, 'INR', 'active', now(), now() + interval '60 days', 'Manual/mock contribution tracking only. No real payment processed.', true, now(), now()),
  ('d3333333-3333-3333-3333-333333333333', 'b1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'Lab Equipment Support', 'Upgrade CS lab with new hardware.', 250000, 'INR', 'draft', now(), now() + interval '120 days', 'Manual/mock contribution tracking only. No real payment processed.', false, now(), now())
ON CONFLICT (id) DO NOTHING;

-- Mock contributions
INSERT INTO public.campaign_contributions (
  id, campaign_id, contributor_id, amount, currency, status, is_anonymous,
  donor_note, proof_reference, submitted_at, created_at, updated_at
) VALUES
  (gen_random_uuid(), 'd1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 5000, 'INR', 'payment_submitted', false, 'Happy to support students!', 'UPI-ref-001', now(), now(), now()),
  (gen_random_uuid(), 'd1111111-1111-1111-1111-111111111111', 'a3333333-3333-3333-3333-333333333333', 10000, 'INR', 'admin_verified', false, 'From TechCorp team.', 'UPI-ref-002', now() - interval '2 days', now(), now()),
  (gen_random_uuid(), 'd2222222-2222-2222-2222-222222222222', 'a5555555-5555-5555-5555-555555555555', 2500, 'INR', 'confirmed', false, 'For the reunion!', 'UPI-ref-003', now() - interval '5 days', now(), now()),
  (gen_random_uuid(), 'd1111111-1111-1111-1111-111111111111', 'a5555555-5555-5555-5555-555555555555', 1500, 'INR', 'failed', false, 'Payment failed - retry later.', 'UPI-ref-fail', now() - interval '1 day', now(), now())
ON CONFLICT DO NOTHING;

-- ── Mock Mentorship ───────────────────────────────────────────────────────
INSERT INTO public.mentorship_requests (
  id, mentee_id, mentor_id, status, message, goals, created_at, updated_at
) VALUES
  (gen_random_uuid(), 'a1111111-1111-1111-1111-111111111111', 'a5555555-5555-5555-5555-555555555555', 'pending', 'Hi! I am a final year student interested in embedded systems. Would love your guidance.', 'Learn about embedded career paths and interview prep.', now(), now())
ON CONFLICT DO NOTHING;

-- ── Mock Conversations & Messages (valid UUID hex only) ───────────────────
INSERT INTO public.conversations (id, participant_1, participant_2, last_message_at, created_at, updated_at) VALUES
  ('f1111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', now(), now(), now()),
  ('f2222222-2222-2222-2222-222222222222', 'a1111111-1111-1111-1111-111111111111', 'a5555555-5555-5555-5555-555555555555', now(), now(), now())
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.messages (id, conversation_id, sender_id, content, created_at, recipient_id) VALUES
  (gen_random_uuid(), 'f1111111-1111-1111-1111-111111111111', 'a1111111-1111-1111-1111-111111111111', 'Hey! Thanks for connecting. I saw you work at Google.', now(), 'a2222222-2222-2222-2222-222222222222'),
  (gen_random_uuid(), 'f1111111-1111-1111-1111-111111111111', 'a2222222-2222-2222-2222-222222222222', 'Yes! Happy to chat. What are you looking for?', now(), 'a1111111-1111-1111-1111-111111111111'),
  (gen_random_uuid(), 'f2222222-2222-2222-2222-222222222222', 'a1111111-1111-1111-1111-111111111111', 'Hello mentor, I am interested in embedded systems.', now(), 'a5555555-5555-5555-5555-555555555555'),
  (gen_random_uuid(), 'f2222222-2222-2222-2222-222222222222', 'a5555555-5555-5555-5555-555555555555', 'Great! Let us schedule a session.', now(), 'a1111111-1111-1111-1111-111111111111')
ON CONFLICT DO NOTHING;

-- ── Mock Notifications ────────────────────────────────────────────────────
INSERT INTO public.notifications (
  id, title, message, type, recipient_id, is_read, created_at, updated_at,
  module, type_enum, is_bell_visible
) VALUES
  (gen_random_uuid(), 'Profile Approved', 'Your profile has been approved by the admin.', 'approval', 'a1111111-1111-1111-1111-111111111111', false, now(), now(), 'system', 'system', true),
  (gen_random_uuid(), 'Event Reminder', 'Alumni Networking Night is in 7 days.', 'reminder', 'a2222222-2222-2222-2222-222222222222', false, now(), now(), 'events', 'system', true),
  (gen_random_uuid(), 'New Contribution', 'A new contribution was made to Scholarship Support 2026.', 'campaign', 'a2222222-2222-2222-2222-222222222222', false, now(), now(), 'groups', 'system', true),
  (gen_random_uuid(), 'Mentorship Request', 'You have a new mentorship request from UAT Student.', 'mentorship', 'a5555555-5555-5555-5555-555555555555', false, now(), now(), 'mentorship', 'system', true),
  (gen_random_uuid(), 'New Message', 'UAT Student sent you a message.', 'message', 'a2222222-2222-2222-2222-222222222222', false, now(), now(), 'dm', 'new_message', true)
ON CONFLICT DO NOTHING;

-- ── Verification ─────────────────────────────────────────────────────────
SELECT 'Profiles' AS category, COUNT(*) FROM public.profiles
UNION ALL SELECT 'Events', COUNT(*) FROM public.events
UNION ALL SELECT 'Groups', COUNT(*) FROM public.groups
UNION ALL SELECT 'Group Members', COUNT(*) FROM public.group_members
UNION ALL SELECT 'Group Posts', COUNT(*) FROM public.group_posts
UNION ALL SELECT 'Campaigns', COUNT(*) FROM public.group_campaigns
UNION ALL SELECT 'Contributions', COUNT(*) FROM public.campaign_contributions
UNION ALL SELECT 'Mentorship Requests', COUNT(*) FROM public.mentorship_requests
UNION ALL SELECT 'Conversations', COUNT(*) FROM public.conversations
UNION ALL SELECT 'Messages', COUNT(*) FROM public.messages
UNION ALL SELECT 'Notifications', COUNT(*) FROM public.notifications;
