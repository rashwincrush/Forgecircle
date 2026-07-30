-- Migration: v5 Group-Level Roles & Capabilities
-- Objective: Add capability flags (is_mentee, is_event_organizer) to profiles,
-- normalize is_mentor to NOT NULL, and confirm group_members role check already
-- covers the canonical 4 group roles: owner, admin, moderator, member.

BEGIN;

-- 1. Add missing capability flags to profiles
ALTER TABLE profiles
  ADD COLUMN IF NOT EXISTS is_mentee boolean DEFAULT false,
  ADD COLUMN IF NOT EXISTS is_event_organizer boolean DEFAULT false;

-- 2. Backfill nulls and enforce NOT NULL + default false on the three flags
UPDATE profiles SET is_mentor = false WHERE is_mentor IS NULL;
UPDATE profiles SET is_mentee = false WHERE is_mentee IS NULL;
UPDATE profiles SET is_event_organizer = false WHERE is_event_organizer IS NULL;

ALTER TABLE profiles
  ALTER COLUMN is_mentor SET NOT NULL,
  ALTER COLUMN is_mentor SET DEFAULT false,
  ALTER COLUMN is_mentee SET NOT NULL,
  ALTER COLUMN is_mentee SET DEFAULT false,
  ALTER COLUMN is_event_organizer SET NOT NULL,
  ALTER COLUMN is_event_organizer SET DEFAULT false;

-- 3. Ensure group_members role check is present and aligned to 4 canonical roles
--    (idempotent: drop and recreate so the migration is self-describing)
ALTER TABLE group_members
  DROP CONSTRAINT IF EXISTS group_members_role_check;

ALTER TABLE group_members
  ADD CONSTRAINT group_members_role_check
  CHECK (role IN ('owner', 'admin', 'moderator', 'member'));

COMMIT;
