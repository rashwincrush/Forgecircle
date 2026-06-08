-- Add e2e_run_id columns to all tables for E2E test data isolation
-- This allows safe cleanup of E2E test data without affecting production data

-- Add e2e_run_id to profiles
ALTER TABLE public.profiles ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to events
ALTER TABLE public.events ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to event_attendees
ALTER TABLE public.event_attendees ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to event_feedback
ALTER TABLE public.event_feedback ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to jobs
ALTER TABLE public.jobs ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to job_applications
ALTER TABLE public.job_applications ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to job_alerts
ALTER TABLE public.job_alerts ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to groups
ALTER TABLE public.groups ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to group_memberships
ALTER TABLE public.group_memberships ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to connections
ALTER TABLE public.connections ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to mentorship_requests
ALTER TABLE public.mentorship_requests ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to mentorship_relationships
ALTER TABLE public.mentorship_relationships ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to dm_threads
ALTER TABLE public.dm_threads ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to dm_messages
ALTER TABLE public.dm_messages ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to dm_participants
ALTER TABLE public.dm_participants ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add e2e_run_id to notifications
ALTER TABLE public.notifications ADD COLUMN IF NOT EXISTS e2e_run_id TEXT;

-- Add index for faster E2E cleanup queries
CREATE INDEX IF NOT EXISTS idx_profiles_e2e_run_id ON public.profiles(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_events_e2e_run_id ON public.events(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_event_attendees_e2e_run_id ON public.event_attendees(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_event_feedback_e2e_run_id ON public.event_feedback(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_jobs_e2e_run_id ON public.jobs(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_job_applications_e2e_run_id ON public.job_applications(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_job_alerts_e2e_run_id ON public.job_alerts(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_groups_e2e_run_id ON public.groups(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_group_memberships_e2e_run_id ON public.group_memberships(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_connections_e2e_run_id ON public.connections(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_e2e_run_id ON public.mentorship_requests(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_e2e_run_id ON public.mentorship_relationships(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_dm_threads_e2e_run_id ON public.dm_threads(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_dm_messages_e2e_run_id ON public.dm_messages(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_dm_participants_e2e_run_id ON public.dm_participants(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
CREATE INDEX IF NOT EXISTS idx_notifications_e2e_run_id ON public.notifications(e2e_run_id) WHERE e2e_run_id IS NOT NULL;
