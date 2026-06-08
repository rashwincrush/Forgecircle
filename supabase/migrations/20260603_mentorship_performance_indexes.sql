-- Add missing performance indexes for mentorship scheduling
-- Optimizes calendar view queries and scheduling operations

begin;

-- Index for mentor's calendar view (mentor_id + scheduled_start_time)
-- This is critical for mentors to see their upcoming sessions
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentor_calendar
  ON public.mentorship_requests(mentor_id, scheduled_start_time DESC)
  WHERE scheduled_start_time IS NOT NULL
  AND status = 'accepted'
  AND is_video_session_scheduled = true;

-- Index for mentee's calendar view (mentee_id + scheduled_start_time)
-- This is critical for mentees to see their upcoming sessions
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentee_calendar
  ON public.mentorship_requests(mentee_id, scheduled_start_time DESC)
  WHERE scheduled_start_time IS NOT NULL
  AND status = 'accepted'
  AND is_video_session_scheduled = true;

-- Index for time-range queries (useful for availability checks)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_time_range
  ON public.mentorship_requests(scheduled_start_time, scheduled_end_time)
  WHERE scheduled_start_time IS NOT NULL
  AND scheduled_end_time IS NOT NULL;

-- Index for status-based queries (accepted requests)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_accepted_status
  ON public.mentorship_requests(status, created_at DESC)
  WHERE status = 'accepted';

-- Index for pending requests (mentors viewing requests to respond to)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_pending_mentor
  ON public.mentorship_requests(mentor_id, created_at DESC)
  WHERE status = 'pending';

-- Index for Google Calendar event lookups (for sync operations)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_google_event
  ON public.mentorship_requests(google_calendar_event_id)
  WHERE google_calendar_event_id IS NOT NULL;

-- Composite index for mentor availability checks
-- Helps find mentors who are available and have capacity
CREATE INDEX IF NOT EXISTS idx_profiles_mentor_availability
  ON public.profiles(is_available_for_mentorship, is_mentor, is_approved)
  WHERE is_mentor = true
  AND is_available_for_mentorship = true
  AND is_approved = true;

-- Index for mentor topic searches (JSONB array)
CREATE INDEX IF NOT EXISTS idx_profiles_mentor_topics_gin
  ON public.profiles USING GIN(mentorship_topics)
  WHERE mentorship_topics IS NOT NULL;

-- Add comments for documentation
COMMENT ON INDEX idx_mentorship_requests_mentor_calendar IS 'Optimizes mentor calendar view queries';
COMMENT ON INDEX idx_mentorship_requests_mentee_calendar IS 'Optimizes mentee calendar view queries';
COMMENT ON INDEX idx_mentorship_requests_time_range IS 'Optimizes time-range availability checks';
COMMENT ON INDEX idx_mentorship_requests_accepted_status IS 'Optimizes accepted requests queries';
COMMENT ON INDEX idx_mentorship_requests_pending_mentor IS 'Optimizes pending requests for mentors';
COMMENT ON INDEX idx_mentorship_requests_google_event IS 'Optimizes Google Calendar sync lookups';
COMMENT ON INDEX idx_profiles_mentor_availability IS 'Optimizes mentor availability searches';
COMMENT ON INDEX idx_profiles_mentor_topics_gin IS 'Optimizes mentor topic searches (JSONB)';

-- Analyze tables to update statistics after index creation
ANALYZE public.mentorship_requests;
ANALYZE public.profiles;

commit;
