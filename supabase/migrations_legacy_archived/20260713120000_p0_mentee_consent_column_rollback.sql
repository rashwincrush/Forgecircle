-- Rollback: Remove mentor_visibility_consent column from mentee_profiles
ALTER TABLE public.mentee_profiles
  DROP COLUMN IF EXISTS mentor_visibility_consent;
