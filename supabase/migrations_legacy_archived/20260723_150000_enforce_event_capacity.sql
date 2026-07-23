-- Enforce event capacity limits on RSVP
-- Adds capacity check to the existing deadline trigger
-- Uses FOR UPDATE locking on the events row to prevent race conditions
-- Security audit chunk BO fix (2026-07-23)

CREATE OR REPLACE FUNCTION public.enforce_event_registration_deadline()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_deadline timestamptz;
  v_max_attendees int;
  v_current_attendees int;
BEGIN
  -- Lock the event row to prevent concurrent RSVP race conditions
  SELECT e.registration_deadline, e.max_attendees
  INTO v_deadline, v_max_attendees
  FROM public.events e
  WHERE e.id = NEW.event_id
  FOR UPDATE;

  -- Check registration deadline
  IF v_deadline IS NOT NULL AND now() > v_deadline THEN
    RAISE EXCEPTION 'Registrations closed for this event' USING ERRCODE = 'check_violation';
  END IF;

  -- Check capacity (only for 'going' / 'yes' / 'attending' statuses)
  IF v_max_attendees IS NOT NULL AND v_max_attendees > 0 THEN
    SELECT count(*) INTO v_current_attendees
    FROM public.event_rsvps r
    WHERE r.event_id = NEW.event_id
      AND r.attendance_status IN ('going', 'yes', 'attending')
      AND (NEW.attendance_status IN ('going', 'yes', 'attending'));

    IF v_current_attendees >= v_max_attendees THEN
      RAISE EXCEPTION 'Event is at full capacity (% of %)', v_current_attendees, v_max_attendees
        USING ERRCODE = 'check_violation';
    END IF;
  END IF;

  RETURN NEW;
END;
$function$;
