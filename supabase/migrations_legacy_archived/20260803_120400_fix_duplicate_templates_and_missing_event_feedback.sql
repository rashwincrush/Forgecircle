-- ============================================================================
-- Migration: fix_duplicate_templates_and_missing_event_feedback
-- Created: 2026-08-03
-- Purpose: (1) Create the missing event_feedback_submitted email template
--          that emailService.js references but didn't exist in the DB.
--          (2) Deactivate 6 duplicate email templates, keeping the canonical
--          key for each. (3) Approve admin_digest_summary (was unapproved).
-- ============================================================================

-- 1. Create missing event_feedback_submitted template
INSERT INTO public.email_templates (template_key, subject, html_body, text_body, from_email, from_name, category, is_active, is_approved, version, locale, is_rtl, tenant_id)
VALUES (
  'event_feedback_submitted',
  'New feedback for {{event_title}}',
  '<!DOCTYPE html><html><head><meta charset="UTF-8"><title>Event Feedback</title><style>body{font-family:Inter,Arial,sans-serif;max-width:600px;margin:0 auto;padding:20px;line-height:1.6}.header{background:linear-gradient(135deg,#0ea5e9,#0284c7);padding:32px;text-align:center;border-radius:12px 12px 0 0}.header h1{color:#fff;margin:0;font-size:24px}.content{padding:32px;background:#fff;border-radius:0 0 12px 12px;box-shadow:0 2px 12px rgba(0,0,0,0.08)}.info-box{background:#f0f9ff;border-left:4px solid #0ea5e9;padding:16px 20px;border-radius:8px;margin:16px 0}.btn{display:inline-block;background:#0ea5e9;color:#fff!important;text-decoration:none;padding:12px 28px;border-radius:8px;font-weight:600;margin:16px 0}.footer{text-align:center;padding:16px;color:#94a3b8;font-size:13px}</style></head><body><div class="header"><h1>New Event Feedback</h1></div><div class="content"><p>Hi {{organizer_name}},</p><p><strong>{{attendee_name}}</strong> has submitted feedback for your event:</p><div class="info-box"><p><strong>Event:</strong> {{event_title}}</p><p><strong>Date:</strong> {{event_date}}</p></div><p>Review the feedback to improve future events.</p><a href="{{feedback_url}}" class="btn">View Feedback</a></div><div class="footer"><p>Forgecircle Alumni Network</p><p>You received this email because you organized this event.</p></div></body></html>',
  'Hi {{organizer_name}},

{{attendee_name}} has submitted feedback for your event "{{event_title}}" ({{event_date}}).

View feedback: {{feedback_url}}

Forgecircle Alumni Network',
  'noreply@forgecircle.in',
  'Forgecircle Alumni Network',
  'events',
  true,
  true,
  1,
  'en',
  false,
  '00000000-0000-0000-0000-000000000001'::uuid
)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_body = EXCLUDED.html_body,
  text_body = EXCLUDED.text_body,
  category = 'events',
  is_active = true,
  is_approved = true,
  updated_at = now();

-- 2. Deactivate duplicate templates (keep canonical key)
UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key = 'jobs_approved'
  AND EXISTS (SELECT 1 FROM email_templates WHERE template_key = 'job_approved' AND is_active = true);

UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key = 'jobs_rejected'
  AND EXISTS (SELECT 1 FROM email_templates WHERE template_key = 'job_rejected' AND is_active = true);

UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key = 'event_deleted';

UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key = 'jobs_application_status_changed'
  AND EXISTS (SELECT 1 FROM email_templates WHERE template_key = 'application_status_update' AND is_active = true);

UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key IN ('jobs_application_confirmation', 'job_application_received')
  AND EXISTS (SELECT 1 FROM email_templates WHERE template_key = 'jobs_application_submitted' AND is_active = true);

UPDATE public.email_templates SET is_active = false, updated_at = now()
  WHERE template_key = 'jobs_pending_review'
  AND EXISTS (SELECT 1 FROM email_templates WHERE template_key = 'jobs_admin_new_pending' AND is_active = true);

-- 3. Approve admin_digest_summary (was the only unapproved template)
UPDATE public.email_templates SET is_approved = true, updated_at = now()
  WHERE template_key = 'admin_digest_summary';

-- 4. Fix registry to point to canonical templates (not deactivated duplicates)
UPDATE public.notification_type_registry SET email_template_key = 'job_approved', updated_at = now()
  WHERE type = 'job_approved' AND email_template_key = 'jobs_approved';
UPDATE public.notification_type_registry SET email_template_key = 'job_rejected', updated_at = now()
  WHERE type = 'job_rejected' AND email_template_key = 'jobs_rejected';
UPDATE public.notification_type_registry SET email_template_key = 'application_status_update', updated_at = now()
  WHERE type = 'job_application_status_change' AND email_template_key = 'jobs_application_status_changed';
UPDATE public.notification_type_registry SET email_template_key = 'jobs_application_submitted', updated_at = now()
  WHERE type = 'job_application' AND email_template_key = 'job_application_received';
