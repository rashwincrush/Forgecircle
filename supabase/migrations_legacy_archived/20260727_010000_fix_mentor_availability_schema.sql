-- Fix public.mentor_availability schema drift so it matches the UI expectations
-- used by MentorshipAppointmentsPanel.jsx and the deep mentorship E2E seed.

-- The mentor_id column had two FKs: one to profiles(id) and one to mentors(id).
-- The UI passes user IDs (profiles.id) from mentorship_relationships.mentor_id,
-- so the mentors(id) FK made every insert impossible. Drop it.
ALTER TABLE public.mentor_availability
  DROP CONSTRAINT IF EXISTS mentor_availability_mentor_id_fkey;

-- UI and seed expect status and notes columns; is_booked was unused.
ALTER TABLE public.mentor_availability
  DROP COLUMN IF EXISTS is_booked,
  ADD COLUMN IF NOT EXISTS status text NOT NULL DEFAULT 'open',
  ADD COLUMN IF NOT EXISTS notes text;

-- Backfill any existing rows with a sensible default.
UPDATE public.mentor_availability
  SET status = 'open'
  WHERE status IS NULL;

-- Index for the status filter used by the UI.
CREATE INDEX IF NOT EXISTS idx_mentor_availability_status
  ON public.mentor_availability(status);

NOTIFY pgrst, 'reload schema';
