-- Migration: convert_remaining_public_enum_columns_and_dependencies
-- Date: 2026-07-27
-- Purpose: Convert the 8 remaining forgecircle_ssot table columns that still
--   use public enum types to forgecircle_ssot enum types. This requires dropping
--   and recreating dependent constraints, partial indexes, defaults, and the
--   generated column is_profile_complete.

SET LOCAL search_path = 'forgecircle_ssot', 'public', 'pg_temp';

-- =============================================================================
-- 1. Drop constraints that reference public enum columns
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles  DROP CONSTRAINT IF EXISTS approval_status_valid;
ALTER TABLE forgecircle_ssot.profiles  DROP CONSTRAINT IF EXISTS ck_profiles_is_approved_consistent;
ALTER TABLE forgecircle_ssot.profiles  DROP CONSTRAINT IF EXISTS chk_alumni_degree_program;
ALTER TABLE forgecircle_ssot.profiles  DROP CONSTRAINT IF EXISTS chk_alumni_graduation_year;
ALTER TABLE forgecircle_ssot.profiles  DROP CONSTRAINT IF EXISTS profiles_role_check;
ALTER TABLE forgecircle_ssot.events    DROP CONSTRAINT IF EXISTS ck_events_is_approved_consistent;
ALTER TABLE forgecircle_ssot.groups    DROP CONSTRAINT IF EXISTS groups_visibility_consistency;
ALTER TABLE forgecircle_ssot.mentorship_requests DROP CONSTRAINT IF EXISTS mentorship_requests_status_check;

-- =============================================================================
-- 2. Drop indexes that reference public enum columns (regular + partial)
-- =============================================================================

DROP INDEX IF EXISTS forgecircle_ssot.profiles_role_idx;
DROP INDEX IF EXISTS forgecircle_ssot.profiles_role_is_active_is_deleted_idx;
DROP INDEX IF EXISTS forgecircle_ssot.profiles_role_approval_status_is_employer_is_active_is_dele_idx;
DROP INDEX IF EXISTS forgecircle_ssot.profiles_approval_status_idx;
DROP INDEX IF EXISTS forgecircle_ssot.profiles_approval_status_visibility_idx;

DROP INDEX IF EXISTS forgecircle_ssot.events_approval_status_idx;
DROP INDEX IF EXISTS forgecircle_ssot.events_approval_status_is_published_idx;
DROP INDEX IF EXISTS forgecircle_ssot.events_approval_status_created_at_idx;

DROP INDEX IF EXISTS forgecircle_ssot.groups_is_archived_visibility_is_approved_idx;

DROP INDEX IF EXISTS forgecircle_ssot.mentorship_requests_mentor_id_mentee_id_status_idx;

DROP INDEX IF EXISTS forgecircle_ssot.alumni_giving_contributions_status_idx;
DROP INDEX IF EXISTS forgecircle_ssot.alumni_giving_contributions_giving_item_id_contributor_id_idx;

DROP INDEX IF EXISTS forgecircle_ssot.alumni_giving_recurring_schedules_status_idx;

DROP INDEX IF EXISTS forgecircle_ssot.event_payment_records_status_idx;

-- =============================================================================
-- 3. Drop generated column that depends on profiles.role
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles DROP COLUMN IF EXISTS is_profile_complete;

-- =============================================================================
-- 4. Drop defaults before altering type
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles ALTER COLUMN role DROP DEFAULT;
ALTER TABLE forgecircle_ssot.profiles ALTER COLUMN approval_status DROP DEFAULT;
ALTER TABLE forgecircle_ssot.events ALTER COLUMN approval_status DROP DEFAULT;
ALTER TABLE forgecircle_ssot.groups ALTER COLUMN visibility DROP DEFAULT;
ALTER TABLE forgecircle_ssot.alumni_giving_contributions ALTER COLUMN status DROP DEFAULT;
ALTER TABLE forgecircle_ssot.alumni_giving_recurring_schedules ALTER COLUMN status DROP DEFAULT;
ALTER TABLE forgecircle_ssot.event_payment_records ALTER COLUMN status DROP DEFAULT;

-- =============================================================================
-- 5. Alter column types to target enums (text cast)
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles
  ALTER COLUMN role TYPE forgecircle_ssot.app_role_enum
    USING role::text::forgecircle_ssot.app_role_enum;

ALTER TABLE forgecircle_ssot.profiles
  ALTER COLUMN approval_status TYPE forgecircle_ssot.profile_approval_status
    USING approval_status::text::forgecircle_ssot.profile_approval_status;

ALTER TABLE forgecircle_ssot.events
  ALTER COLUMN approval_status TYPE forgecircle_ssot.approval_status
    USING approval_status::text::forgecircle_ssot.approval_status;

ALTER TABLE forgecircle_ssot.groups
  ALTER COLUMN visibility TYPE forgecircle_ssot.group_visibility_enum
    USING visibility::text::forgecircle_ssot.group_visibility_enum;

ALTER TABLE forgecircle_ssot.mentorship_requests
  ALTER COLUMN status TYPE forgecircle_ssot.mentorship_request_status
    USING status::text::forgecircle_ssot.mentorship_request_status;

ALTER TABLE forgecircle_ssot.alumni_giving_contributions
  ALTER COLUMN status TYPE forgecircle_ssot.alumni_giving_contribution_status
    USING status::text::forgecircle_ssot.alumni_giving_contribution_status;

ALTER TABLE forgecircle_ssot.alumni_giving_recurring_schedules
  ALTER COLUMN status TYPE forgecircle_ssot.alumni_giving_recurring_status
    USING status::text::forgecircle_ssot.alumni_giving_recurring_status;

ALTER TABLE forgecircle_ssot.event_payment_records
  ALTER COLUMN status TYPE forgecircle_ssot.event_payment_status
    USING status::text::forgecircle_ssot.event_payment_status;

-- =============================================================================
-- 6. Restore defaults with target enum types
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles ALTER COLUMN role SET DEFAULT 'alumni'::forgecircle_ssot.app_role_enum;
ALTER TABLE forgecircle_ssot.profiles ALTER COLUMN approval_status SET DEFAULT 'pending'::forgecircle_ssot.profile_approval_status;
ALTER TABLE forgecircle_ssot.events ALTER COLUMN approval_status SET DEFAULT 'pending'::forgecircle_ssot.approval_status;
ALTER TABLE forgecircle_ssot.groups ALTER COLUMN visibility SET DEFAULT 'public'::forgecircle_ssot.group_visibility_enum;
ALTER TABLE forgecircle_ssot.alumni_giving_contributions ALTER COLUMN status SET DEFAULT 'pending'::forgecircle_ssot.alumni_giving_contribution_status;
ALTER TABLE forgecircle_ssot.alumni_giving_recurring_schedules ALTER COLUMN status SET DEFAULT 'active'::forgecircle_ssot.alumni_giving_recurring_status;
ALTER TABLE forgecircle_ssot.event_payment_records ALTER COLUMN status SET DEFAULT 'pending_payment'::forgecircle_ssot.event_payment_status;

-- =============================================================================
-- 7. Recreate generated column is_profile_complete
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles
ADD COLUMN is_profile_complete boolean GENERATED ALWAYS AS (
  CASE
    WHEN (role = 'alumni'::forgecircle_ssot.app_role_enum) THEN ((email IS NOT NULL) AND (first_name IS NOT NULL) AND (last_name IS NOT NULL) AND (graduation_year IS NOT NULL) AND (degree_program IS NOT NULL))
    WHEN (role = 'student'::forgecircle_ssot.app_role_enum) THEN ((email IS NOT NULL) AND (first_name IS NOT NULL) AND (last_name IS NOT NULL) AND (expected_graduation_year IS NOT NULL) AND (degree_program IS NOT NULL))
    WHEN (role = 'employer'::forgecircle_ssot.app_role_enum) THEN ((email IS NOT NULL) AND (first_name IS NOT NULL) AND (last_name IS NOT NULL) AND (company_name IS NOT NULL))
    ELSE ((email IS NOT NULL) AND (first_name IS NOT NULL) AND (last_name IS NOT NULL))
  END
) STORED;

-- =============================================================================
-- 8. Recreate constraints with target enum types
-- =============================================================================

ALTER TABLE forgecircle_ssot.profiles
  ADD CONSTRAINT approval_status_valid
    CHECK (approval_status = ANY (ARRAY['approved'::forgecircle_ssot.profile_approval_status, 'pending'::forgecircle_ssot.profile_approval_status, 'rejected'::forgecircle_ssot.profile_approval_status]));

ALTER TABLE forgecircle_ssot.profiles
  ADD CONSTRAINT ck_profiles_is_approved_consistent
    CHECK (is_approved = (approval_status = 'approved'::forgecircle_ssot.profile_approval_status));

ALTER TABLE forgecircle_ssot.profiles
  ADD CONSTRAINT chk_alumni_degree_program
    CHECK (((role <> ALL (ARRAY['alumni'::forgecircle_ssot.app_role_enum, 'student'::forgecircle_ssot.app_role_enum])) OR (degree_program IS NOT NULL)));

ALTER TABLE forgecircle_ssot.profiles
  ADD CONSTRAINT chk_alumni_graduation_year
    CHECK (((role <> ALL (ARRAY['alumni'::forgecircle_ssot.app_role_enum, 'student'::forgecircle_ssot.app_role_enum])) OR (graduation_year IS NOT NULL)));

ALTER TABLE forgecircle_ssot.profiles
  ADD CONSTRAINT profiles_role_check
    CHECK ((role)::text = ANY (ARRAY['student'::text, 'alumni'::text, 'employer'::text, 'admin'::text, 'super_admin'::text, 'placement_officer'::text]));

ALTER TABLE forgecircle_ssot.events
  ADD CONSTRAINT ck_events_is_approved_consistent
    CHECK (is_approved = (approval_status = 'approved'::forgecircle_ssot.approval_status));

ALTER TABLE forgecircle_ssot.groups
  ADD CONSTRAINT groups_visibility_consistency
    CHECK (((visibility = 'private'::forgecircle_ssot.group_visibility_enum) = is_private));

ALTER TABLE forgecircle_ssot.mentorship_requests
  ADD CONSTRAINT mentorship_requests_status_check
    CHECK (status = ANY (ARRAY['pending'::forgecircle_ssot.mentorship_request_status, 'accepted'::forgecircle_ssot.mentorship_request_status, 'rejected'::forgecircle_ssot.mentorship_request_status, 'cancelled_by_user'::forgecircle_ssot.mentorship_request_status, 'cancelled_by_system'::forgecircle_ssot.mentorship_request_status]));

-- =============================================================================
-- 9. Recreate indexes with target enum columns
-- =============================================================================

CREATE INDEX profiles_role_idx ON forgecircle_ssot.profiles USING btree (role);
CREATE INDEX profiles_role_is_active_is_deleted_idx ON forgecircle_ssot.profiles USING btree (role, is_active, is_deleted);
CREATE INDEX profiles_role_approval_status_is_employer_is_active_is_dele_idx ON forgecircle_ssot.profiles USING btree (role, approval_status, is_employer, is_active, is_deleted, show_in_directory);
CREATE INDEX profiles_approval_status_idx ON forgecircle_ssot.profiles USING btree (approval_status);
CREATE INDEX profiles_approval_status_visibility_idx ON forgecircle_ssot.profiles USING btree (approval_status, visibility);

CREATE INDEX events_approval_status_idx ON forgecircle_ssot.events USING btree (approval_status);
CREATE INDEX events_approval_status_is_published_idx ON forgecircle_ssot.events USING btree (approval_status, is_published);
CREATE INDEX events_approval_status_created_at_idx ON forgecircle_ssot.events USING btree (approval_status, created_at DESC);

CREATE INDEX groups_is_archived_visibility_is_approved_idx ON forgecircle_ssot.groups USING btree (is_archived, visibility, is_approved);

CREATE INDEX mentorship_requests_mentor_id_mentee_id_status_idx ON forgecircle_ssot.mentorship_requests USING btree (mentor_id, mentee_id, status);

CREATE INDEX alumni_giving_contributions_status_idx ON forgecircle_ssot.alumni_giving_contributions USING btree (status);
CREATE UNIQUE INDEX alumni_giving_contributions_giving_item_id_contributor_id_idx ON forgecircle_ssot.alumni_giving_contributions USING btree (giving_item_id, contributor_id) WHERE (status = ANY (ARRAY['pending'::forgecircle_ssot.alumni_giving_contribution_status, 'payment_submitted'::forgecircle_ssot.alumni_giving_contribution_status, 'admin_verified'::forgecircle_ssot.alumni_giving_contribution_status, 'confirmed'::forgecircle_ssot.alumni_giving_contribution_status]));

CREATE INDEX alumni_giving_recurring_schedules_status_idx ON forgecircle_ssot.alumni_giving_recurring_schedules USING btree (status);

CREATE INDEX event_payment_records_status_idx ON forgecircle_ssot.event_payment_records USING btree (status);
