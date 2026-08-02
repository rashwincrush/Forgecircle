-- ============================================================================
-- Migration: seed_notification_registry_part1
-- Created: 2026-08-03
-- Purpose: Seed the notification_type_registry with all 78 notification types
--          from the chk_notifications_type CHECK constraint.
--          Part 1: Account/Security + Jobs/Applications + Events (40 types)
-- ============================================================================

INSERT INTO public.notification_type_registry (type, module, category, display_name, description, severity, audience, is_bell_worthy, is_bell_visible, default_link, email_template_key, default_channels, frontend_severity, toast_worthy, action_required)
VALUES
-- ─── ACCOUNT / SECURITY (category: account_security) ───
('system',                'system',     'account_security', 'System Notification',          'Generic system notification',                 'P2_medium', 'user',  true,  true,  '/dashboard',               NULL,                      ARRAY['in_app'], 'info',    false, false),
('alert',                 'system',     'account_security', 'Alert',                       'Critical system alert',                       'P0_critical','user', true,  true,  '/dashboard',               NULL,                      ARRAY['in_app'], 'critical',true, true),
('profile_approved',      'system',     'account_security', 'Profile Approved',            'User profile has been approved',              'P1_high',   'user',  true,  true,  '/profile',                'account_approved',        ARRAY['in_app','email'], 'success', true, false),
('profile_rejected',      'system',     'account_security', 'Profile Rejected',           'User profile has been rejected',              'P1_high',   'user',  true,  true,  '/profile',                'account_rejected',        ARRAY['in_app','email'], 'warning', true, false),
('resume',                'system',     'account_security', 'Resume Update',              'Resume-related notification',                  'P3_low',    'user',  false, false, '/profile',                NULL,                      ARRAY['in_app'], 'info',    false, false),

-- ─── JOBS / APPLICATIONS (category: jobs_applications, module: jobs) ───
('job',                   'jobs',       'jobs_applications', 'Job Notification',           'Generic job notification',                    'P2_medium', 'user',  true,  true,  '/jobs',                   NULL,                      ARRAY['in_app'], 'info',    false, false),
('job_posted',            'jobs',       'jobs_applications', 'Job Posted',                'New job posted (pending admin review)',       'P2_medium', 'admin', true,  true,  '/admin/worklist',         'jobs_admin_new_pending',  ARRAY['in_app','email'], 'info',    false, true),
('job_approved',          'jobs',       'jobs_applications', 'Job Approved',              'Job has been approved by admin',              'P1_high',   'user',  true,  true,  '/jobs',                   'jobs_approved',           ARRAY['in_app','email'], 'success', true, false),
('job_rejected',          'jobs',       'jobs_applications', 'Job Rejected',              'Job has been rejected by admin',              'P1_high',   'user',  true,  true,  '/jobs',                   'jobs_rejected',           ARRAY['in_app','email'], 'warning', true, false),
('job_applied',           'jobs',       'jobs_applications', 'Job Application Submitted', 'Someone applied to a job',                    'P2_medium', 'user',  true,  true,  '/jobs/applications',      'jobs_application_submitted', ARRAY['in_app','email'], 'info', false, false),
('job_application',       'jobs',       'jobs_applications', 'Job Application',           'Generic job application notification',         'P2_medium', 'user',  true,  true,  '/jobs/applications',      'job_application_received',ARRAY['in_app','email'], 'info',    false, false),
('job_application_status_change','jobs','jobs_applications','Application Status Changed','Job application status has changed',        'P1_high',   'user',  true,  true,  '/jobs/applications',      'jobs_application_status_changed', ARRAY['in_app','email'], 'info', true, false),
('job_delete_request',    'jobs',       'jobs_applications', 'Job Delete Request',        'Request to delete a job posting',             'P2_medium', 'admin', true,  true,  '/admin/worklist',         NULL,                      ARRAY['in_app'], 'warning', false, true),
('job_approval',          'jobs',       'jobs_applications', 'Job Approval',              'Job approval notification',                   'P2_medium', 'admin', true,  true,  '/admin/worklist',         NULL,                      ARRAY['in_app'], 'info',    false, true),
('job_disabled',          'jobs',       'jobs_applications', 'Job Disabled',              'Job has been disabled/deactivated',           'P2_medium', 'user',  true,  true,  '/jobs',                   NULL,                      ARRAY['in_app'], 'warning', false, false),
('job_reactivated',       'jobs',       'jobs_applications', 'Job Reactivated',           'Job has been reactivated',                    'P3_low',    'user',  true,  true,  '/jobs',                   NULL,                      ARRAY['in_app'], 'info',    false, false),
('application',           'jobs',       'jobs_applications', 'Application',               'Generic application notification',            'P2_medium', 'user',  true,  true,  '/jobs/applications',      NULL,                      ARRAY['in_app'], 'info',    false, false),
('application_status',    'jobs',       'jobs_applications', 'Application Status',        'Application status update',                   'P1_high',   'user',  true,  true,  '/jobs/applications',      'application_status_update', ARRAY['in_app','email'], 'info', true, false),
('application_withdrawn', 'jobs',       'jobs_applications', 'Application Withdrawn',     'Application has been withdrawn by applicant', 'P2_medium', 'user',  true,  true,  '/jobs/applications',      NULL,                      ARRAY['in_app'], 'info',    false, false),
('offer_letter_received', 'jobs',       'jobs_applications', 'Offer Letter Received',    'Offer letter has been sent to applicant',     'P0_critical','user', true,  true,  '/jobs/offers',            NULL,                      ARRAY['in_app','email','push'], 'critical', true, true),
('offer_withdrawn',       'jobs',       'jobs_applications', 'Offer Withdrawn',           'Offer has been withdrawn by employer',        'P1_high',   'user',  true,  true,  '/jobs/offers',            NULL,                      ARRAY['in_app','email'], 'warning', true, false),
('job_offer_response',    'jobs',       'jobs_applications', 'Offer Response',            'Applicant responded to offer',                'P1_high',   'user',  true,  true,  '/jobs/offers',            NULL,                      ARRAY['in_app','email'], 'info',    true, false),
('offer_expired',         'jobs',       'jobs_applications', 'Offer Expired',             'Offer has expired',                           'P2_medium', 'user',  true,  true,  '/jobs/offers',            NULL,                      ARRAY['in_app'], 'warning', false, false),
('interview_scheduled',  'jobs',       'jobs_applications', 'Interview Scheduled',       'Interview has been scheduled',                'P1_high',   'user',  true,  true,  '/jobs/interviews',        NULL,                      ARRAY['in_app','email'], 'info',    true, true),
('job_deadline_alert',   'jobs',       'jobs_applications', 'Job Deadline Alert',        'Job application deadline is approaching',     'P1_high',   'user',  true,  true,  '/jobs',                   NULL,                      ARRAY['in_app','email'], 'warning', true, false),
('placement_drive_published','jobs',    'jobs_applications', 'Placement Drive Published', 'New placement drive published',              'P2_medium', 'user',  true,  true,  '/placements',             NULL,                      ARRAY['in_app'], 'info',    false, false),

-- ─── EVENTS (category: events, module: events) ───
('event',                 'events',     'events', 'Event Notification',          'Generic event notification',                  'P2_medium', 'user',  true,  true,  '/events',                 NULL,                      ARRAY['in_app'], 'info',    false, false),
('event_created',         'events',     'events', 'Event Created',              'New event created (pending admin review)',    'P2_medium', 'admin', true,  true,  '/admin/worklist',         'events_admin_new_pending',ARRAY['in_app','email'], 'info',    false, true),
('event_published',       'events',     'events', 'Event Published',            'Event has been approved and published',       'P1_high',   'user',  true,  true,  '/events',                 'events_approved',         ARRAY['in_app','email'], 'success', true, false),
('event_updated',         'events',     'events', 'Event Updated',              'Event details have been updated',             'P3_low',    'user',  true,  true,  '/events',                 'events_updated',          ARRAY['in_app','email'], 'info',    false, false),
('event_reminder',        'events',     'events', 'Event Reminder',             'Reminder for upcoming event',                 'P2_medium', 'user',  true,  true,  '/events',                 'events_reminder',         ARRAY['in_app','email'], 'info',    true, false),
('reunion_reminder',      'events',     'events', 'Reunion Reminder',           'Reminder for upcoming reunion',               'P2_medium', 'user',  true,  true,  '/events',                 NULL,                      ARRAY['in_app','email'], 'info',    true, false),

-- ─── CONNECTIONS (category: connections, module: dm) ───
('connection',            'dm',         'connections', 'Connection Notification',     'Generic connection notification',             'P2_medium', 'user',  true,  true,  '/connections',            NULL,                      ARRAY['in_app'], 'info',    false, false),
('connection_request',    'dm',         'connections', 'Connection Request',         'New connection request received',              'P2_medium', 'user',  true,  true,  '/connections',            NULL,                      ARRAY['in_app','email'], 'info',    true, true),
('connection_accepted',   'dm',         'connections', 'Connection Accepted',        'Connection request has been accepted',         'P3_low',    'user',  true,  true,  '/connections',            NULL,                      ARRAY['in_app'], 'success', false, false),
('referral_received',     'dm',         'connections', 'Referral Received',          'You received a referral',                      'P2_medium', 'user',  true,  true,  '/connections',            NULL,                      ARRAY['in_app'], 'info',    false, false),
('alumni_referral',       'dm',         'connections', 'Alumni Referral',            'Alumni referral notification',                 'P3_low',    'user',  true,  true,  '/connections',            NULL,                      ARRAY['in_app'], 'info',    false, false),

-- ─── MESSAGES (category: messages, module: dm) ───
('message',               'dm',         'messages', 'Message Notification',        'Generic message notification',                'P2_medium', 'user',  true,  true,  '/messages',               NULL,                      ARRAY['in_app'], 'info',    false, false),
('new_message',           'dm',         'messages', 'New Message',                 'New chat message received',                    'P2_medium', 'user',  true,  true,  '/messages',               NULL,                      ARRAY['in_app','email'], 'info',    true, false),
('support_ticket_reply',  'dm',         'messages', 'Support Ticket Reply',       'Reply on a support ticket',                    'P2_medium', 'user',  true,  true,  '/support',                NULL,                      ARRAY['in_app','email'], 'info',    false, false),
('support_ticket_status', 'dm',         'messages', 'Support Ticket Status',      'Support ticket status changed',               'P3_low',    'user',  true,  true,  '/support',                NULL,                      ARRAY['in_app'], 'info',    false, false)
ON CONFLICT (type) DO UPDATE SET
  module = EXCLUDED.module,
  category = EXCLUDED.category,
  display_name = EXCLUDED.display_name,
  description = EXCLUDED.description,
  severity = EXCLUDED.severity,
  audience = EXCLUDED.audience,
  is_bell_worthy = EXCLUDED.is_bell_worthy,
  is_bell_visible = EXCLUDED.is_bell_visible,
  default_link = EXCLUDED.default_link,
  email_template_key = EXCLUDED.email_template_key,
  default_channels = EXCLUDED.default_channels,
  frontend_severity = EXCLUDED.frontend_severity,
  toast_worthy = EXCLUDED.toast_worthy,
  action_required = EXCLUDED.action_required,
  is_active = true,
  updated_at = now();
