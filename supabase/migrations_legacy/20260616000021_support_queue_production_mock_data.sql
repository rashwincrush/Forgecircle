-- ============================================================================
-- Support Queue — Production-Level Mock Data (Self-Contained)
-- Date: 2026-06-16
-- Scope: Create support schema if missing, then insert realistic mock data.
-- ============================================================================

begin;

-- ============================================================================
-- 1. SCHEMA SETUP (idempotent — safe to re-run)
-- ============================================================================

CREATE SEQUENCE IF NOT EXISTS public.support_ticket_number_seq
  START WITH 1 INCREMENT BY 1 NO MAXVALUE NO CYCLE;

CREATE TABLE IF NOT EXISTS public.support_tickets (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_number text NOT NULL UNIQUE,
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  role_at_creation text NOT NULL,
  page text NOT NULL DEFAULT '/',
  module text,
  ticket_type text NOT NULL CHECK (ticket_type IN ('bug','feature','improvement','question','access_issue','payment_issue','data_issue','other')),
  severity text NOT NULL DEFAULT 'medium' CHECK (severity IN ('low','medium','high','critical')),
  subject text NOT NULL,
  description text NOT NULL,
  screenshot_path text,
  diagnostics jsonb NOT NULL DEFAULT '{}',
  status text NOT NULL DEFAULT 'open' CHECK (status IN ('open','in_progress','waiting_user','resolved','closed','spam')),
  assigned_to uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  admin_notes text,
  resolution_reason text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  resolved_at timestamptz
);

CREATE TABLE IF NOT EXISTS public.support_ticket_messages (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  sender_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  sender_role text NOT NULL CHECK (sender_role IN ('user','admin','system')),
  body text NOT NULL,
  is_internal boolean NOT NULL DEFAULT false,
  attachment_paths text[] NOT NULL DEFAULT '{}',
  created_at timestamptz NOT NULL DEFAULT now()
);

CREATE TABLE IF NOT EXISTS public.support_ticket_status_history (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  ticket_id uuid NOT NULL REFERENCES public.support_tickets(id) ON DELETE CASCADE,
  changed_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE SET NULL,
  old_status text,
  new_status text NOT NULL CHECK (new_status IN ('open','in_progress','waiting_user','resolved','closed','spam')),
  reason text,
  created_at timestamptz NOT NULL DEFAULT now()
);

-- ============================================================================
-- 2. HELPER: Resolve user IDs from auth.users by email
-- ============================================================================
DO $$
DECLARE
  v_super_admin_id uuid;
  v_admin_id       uuid;
  v_alumni_id      uuid;
  v_alumni2_id     uuid;
  v_student_id     uuid;
  v_student2_id    uuid;
  v_employer_id    uuid;
BEGIN
  SELECT id INTO v_super_admin_id FROM auth.users WHERE email = 'ashwinproject2024@gmail.com';
  SELECT id INTO v_admin_id       FROM auth.users WHERE email = 'rashwin.kumar0120@gmail.com';
  SELECT id INTO v_alumni_id      FROM auth.users WHERE email = 'forgeash320@gmail.com';
  SELECT id INTO v_alumni2_id     FROM auth.users WHERE email = 'forgeashtech924@gmail.com';
  SELECT id INTO v_student_id    FROM auth.users WHERE email = 'forgeashtech@gmail.com';
  SELECT id INTO v_student2_id   FROM auth.users WHERE email = 'forgeashtechnologies@gmail.com';
  SELECT id INTO v_employer_id   FROM auth.users WHERE email = 'forgeash83@gmail.com';

  -- Skip if no users found (e.g. fresh empty db)
  IF v_alumni_id IS NULL THEN
    RAISE NOTICE 'No canonical users found. Skipping mock data insertion.';
    RETURN;
  END IF;

  -- ==========================================================================
  -- 3. TICKETS: Critical / High severity
  -- ==========================================================================

  INSERT INTO public.support_tickets (ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, status, assigned_to, admin_notes, created_at, updated_at) VALUES
    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/alumni-giving', 'alumni_giving', 'payment_issue', 'critical',
     'Payment failed twice for alumni giving campaign — card charged but no receipt',
     'I tried donating to the "Class of 2015 Reunion Fund" campaign twice. Both times my card was charged (₹5,000 each) but I never received a confirmation email or receipt. My bank shows two pending transactions. I need this resolved urgently as I need the receipt for tax purposes.',
     'open', v_admin_id, 'Escalated to finance team. Need to verify Stripe webhook logs.', now() - interval '2 hours', now() - interval '2 hours'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/profile', 'profile', 'data_issue', 'high',
     'All my profile data (skills, experience, education) disappeared after last update',
     'I updated my profile yesterday to add my internship at Google. After clicking "Save", all my previously entered data — 3 past jobs, 5 skills, and my education history — vanished. The page now shows only my name and email. This is extremely frustrating as I spent hours filling this out.',
     'in_progress', v_admin_id, 'Investigating potential race condition in profile save. Backup from 48h ago available.', now() - interval '6 hours', now() - interval '1 hour'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_employer_id, 'employer', '/jobs/post', 'jobs', 'access_issue', 'high',
     'Employer account cannot post jobs — "Access Denied" error despite approved status',
     'My company account (TechVenture Inc.) was approved by the admin 3 days ago. However, every time I try to post a new job, I get an "Access Denied" red toast notification. I have tried different browsers and cleared cache. I have 3 positions I urgently need to fill before our hiring freeze next week.',
     'waiting_user', v_admin_id, 'Requested user to verify employer verification document upload.', now() - interval '1 day', now() - interval '4 hours'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni2_id, 'alumni', '/profile/security', 'auth', 'access_issue', 'critical',
     'Received 5 login attempt emails from IP in Russia — I am in Bangalore',
     'At 3:47 AM IST, I received 5 consecutive "Failed login attempt" emails. The IP address listed is 185.220.101.xxx which traces to Moscow, Russia. I have 2FA enabled. I immediately changed my password but want the security team to investigate if there was a breach attempt on the platform itself.',
     'in_progress', v_super_admin_id, 'Security audit initiated. Checking auth logs for same IP pattern across other accounts.', now() - interval '12 hours', now() - interval '30 minutes');

  -- ==========================================================================
  -- 4. TICKETS: Medium severity
  -- ==========================================================================

  INSERT INTO public.support_tickets (ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, status, created_at, updated_at) VALUES
    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/mentorship', 'mentorship', 'bug', 'medium',
     'Mentorship "Find Mentors" filter shows "No mentors available" for Software Engineering',
     'When I go to the Mentorship Hub and select "Software Engineering" from the skills filter, it shows "No mentors available" even though I can see at least 3 alumni with that skill in the directory. The filter seems broken. I have tried Chrome, Safari, and Firefox — same result.',
     'open', now() - interval '3 days', now() - interval '3 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/events/123', 'events', 'bug', 'medium',
     'RSVPd for "Annual Alumni Meetup 2026" but not showing in "My Events"',
     'I clicked "Attend" on the Annual Alumni Meetup event page. The button changed to "Attending" and I got a toast confirmation. But when I go to My Events (via profile), it does not appear. The event is in 2 weeks and I need to book travel. I tried refreshing and logging out/back in.',
     'open', now() - interval '2 days', now() - interval '2 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/groups/abc', 'groups', 'bug', 'medium',
     'Cannot invite members to my "Bangalore Alumni Chapter" group',
     'I am the admin of the Bangalore Alumni Chapter group (47 members). Since yesterday, clicking "Invite Members" opens the modal but the "Send Invites" button is permanently disabled even after selecting users from the list. No console errors visible. This is blocking our event planning.',
     'waiting_user', now() - interval '4 days', now() - interval '1 day'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/news/xyz', 'news', 'bug', 'medium',
     'Featured image on news article "New CS Building Inauguration" returns 404',
     'The news article about the new CS building shows a broken image icon instead of the photo. The image URL in the network tab returns 404. Other news articles load images fine. I am on mobile Safari iOS 17. This makes the article look unprofessional, especially since it is pinned to the top.',
     'open', now() - interval '5 days', now() - interval '5 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student2_id, 'student', '/jobs/alerts', 'jobs', 'bug', 'medium',
     'Job alert emails consistently landing in Gmail spam folder',
     'I set up job alerts for "Software Engineering Intern" and "Data Science" roles. The emails arrive daily but always in my Gmail spam folder. I have marked them as "Not Spam" multiple times. The sender appears as "noreply@forgecircle.in" with a generic subject. Could DKIM/SPF records be misconfigured?',
     'in_progress', v_admin_id, 'IT team checking DNS records. May need to update SPF/DKIM.', now() - interval '1 week', now() - interval '2 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/directory', 'directory', 'improvement', 'medium',
     'Directory search should support exact phrase matching with quotes',
     'When I search for "machine learning" in the directory, results include people who just have "learning" in their bio (e.g., "lifelong learning enthusiast"). This is frustrating. I would like exact phrase matching when I use quotes, similar to Google. This would make networking much more efficient.',
     'open', now() - interval '1 week', now() - interval '1 week');

  -- ==========================================================================
  -- 5. TICKETS: Low severity / Feature requests
  -- ==========================================================================

  INSERT INTO public.support_tickets (ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, status, created_at, updated_at) VALUES
    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/dashboard', 'dashboard', 'feature', 'low',
     'Feature request: Dark mode for late-night study sessions',
     'I use the platform mostly at night to browse jobs and events. The current light theme is very bright. A dark mode toggle would be amazing. Many of my classmates have requested this too. Even a simple gray background would help reduce eye strain.',
     'open', now() - interval '2 weeks', now() - interval '2 weeks'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/dashboard', 'general', 'feature', 'low',
     'Feature request: Native iOS/Android app for push notifications',
     'I miss important event announcements because I do not check email frequently. A mobile app with push notifications for events, job alerts, and mentorship requests would significantly improve engagement. Happy to beta test if available.',
     'open', now() - interval '3 weeks', now() - interval '3 weeks'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_employer_id, 'employer', '/directory', 'directory', 'feature', 'low',
     'Feature request: Export alumni directory contacts to CSV for recruiting outreach',
     'As a hiring manager, I would love to export a filtered list of alumni (e.g., 2018-2022 CS graduates) to a CSV with names, emails, and LinkedIn URLs. This would let me import them into our ATS (Greenhouse) for outreach campaigns. Obviously this should respect privacy settings.',
     'waiting_user', now() - interval '10 days', now() - interval '2 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student2_id, 'student', '/events', 'events', 'feature', 'low',
     'Feature request: Add "Add to Google Calendar" button on event pages',
     'Right now I have to manually copy event details to my Google Calendar. An "Add to Calendar" button (.ics file or Google Calendar deep link) would save time and reduce no-shows. Many other event platforms have this.',
     'open', now() - interval '4 weeks', now() - interval '4 weeks'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni2_id, 'alumni', '/profile', 'profile', 'feature', 'low',
     'Feature request: Gamification badges for mentorship hours, donations, event attendance',
     'It would be motivating to have achievement badges on our profiles — e.g., "Mentor of the Month" (10+ hours), "Generous Donor" (₹50K+), "Event Regular" (attended 5+ events). This would increase platform engagement and give alumni recognition for contributing back.',
     'open', now() - interval '5 weeks', now() - interval '5 weeks');

  -- ==========================================================================
  -- 6. TICKETS: Resolved / Closed
  -- ==========================================================================

  INSERT INTO public.support_tickets (ticket_number, user_id, role_at_creation, page, module, ticket_type, severity, subject, description, status, resolution_reason, resolved_at, created_at, updated_at) VALUES
    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/login', 'auth', 'bug', 'medium',
     'Cannot login with LinkedIn — redirects back to login page with no error',
     'When I click "Login with LinkedIn", it opens the LinkedIn auth popup, I grant permission, then it redirects back to the Forgecircle login page. No error message, no toast, just the same login form. I have tried incognito mode and two different LinkedIn accounts.',
     'resolved', 'OAuth redirect URL mismatch after domain migration. Updated Supabase auth settings.', now() - interval '3 days', now() - interval '5 days', now() - interval '3 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni_id, 'alumni', '/profile', 'profile', 'data_issue', 'high',
     'Duplicate account created — same email registered twice with different data',
     'I somehow have two accounts: one created via Google login and one via direct email signup, both using the same email (forgeash320@gmail.com). They have different profile data. I need them merged so I do not lose my event registrations and mentorship history.',
     'resolved', 'Merged accounts using admin data merge tool. Kept Google-linked account as primary.', now() - interval '1 week', now() - interval '2 weeks', now() - interval '1 week'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student2_id, 'student', '/dashboard', 'general', 'other', 'low',
     'Test — please ignore',
     'This is just a test ticket to see how the support system works. Please ignore and close.',
     'closed', 'User-initiated test. No action needed.', now() - interval '2 weeks', now() - interval '2 weeks', now() - interval '2 weeks'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_employer_id, 'employer', '/messages', 'messaging', 'bug', 'medium',
     'Message notifications show wrong sender name — shows my own name instead of recipient',
     'In the notification bell dropdown, when I receive a new message, the sender name shows as "You" instead of the actual sender. For example, when Priya Sharma messages me, the notification says "You sent a message" instead of "Priya Sharma sent a message". Very confusing.',
     'resolved', 'Fixed notification template variable substitution in messaging service.', now() - interval '4 days', now() - interval '1 week', now() - interval '4 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/jobs', 'jobs', 'other', 'low',
     'URGENT: Make money fast!!! Click here!!!',
     'Hey admin, I found an amazing opportunity to make ₹50,000/week working from home. You should add this to the job board. Visit www.scam-link-xyz.com for details!!!',
     'spam', 'Spam / scam content. User warned via email.', now() - interval '3 days', now() - interval '3 days', now() - interval '3 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_admin_id, 'admin', '/admin/settings', 'admin_console', 'bug', 'critical',
     'Admin console crashes with white screen when loading Analytics tab',
     'Since this morning, clicking the Analytics tab in Admin Settings results in a completely blank white screen. Browser console shows: "TypeError: Cannot read properties of undefined (reading map)" at ChartComponent.jsx:47. This is blocking our daily metrics review.',
     'in_progress', v_super_admin_id, now() - interval '30 minutes', now() - interval '30 minutes'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_admin_id, 'admin', '/admin/email-templates', 'email', 'bug', 'high',
     'Bulk email to 1,200 alumni stuck at "Sending..." for 4 hours',
     'I scheduled a bulk email campaign ("Summer Reunion Invitation") to all alumni at 9:00 AM. The status still shows "Sending 0 of 1,247" after 4 hours. No error visible. Our event RSVP deadline is tomorrow. Need to know if emails were actually sent or if I need to resend manually.',
     'open', v_admin_id, now() - interval '4 hours', now() - interval '4 hours'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_student_id, 'student', '/mentorship', 'mentorship', 'bug', 'medium',
     'Mentorship request form times out after clicking "Send Request"',
     'When I fill out the mentorship request form and click "Send Request", the button shows a spinner for ~30 seconds then returns to normal with no confirmation. No toast, no redirect. I have tried 3 times and now worry the mentor received 3 duplicate requests. This is embarrassing.',
     'open', now() - interval '1 day', now() - interval '1 day'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_alumni2_id, 'alumni', '/groups', 'groups', 'improvement', 'low',
     'Group member list should show online/offline status indicators',
     'It would be helpful to see which group members are currently online, similar to Slack or Discord. A simple green dot would suffice. This would make real-time collaboration on group projects much smoother.',
     'open', now() - interval '6 days', now() - interval '6 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_admin_id, 'admin', '/admin/csv', 'data_tools', 'bug', 'medium',
     'CSV export shows garbled text for names with diacritics (é, ñ, ü)',
     'When exporting the alumni directory to CSV, names like "José García" and "François Müller" appear as "Jos├⌐ Garc├¡a" and "Fran├ºois M├╝ller" in Excel. This suggests an encoding issue — the file is likely UTF-8 without BOM, which Excel opens as ASCII by default.',
     'resolved', 'Added UTF-8 BOM (Byte Order Mark) to CSV exports. Excel now correctly interprets special characters.', now() - interval '5 days', now() - interval '2 weeks', now() - interval '5 days'),

    ('SUP-' || LPAD(nextval('public.support_ticket_number_seq')::text, 5, '0'), v_employer_id, 'employer', '/jobs', 'jobs', 'bug', 'medium',
     'Job posting shows "Draft" status even after clicking "Publish"',
     'I created a job posting for "Senior React Developer" and clicked "Publish". It showed a success toast saying "Job published successfully". But when I go to My Jobs, it shows status "Draft" instead of "Active". I tried publishing again — same result.',
     'waiting_user', v_admin_id, now() - interval '2 days', now() - interval '5 hours');

  -- ==========================================================================
  -- 7. MESSAGES: Conversation threads
  -- ==========================================================================

  -- Payment failure thread
  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, created_at)
  SELECT id, v_alumni_id, 'user', 'Update: My bank confirmed both transactions are now settled. Please issue a refund for the duplicate charge and send me the receipt for the first one. Urgently needed for tax filing deadline next week.', now() - interval '1 hour'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Payment failed%';

  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, is_internal, created_at)
  SELECT id, v_admin_id, 'admin', 'Internal: Verified in Stripe dashboard — two charges of ₹5,000. First charge succeeded (ch_3Pxxxxx). Second charge is a duplicate (ch_3Pyyyyy). Requesting refund via Stripe dashboard. Receipt for first charge attached to user profile.', true, now() - interval '30 minutes'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Payment failed%';

  -- Data loss thread
  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, created_at)
  SELECT id, v_student_id, 'user', 'I also noticed that my profile photo is still there, but my LinkedIn URL and portfolio link are also gone. Basically everything under "Professional Details" section disappeared.', now() - interval '5 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%profile data%';

  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, created_at)
  SELECT id, v_admin_id, 'admin', 'Thank you for the additional details. We have identified a bug in the profile save handler where nested arrays (skills, experience, education) are not being merged correctly during partial updates. We are restoring your data from a backup taken 48 hours ago. You will receive an email confirmation once complete.', now() - interval '3 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%profile data%';

  -- Security thread
  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, created_at)
  SELECT id, v_alumni2_id, 'user', 'Update: I have now enabled app-based 2FA (Google Authenticator) instead of SMS. Also changed my password again with a 20-character random string. Please let me know the outcome of the security audit.', now() - interval '8 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%suspicious login%';

  INSERT INTO public.support_ticket_messages (ticket_id, sender_id, sender_role, body, is_internal, created_at)
  SELECT id, v_super_admin_id, 'admin', 'Security audit: The IP 185.220.101.xxx appears in 12 other failed login attempts across 8 different accounts, all between 3:00-4:00 AM IST. Pattern suggests credential stuffing attack using leaked passwords. We have blacklisted the IP and sent password reset recommendations to affected users. No successful breaches detected.', true, now() - interval '6 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%suspicious login%';

  -- ==========================================================================
  -- 8. STATUS HISTORY: Ticket lifecycle
  -- ==========================================================================

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_student_id, null, 'open', 'Ticket created automatically from user report.', now() - interval '6 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%profile data%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_admin_id, 'open', 'in_progress', 'Assigned to engineering. Investigating race condition in profile save handler.', now() - interval '5 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%profile data%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_alumni_id, null, 'open', 'User reported duplicate accounts via support form.', now() - interval '2 weeks'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Duplicate account%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_admin_id, 'open', 'in_progress', 'Verified two accounts with same email. Initiating data merge.', now() - interval '2 weeks + 2 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Duplicate account%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_admin_id, 'in_progress', 'resolved', 'Accounts merged successfully. Primary account: Google-linked. All event registrations and mentorship history preserved.', now() - interval '1 week'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Duplicate account%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_employer_id, null, 'open', 'Employer cannot access job posting feature.', now() - interval '1 day'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Access Denied%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_admin_id, 'open', 'waiting_user', 'Requested employer to re-upload verification document. Previous upload may have been rejected.', now() - interval '4 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Access Denied%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_employer_id, null, 'open', 'Job posting stuck in Draft status after Publish.', now() - interval '2 days'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Job posting shows%';

  INSERT INTO public.support_ticket_status_history (ticket_id, changed_by, old_status, new_status, reason, created_at)
  SELECT id, v_admin_id, 'open', 'waiting_user', 'Need to verify if employer has completed company verification. Publishing is gated until verification is approved.', now() - interval '5 hours'
  FROM public.support_tickets WHERE ticket_number LIKE 'SUP-%' AND subject LIKE '%Job posting shows%';

END $$;

commit;
