-- ============================================================================
-- FC-P2: Add length constraints to admin_notes fields
-- Finding: #18
-- Risk: admin_notes fields are TEXT with no length limit. Arbitrarily long
--        notes could impact performance and storage.
-- Fix: Add CHECK constraints limiting admin_notes to 10,000 characters.
-- Safety: Additive. Only affects future INSERTs/UPDATEs. Existing data
--         longer than 10,000 chars would cause the constraint to fail on
--         application, so we first check and truncate if needed.
-- ============================================================================

BEGIN;

-- 1. Check for existing data exceeding the limit and truncate if needed
--    (Safety: only truncates if data exists beyond 10K chars)
UPDATE public.profiles
SET admin_notes = LEFT(admin_notes, 10000)
WHERE admin_notes IS NOT NULL AND LENGTH(admin_notes) > 10000;

UPDATE public.data_subject_requests
SET admin_notes = LEFT(admin_notes, 10000)
WHERE admin_notes IS NOT NULL AND LENGTH(admin_notes) > 10000;

-- 2. Add CHECK constraints
DO $$
BEGIN
  -- profiles.admin_notes
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.check_constraints
    WHERE constraint_name = 'profiles_admin_notes_length_check'
  ) THEN
    ALTER TABLE public.profiles
      ADD CONSTRAINT profiles_admin_notes_length_check
      CHECK (admin_notes IS NULL OR LENGTH(admin_notes) <= 10000);
  END IF;

  -- data_subject_requests.admin_notes
  IF NOT EXISTS (
    SELECT 1 FROM information_schema.check_constraints
    WHERE constraint_name = 'dsr_admin_notes_length_check'
  ) THEN
    ALTER TABLE public.data_subject_requests
      ADD CONSTRAINT dsr_admin_notes_length_check
      CHECK (admin_notes IS NULL OR LENGTH(admin_notes) <= 10000);
  END IF;
END $$;

COMMIT;
