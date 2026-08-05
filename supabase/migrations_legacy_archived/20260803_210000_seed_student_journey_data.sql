-- ============================================================
-- Migration: Seed Real Data for Student Journey UI/UX Test (v2)
-- Date: 2026-08-03
-- ============================================================

DO $$ DECLARE
  v_tenant uuid := '00000000-0000-0000-0000-000000000001';
  v_student uuid := 'b98e76ce-ab53-450c-8582-32c2007c2db7';
BEGIN

-- ── 1. Departments ──
INSERT INTO public.departments (id, tenant_id, name, code, is_active)
SELECT gen_random_uuid(), v_tenant, 'Marine Engineering', 'ME', true
WHERE NOT EXISTS (SELECT 1 FROM public.departments WHERE name='Marine Engineering' LIMIT 1);

INSERT INTO public.departments (id, tenant_id, name, code, is_active)
SELECT gen_random_uuid(), v_tenant, 'Computer Science', 'CS', true
WHERE NOT EXISTS (SELECT 1 FROM public.departments WHERE name='Computer Science' LIMIT 1);

UPDATE public.profiles SET department_id = (SELECT id FROM public.departments WHERE name='Marine Engineering' LIMIT 1)
WHERE id = v_student;

-- ── 2. Student placement profile ──
INSERT INTO public.student_placement_profiles (tenant_id, user_id, cgpa, graduation_year, course, branch, is_active, backlog_status, certifications)
SELECT v_tenant, v_student, 8.2, 2026, 'B.Tech', 'Marine Engineering', true, 'none', '["AWS Certified","Docker","Kubernetes"]'::jsonb
WHERE NOT EXISTS (SELECT 1 FROM public.student_placement_profiles WHERE user_id=v_student);

-- ── 3. Resume profile ──
INSERT INTO public.resume_profiles (tenant_id, user_id, skills, desired_industries, preferred_locations, profile_summary, visibility)
SELECT v_tenant, v_student,
  '["JavaScript","React","Node.js","Python","SQL","Docker"]'::jsonb,
  ARRAY['Maritime','Technology','Software'],
  ARRAY['Mumbai','Bangalore','Remote'],
  'Final year Marine Engineering student passionate about software development',
  'visible'
WHERE NOT EXISTS (SELECT 1 FROM public.resume_profiles WHERE user_id=v_student);

-- ── 4. Mentor profiles + availability ──
UPDATE public.profiles SET is_available_for_mentorship = true
WHERE id IN (
  SELECT id FROM public.profiles
  WHERE role = 'alumni' AND approval_status = 'approved' AND is_deleted = false
  LIMIT 3
);

INSERT INTO public.mentor_profiles (tenant_id, user_id, is_active, expertise, max_mentees, rating, total_sessions, bio)
SELECT v_tenant, p.id, true, '["Career Guidance","Industry Mentorship","Technical Skills"]', 5, 4.5, 12, 'Experienced professional available for mentorship'
FROM public.profiles p
WHERE p.role = 'alumni' AND p.approval_status = 'approved' AND p.is_deleted = false
  AND p.is_available_for_mentorship = true
  AND NOT EXISTS (SELECT 1 FROM public.mentor_profiles mp WHERE mp.user_id = p.id)
LIMIT 3;

-- ── 5. Placement drives ──
INSERT INTO public.placement_drives (tenant_id, name, description, starts_at, ends_at, status, created_by)
SELECT v_tenant, 'Campus Placement Drive 2026', 'Annual campus placement drive for final year students', now(), now() + interval '30 days', 'open', v_student
WHERE NOT EXISTS (SELECT 1 FROM public.placement_drives WHERE name='Campus Placement Drive 2026');

INSERT INTO public.placement_drives (tenant_id, name, description, starts_at, ends_at, status, created_by)
SELECT v_tenant, 'Maritime Industry Drive', 'Specialized drive for marine engineering graduates', now(), now() + interval '15 days', 'open', v_student
WHERE NOT EXISTS (SELECT 1 FROM public.placement_drives WHERE name='Maritime Industry Drive');

-- ── 6. Events ──
INSERT INTO public.events (tenant_id, title, description, start_date, end_date, is_published, approval_status, event_type, location, created_by)
SELECT v_tenant, 'Career Fair 2026', 'Annual career fair with top employers', now() + interval '7 days', now() + interval '8 days', true, 'approved', 'career_fair', 'Campus Auditorium', v_student
WHERE NOT EXISTS (SELECT 1 FROM public.events WHERE title='Career Fair 2026');

INSERT INTO public.events (tenant_id, title, description, start_date, end_date, is_published, approval_status, event_type, location, created_by)
SELECT v_tenant, 'Alumni Meetup', 'Networking event with alumni', now() + interval '14 days', now() + interval '15 days', true, 'approved', 'networking', 'Convention Center', v_student
WHERE NOT EXISTS (SELECT 1 FROM public.events WHERE title='Alumni Meetup');

INSERT INTO public.events (tenant_id, title, description, start_date, end_date, is_published, approval_status, event_type, location, created_by)
SELECT v_tenant, 'Technical Workshop: Docker & Kubernetes', 'Hands-on workshop on containerization', now() + interval '3 days', now() + interval '3 days' + interval '4 hours', true, 'approved', 'workshop', 'Lab 101', v_student
WHERE NOT EXISTS (SELECT 1 FROM public.events WHERE title='Technical Workshop: Docker & Kubernetes');

-- ── 7. Groups ──
INSERT INTO public.groups (tenant_id, name, description, is_private, is_archived, is_approved, approval_status, alumni_only, created_by)
SELECT v_tenant, 'Marine Engineering Students', 'Group for marine engineering students', false, false, true, 'approved', false, v_student
WHERE NOT EXISTS (SELECT 1 FROM public.groups WHERE name='Marine Engineering Students');

INSERT INTO public.groups (tenant_id, name, description, is_private, is_archived, is_approved, approval_status, alumni_only, created_by)
SELECT v_tenant, 'Placement Preparation 2026', 'Group for placement preparation and interview tips', false, false, true, 'approved', false, v_student
WHERE NOT EXISTS (SELECT 1 FROM public.groups WHERE name='Placement Preparation 2026');

-- ── 8. Notifications ──
INSERT INTO public.notifications (tenant_id, user_id, channel, notification_type, title, body, status, is_read)
SELECT v_tenant, v_student, 'in_app', 'job_match', 'New Job Match', 'A new job matching your profile has been posted', 'sent', false
WHERE NOT EXISTS (SELECT 1 FROM public.notifications WHERE user_id=v_student LIMIT 1);

INSERT INTO public.notifications (tenant_id, user_id, channel, notification_type, title, body, status, is_read)
SELECT v_tenant, v_student, 'in_app', 'event_reminder', 'Event Reminder', 'Career Fair 2026 starts in 7 days', 'sent', false
WHERE NOT EXISTS (SELECT 1 FROM public.notifications WHERE user_id=v_student AND notification_type='event_reminder' LIMIT 1);

INSERT INTO public.notifications (tenant_id, user_id, channel, notification_type, title, body, status, is_read, read_at)
SELECT v_tenant, v_student, 'in_app', 'mentorship', 'Mentorship Update', 'Your mentorship request has been reviewed', 'sent', true, now()
WHERE NOT EXISTS (SELECT 1 FROM public.notifications WHERE user_id=v_student AND notification_type='mentorship' LIMIT 1);

-- ── 9. Job bookmarks ──
INSERT INTO public.job_bookmarks (tenant_id, job_id, user_id)
SELECT v_tenant, j.id, v_student
FROM public.jobs j
WHERE j.is_active = true AND j.approval_status = 'approved'
LIMIT 2
ON CONFLICT (job_id, user_id) DO NOTHING;

-- ── 10. Privacy preferences ──
INSERT INTO public.privacy_preferences (tenant_id, user_id, show_profile_in_directory, show_contact_info, show_email, allow_mentorship_requests, allow_job_alerts, data_processing_consent)
SELECT v_tenant, v_student, true, true, true, true, true, true
WHERE NOT EXISTS (SELECT 1 FROM public.privacy_preferences WHERE user_id=v_student);

-- ── 11. Connections ──
INSERT INTO public.connections (tenant_id, requester_id, recipient_id, status)
SELECT v_tenant, v_student, p.id, 'accepted'
FROM public.profiles p
WHERE p.role = 'alumni' AND p.approval_status = 'approved' AND p.id != v_student
LIMIT 2
ON CONFLICT DO NOTHING;

-- ── 12. Update student profile completeness fields ──
UPDATE public.profiles SET
  headline = 'Final Year Marine Engineering Student | Aspiring Software Developer',
  bio = 'Passionate about technology and marine engineering. Looking for opportunities in software development.',
  about = 'Final year student at ForgeCircle Institute. Skilled in JavaScript, React, and Python.',
  location = 'Mumbai',
  industry = 'Technology',
  linkedin_url = 'https://linkedin.com/in/kiran-student',
  phone = '+91 98765 43210'
WHERE id = v_student;

END $$;

NOTIFY pgrst, 'reload schema';
