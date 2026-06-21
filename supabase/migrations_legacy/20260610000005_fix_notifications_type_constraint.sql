-- FIX: notifications.chk_notifications_type constraint missing types
--
-- Root Cause (Layer 2, discovered after fixing is_site_admin):
--   set_application_status() now passes the auth check (is_site_admin SECURITY DEFINER fix),
--   but then fails inserting a notification because the type
--   'job_application_status_change' is not in the chk_notifications_type constraint.
--
--   Full audit of all DB functions inserting into public.notifications revealed
--   multiple additional types used across the codebase that were also missing:
--     - job_application_status_change  (set_application_status)
--     - offer_letter_received          (send_offer_letter)
--     - job_offer_response             (respond_to_offer)
--     - mentorship_capacity_full       (check_mentor_capacity trigger)
--     - mentorship_request, mentorship_accepted, mentorship_request_* variants
--     - application_withdrawn, connection_request, connection_accepted
--     - group_join_approved, group_join_rejected
--     - content_approved, content_rejected
--     - new_message, event_reminder, job_application, job_delete_request, job_approval
--
-- Fix:
--   1. Drop and recreate chk_notifications_type with the full canonical list.
--   2. Sync create_notification() helper's internal allowlist to match.

begin;

-- 1. Expand the constraint
ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type;

ALTER TABLE public.notifications DROP CONSTRAINT IF EXISTS chk_notifications_type, ADD CONSTRAINT chk_notifications_type CHECK (type = ANY (ARRAY[
  -- Core
  'system'::text, 'message'::text, 'new_message'::text,
  'connection'::text, 'connection_request'::text, 'connection_accepted'::text,
  -- Events
  'event'::text, 'event_created'::text, 'event_published'::text, 'event_updated'::text, 'event_reminder'::text,
  -- Jobs
  'job'::text, 'job_posted'::text, 'job_approved'::text, 'job_applied'::text,
  'job_application'::text, 'job_application_status_change'::text,
  'job_delete_request'::text, 'job_approval'::text,
  -- Applications / offers
  'application'::text, 'application_status'::text, 'application_withdrawn'::text,
  'offer_letter_received'::text, 'offer_withdrawn'::text, 'job_offer_response'::text,
  -- Mentorship
  'mentorship'::text, 'mentorship_request'::text, 'mentorship_accepted'::text,
  'mentorship_request_accepted'::text, 'mentorship_request_rejected'::text, 'mentorship_request_expired'::text,
  'mentorship_request_created'::text, 'mentorship_request_confirmation'::text, 'mentorship_request_cancelled_by_user'::text,
  'mentorship_relationship_started'::text, 'mentorship_relationship_completed'::text, 'mentorship_relationship_terminated'::text,
  'mentorship_capacity_full'::text,
  -- Groups
  'group'::text, 'group_join_request'::text, 'group_join_approved'::text, 'group_join_rejected'::text,
  'group_membership_approved'::text, 'group_membership_rejected'::text,
  'group_admin_risk'::text, 'group_invite_received'::text, 'group_invite_accepted'::text,
  'group_approved'::text, 'group_rejected'::text, 'group_deleted'::text,
  -- Content moderation
  'content_approved'::text, 'content_rejected'::text,
  -- Misc
  'resume'::text, 'alert'::text
]));

-- 2. Sync create_notification() helper allowlist to match the constraint
CREATE OR REPLACE FUNCTION public.create_notification(target_profile_id uuid, notif_title text, notif_message text, notif_link text, notif_type text DEFAULT 'system'::text)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_type text := replace(btrim(lower(coalesce(notif_type,'system'))),'-','_');
  v_id   uuid;
BEGIN
  IF v_type NOT IN (
    'system','message','new_message',
    'event','event_created','event_published','event_updated','event_reminder',
    'job','job_posted','job_approved','job_applied','job_application','job_application_status_change','job_delete_request','job_approval',
    'application','application_status','application_withdrawn',
    'offer_letter_received','offer_withdrawn','job_offer_response',
    'mentorship','mentorship_request','mentorship_accepted',
    'mentorship_request_accepted','mentorship_request_rejected','mentorship_request_expired',
    'mentorship_request_created','mentorship_request_confirmation','mentorship_request_cancelled_by_user',
    'mentorship_relationship_started','mentorship_relationship_completed','mentorship_relationship_terminated',
    'mentorship_capacity_full',
    'group','group_join_request','group_join_approved','group_join_rejected',
    'group_membership_approved','group_membership_rejected',
    'group_admin_risk','group_invite_received','group_invite_accepted',
    'group_approved','group_rejected','group_deleted',
    'connection','connection_request','connection_accepted',
    'content_approved','content_rejected',
    'resume','alert'
  ) THEN
    v_type := 'system';
  END IF;

  INSERT INTO public.notifications (profile_id, title, message, link, type)
  VALUES (
    coalesce(target_profile_id, auth.uid()),
    notif_title,
    notif_message,
    notif_link,
    v_type
  )
  RETURNING id INTO v_id;

  RETURN v_id;
END
$function$;

commit;
