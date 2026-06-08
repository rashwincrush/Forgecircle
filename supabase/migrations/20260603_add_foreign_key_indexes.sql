-- ============================================================================
-- PERFORMANCE FIX: Add indexes to critical foreign keys
-- Description: Performance improvement - add indexes to verified foreign keys
-- Risk: LOW - Indexes improve query performance
-- ============================================================================

-- job_applications (critical for job management)
create index if not exists idx_job_applications_job_id on job_applications(job_id);
create index if not exists idx_job_applications_applicant_id on job_applications(applicant_id);

-- jobs (critical for job management)
create index if not exists idx_jobs_posted_by on jobs(posted_by);

-- notifications (critical for user experience)
create index if not exists idx_notifications_user_id on notifications(user_id);

-- profile_degrees (critical for profile management)
create index if not exists idx_profile_degrees_profile_id on profile_degrees(profile_id);

-- profile_approval_audit (critical for audit trail)
create index if not exists idx_profile_approval_audit_profile_id on profile_approval_audit(profile_id);
create index if not exists idx_profile_approval_audit_admin_id on profile_approval_audit(admin_id);

-- user_connections (critical for networking)
create index if not exists idx_user_connections_user_a on user_connections(user_a);
create index if not exists idx_user_connections_user_b on user_connections(user_b);

-- group_members (critical for group management)
create index if not exists idx_group_members_group_id on group_members(group_id);
create index if not exists idx_group_members_user_id on group_members(user_id);

-- offer_letters (critical for recruitment)
create index if not exists idx_offer_letters_application_id on offer_letters(application_id);

-- ============================================================================
-- VERIFICATION:
-- Run this to verify all foreign keys have indexes:
-- select conrelid::regclass as table_name, conname as fk_name, 
--        conkey as fk_columns, confrelid::regclass as referenced_table
-- from pg_constraint
-- where contype = 'f'
-- and conrelid::regclass not in (
--   select distinct indexrelid::regclass 
--   from pg_index 
--   join pg_class on pg_class.oid = indexrelid
--   join pg_constraint on pg_constraint.conrelid = pg_class.oid
--   where pg_constraint.contype = 'f'
-- );
-- Should return 0 rows
-- ============================================================================
