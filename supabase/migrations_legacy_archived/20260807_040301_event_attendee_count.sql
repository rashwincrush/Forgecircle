-- Migration: 20260807_040301_event_attendee_count
-- Purpose: Provide a security-definer count of event attendees for capacity checks.

CREATE OR REPLACE FUNCTION public.count_event_attendees(
  p_event_id uuid,
  p_attendance_status text DEFAULT 'going',
  p_is_waitlisted boolean DEFAULT false
)
RETURNS integer
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT COUNT(*)::int
  FROM public.event_attendees
  WHERE event_id = p_event_id
    AND attendance_status = p_attendance_status
    AND is_waitlisted = p_is_waitlisted;
$$;

GRANT EXECUTE ON FUNCTION public.count_event_attendees(uuid, text, boolean) TO authenticated, service_role;
REVOKE EXECUTE ON FUNCTION public.count_event_attendees(uuid, text, boolean) FROM PUBLIC, anon;
