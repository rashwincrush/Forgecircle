-- ============================================================================
-- Help & Feedback OS -- Batch 2: Support Articles Dev Seed
-- Date: 2026-06-13
-- Scope: Seed published support_articles for dev UAT.
-- No AI. No institutional policy answers.
-- ============================================================================

BEGIN;

-- Only insert if table exists and is empty (idempotent for dev)
INSERT INTO public.support_articles (
  slug, title, content, module, allowed_roles, tags, sort_order, is_published, created_by, updated_by
)
SELECT * FROM (VALUES
  ('how-to-report-issue', 'How to Report an Issue',
   'If you encounter a bug or have feedback, open the Help & Feedback widget from the bottom-right corner. Choose the Report tab, select the issue type, and describe what happened. Include steps to reproduce if possible. Our team will review and respond through your ticket.',
   'help', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['bug','report','issue','help']::text[], 1, true, NULL::uuid, NULL::uuid),

  ('how-to-update-profile', 'How to Update Your Profile',
   'Go to /profile to view and edit your profile. You can update your bio, photo, education, work experience, and contact preferences. Keeping your profile current helps alumni find and connect with you.',
   'profile', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['profile','update','settings']::text[], 2, true, NULL::uuid, NULL::uuid),

  ('how-to-register-event', 'How to Register for an Event',
   'Browse upcoming events at /events. Click an event card to view details. If registration is open and you meet eligibility, click Register. Some events may require payment verification before confirmation.',
   'events', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['events','register','rsvp']::text[], 3, true, NULL::uuid, NULL::uuid),

  ('how-to-apply-job', 'How to Apply for a Job',
   'Visit /jobs to explore open positions. Use filters to narrow by department, location, and experience. Click a job to view the full description and requirements, then click Apply. Track your applications in My Applications.',
   'jobs', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['jobs','apply','career']::text[], 4, true, NULL::uuid, NULL::uuid),

  ('how-to-view-applications', 'How to View Job Applications',
   'Alumni and students can view submitted applications under My Applications. Employers can review applicants for their posted jobs under the Employer Dashboard. Admins can see all applications from the Admin Console.',
   'jobs', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['jobs','applications','tracking']::text[], 5, true, NULL::uuid, NULL::uuid),

  ('how-to-use-mentorship', 'How to Use Mentorship',
   'Navigate to /mentorship to browse mentors or request mentorship. Students can send mentorship requests to alumni mentors. Mentors can manage requests and schedule sessions through the Mentorship Dashboard.',
   'mentorship', ARRAY['alumni','student','admin','super_admin']::text[],
   ARRAY['mentorship','guide','mentor']::text[], 6, true, NULL::uuid, NULL::uuid),

  ('how-to-join-group', 'How to Join a Group',
   'Go to /groups to discover communities. Click a group to view its purpose and rules. Click Join to become a member. Group admins may need to approve your request depending on the group settings.',
   'groups', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['groups','community','join']::text[], 7, true, NULL::uuid, NULL::uuid),

  ('how-to-check-notifications', 'How to Check Notifications',
   'Notifications appear in the top-right bell icon. Click it to see recent updates about events, jobs, messages, approvals, and system alerts. Unread notifications are highlighted.',
   'notifications', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['notifications','alerts','updates']::text[], 8, true, NULL::uuid, NULL::uuid),

  ('how-to-contact-admin', 'How to Contact Support',
   'Use the Help & Feedback widget at the bottom-right. Choose the Report tab and submit a ticket. For urgent access issues, select Access Issue as the type. An admin will review and reply through your ticket thread.',
   'help', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['contact','support','admin']::text[], 9, true, NULL::uuid, NULL::uuid),

  ('how-to-track-tickets', 'How to Track Support Tickets',
   'Open the Help & Feedback widget and go to the Tickets tab. You will see all your submitted tickets with current status. Click a ticket to view its details, messages, and status history.',
   'help', ARRAY['alumni','student','employer','admin','super_admin']::text[],
   ARRAY['tickets','support','tracking']::text[], 10, true, NULL::uuid, NULL::uuid)
) AS v(slug, title, content, module, allowed_roles, tags, sort_order, is_published, created_by, updated_by)
WHERE NOT EXISTS (
  SELECT 1 FROM public.support_articles WHERE slug = v.slug
);

COMMIT;
