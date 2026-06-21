-- Add CHECK constraints for mentorship scheduling validation
-- Ensures data integrity for scheduled sessions

begin;

-- Add constraint to ensure end time is after start time
ALTER TABLE public.mentorship_requests
  DROP CONSTRAINT IF EXISTS check_scheduled_time_order,
  ADD CONSTRAINT check_scheduled_time_order
  CHECK (
    scheduled_end_time IS NULL OR
    scheduled_start_time IS NULL OR
    scheduled_end_time > scheduled_start_time
  );

-- Add constraint to ensure duration is within reasonable bounds (15-240 minutes)
ALTER TABLE public.mentorship_requests
  DROP CONSTRAINT IF EXISTS check_duration_minutes,
  ADD CONSTRAINT check_duration_minutes
  CHECK (
    duration_minutes IS NULL OR
    duration_minutes BETWEEN 15 AND 240
  );

-- Add comments for documentation
COMMENT ON CONSTRAINT check_scheduled_time_order ON public.mentorship_requests IS 'Ensures scheduled end time is after start time';
COMMENT ON CONSTRAINT check_duration_minutes ON public.mentorship_requests IS 'Ensures session duration is between 15 and 240 minutes';

commit;
