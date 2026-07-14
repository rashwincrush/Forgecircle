-- ============================================================================
-- Migration: p0_notification_type_news_published
-- Date: 2026-07-16
-- Purpose: Add 'news_published' to the chk_notifications_type CHECK constraint
--          so that news push notifications (TS-NEWS-10) can be inserted.
--
-- ROOT CAUSE:
--   The news module's news_push_notifications_enabled feature flag exists but
--   no notification implementation existed. When implementing notifyNewsPublished()
--   the type 'news_published' was not in the chk_notifications_type allowlist,
--   which would cause silent insert failures.
--
-- APPROACH:
--   Drop the existing constraint and recreate with 'news_published' added.
--   This is safe because the constraint is only checked on INSERT/UPDATE,
--   and existing rows with valid types will still pass the new constraint.
-- ============================================================================

-- 1. Drop the old CHECK constraint
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type;

-- 2. Recreate with the expanded allowlist (previous types + news_published)
ALTER TABLE public.notifications ADD CONSTRAINT chk_notifications_type CHECK (
  type = ANY (ARRAY[
    -- Original types from baseline schema
    'system'::text,
    'message'::text,
    'new_message'::text,
    'connection'::text,
    'connection_request'::text,
    'connection_accepted'::text,
    'event'::text,
    'event_created'::text,
    'event_published'::text,
    'event_updated'::text,
    'event_reminder'::text,
    'job'::text,
    'job_posted'::text,
    'job_approved'::text,
    'job_applied'::text,
    'job_application'::text,
    'job_application_status_change'::text,
    'job_delete_request'::text,
    'job_approval'::text,
    'job_disabled'::text,
    'job_reactivated'::text,
    'application'::text,
    'application_status'::text,
    'application_withdrawn'::text,
    'offer_letter_received'::text,
    'offer_withdrawn'::text,
    'job_offer_response'::text,
    'offer_expired'::text,
    'mentorship'::text,
    'mentorship_request'::text,
    'mentorship_accepted'::text,
    'mentorship_request_accepted'::text,
    'mentorship_request_rejected'::text,
    'mentorship_request_expired'::text,
    'mentorship_request_created'::text,
    'mentorship_request_confirmation'::text,
    'mentorship_request_cancelled_by_user'::text,
    'mentorship_relationship_started'::text,
    'mentorship_relationship_completed'::text,
    'mentorship_relationship_terminated'::text,
    'mentorship_capacity_full'::text,
    'group'::text,
    'group_join_request'::text,
    'group_join_approved'::text,
    'group_join_rejected'::text,
    'group_membership_approved'::text,
    'group_membership_rejected'::text,
    'group_admin_risk'::text,
    'group_invite_received'::text,
    'group_invite_accepted'::text,
    'group_approved'::text,
    'group_rejected'::text,
    'group_deleted'::text,
    'content_approved'::text,
    'content_rejected'::text,
    'resume'::text,
    'alert'::text,
    -- Pre-existing types that were missing (causing silent failures)
    'interview_scheduled'::text,
    'referral_received'::text,
    'alumni_referral'::text,
    -- New types from cross-module verification fixes
    'alumni_giving_contribution'::text,
    'support_ticket_reply'::text,
    'support_ticket_status'::text,
    'placement_drive_published'::text,
    'mentor_approved'::text,
    'mentor_rejected'::text,
    -- New type for news push notifications (TS-NEWS-10)
    'news_published'::text,
    -- Profile moderation types
    'profile_approved'::text,
    'profile_rejected'::text
  ])
);
