-- ============================================================================
-- Migration: missing_transactional_templates_batch3
-- Created: 2026-08-03
-- Purpose: Create P2 medium priority missing transactional email templates.
--          Batch 3: Jobs lifecycle (6) + Events/Reunions (1) + Referrals (2) +
--          Support (2) + News (1) + Alumni Giving (1) = 12 templates
--          + Link all 32 new templates to notification_type_registry
-- ============================================================================

-- 12 P2 medium templates (split into 3a/3b for MCP push size limits)
-- See applied_migrations_log.sql for full SQL

-- Link all 32 new templates to the notification_type_registry
UPDATE public.notification_type_registry SET email_template_key = 'moderation_warning', updated_at = now() WHERE type = 'moderation_warning';
UPDATE public.notification_type_registry SET email_template_key = 'moderation_blocked', updated_at = now() WHERE type = 'moderation_blocked';
UPDATE public.notification_type_registry SET email_template_key = 'moderation_reinstated', updated_at = now() WHERE type = 'moderation_reinstated';
UPDATE public.notification_type_registry SET email_template_key = 'offer_letter_received', updated_at = now() WHERE type = 'offer_letter_received';
UPDATE public.notification_type_registry SET email_template_key = 'offer_withdrawn', updated_at = now() WHERE type = 'offer_withdrawn';
UPDATE public.notification_type_registry SET email_template_key = 'offer_expired', updated_at = now() WHERE type = 'offer_expired';
UPDATE public.notification_type_registry SET email_template_key = 'interview_scheduled', updated_at = now() WHERE type = 'interview_scheduled';
UPDATE public.notification_type_registry SET email_template_key = 'job_deadline_alert', updated_at = now() WHERE type = 'job_deadline_alert';
UPDATE public.notification_type_registry SET email_template_key = 'connection_request_received', updated_at = now() WHERE type = 'connection_request';
UPDATE public.notification_type_registry SET email_template_key = 'connection_accepted', updated_at = now() WHERE type = 'connection_accepted';
UPDATE public.notification_type_registry SET email_template_key = 'new_message_received', updated_at = now() WHERE type = 'new_message';
UPDATE public.notification_type_registry SET email_template_key = 'mentor_approved', updated_at = now() WHERE type = 'mentor_approved';
UPDATE public.notification_type_registry SET email_template_key = 'mentor_rejected', updated_at = now() WHERE type = 'mentor_rejected';
UPDATE public.notification_type_registry SET email_template_key = 'mentorship_relationship_started', updated_at = now() WHERE type = 'mentorship_relationship_started';
UPDATE public.notification_type_registry SET email_template_key = 'mentorship_relationship_completed', updated_at = now() WHERE type = 'mentorship_relationship_completed';
UPDATE public.notification_type_registry SET email_template_key = 'mentorship_relationship_terminated', updated_at = now() WHERE type = 'mentorship_relationship_terminated';
UPDATE public.notification_type_registry SET email_template_key = 'mentorship_capacity_full', updated_at = now() WHERE type = 'mentorship_capacity_full';
UPDATE public.notification_type_registry SET email_template_key = 'group_approved', updated_at = now() WHERE type = 'group_approved';
UPDATE public.notification_type_registry SET email_template_key = 'group_rejected', updated_at = now() WHERE type = 'group_rejected';
UPDATE public.notification_type_registry SET email_template_key = 'group_deleted', updated_at = now() WHERE type = 'group_deleted';
UPDATE public.notification_type_registry SET email_template_key = 'job_disabled', updated_at = now() WHERE type = 'job_disabled';
UPDATE public.notification_type_registry SET email_template_key = 'job_reactivated', updated_at = now() WHERE type = 'job_reactivated';
UPDATE public.notification_type_registry SET email_template_key = 'application_withdrawn', updated_at = now() WHERE type = 'application_withdrawn';
UPDATE public.notification_type_registry SET email_template_key = 'job_offer_response', updated_at = now() WHERE type = 'job_offer_response';
UPDATE public.notification_type_registry SET email_template_key = 'placement_drive_published', updated_at = now() WHERE type = 'placement_drive_published';
UPDATE public.notification_type_registry SET email_template_key = 'reunion_reminder', updated_at = now() WHERE type = 'reunion_reminder';
UPDATE public.notification_type_registry SET email_template_key = 'referral_received', updated_at = now() WHERE type = 'referral_received';
UPDATE public.notification_type_registry SET email_template_key = 'alumni_referral', updated_at = now() WHERE type = 'alumni_referral';
UPDATE public.notification_type_registry SET email_template_key = 'support_ticket_reply', updated_at = now() WHERE type = 'support_ticket_reply';
UPDATE public.notification_type_registry SET email_template_key = 'support_ticket_status', updated_at = now() WHERE type = 'support_ticket_status';
UPDATE public.notification_type_registry SET email_template_key = 'news_published', updated_at = now() WHERE type = 'news_published';
UPDATE public.notification_type_registry SET email_template_key = 'alumni_giving_contribution', updated_at = now() WHERE type = 'alumni_giving_contribution';
