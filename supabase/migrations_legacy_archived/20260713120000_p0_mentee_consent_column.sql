-- P0 Fix: Add mentor_visibility_consent column to mentee_profiles
-- The RLS policy "Mentors can read consented mentee profiles" (migration 20260712152346)
-- references this column but it was never added to the table schema.
-- This migration adds the missing column so the consent gate can function.

ALTER TABLE public.mentee_profiles
  ADD COLUMN IF NOT EXISTS mentor_visibility_consent boolean DEFAULT false;

-- Backfill existing rows to false (consent must be explicitly granted)
UPDATE public.mentee_profiles
  SET mentor_visibility_consent = false
  WHERE mentor_visibility_consent IS NULL;

-- Add comment for documentation
COMMENT ON COLUMN public.mentee_profiles.mentor_visibility_consent IS
  'Consent gate: when true, mentors with active relationship or pending request can read this mentee profile. Default false — must be explicitly granted by mentee.';
