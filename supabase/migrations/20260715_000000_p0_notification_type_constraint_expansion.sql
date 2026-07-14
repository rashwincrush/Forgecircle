-- ============================================================================
-- Migration: p0_notification_type_constraint_expansion
-- Date: 2026-07-15
-- Purpose: Expand chk_notifications_type CHECK constraint to include all
--          notification types used by the application that were missing.
--
-- ROOT CAUSE:
--   The baseline schema created chk_notifications_type with a fixed allowlist
--   of type values. Several client-side notification helpers use types that
--   are NOT in this allowlist, causing silent insert failures (errors caught
--   by try/catch and swallowed).
--
-- AFFECTED (pre-existing broken):
--   interview_scheduled      — placementApi.js (notifyInterviewScheduled, notifyInterviewRescheduled)
--   referral_received        — placementApi.js (alumni referral)
--   alumni_referral          — jobs.js (batch alumni referral)
--
-- AFFECTED (new fixes from cross-module verification):
--   alumni_giving_contribution — alumniGiving.js
--   support_ticket_reply       — support.js
--   support_ticket_status      — support.js
--   placement_drive_published  — placementApi.js
--   mentor_approved            — adminMentorship.js
--   mentor_rejected            — adminMentorship.js
--
-- APPROACH:
--   Drop the old constraint and recreate with the full allowlist.
--   This is safe because the constraint is only checked on INSERT/UPDATE,
--   and existing rows with valid types will still pass the new constraint.
-- ============================================================================

-- 1. Drop the old CHECK constraint
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type;

-- 2. Recreate with the expanded allowlist (original types + new types)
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
    'mentor_rejected'::text
  ])
);
