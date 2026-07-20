# CIRCLE-25 Placement Module — Local Compatibility Patch Report

## Summary
Applied a local-only compatibility patch (`supabase/scripts/local_fix_circle25_placement.sql`) to the local Postgres DB to add the missing `alumni_referrals` table, the missing placement RPCs, and their dependency functions/triggers. The patch was generated from `supabase/main_schema.sql` and adapted to the local V2 schema.

## Patch file
- `supabase/scripts/local_fix_circle25_placement.sql`
- Wrapped in `BEGIN; ... COMMIT;`
- Applied with: `psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres" -v ON_ERROR_STOP=1 -f <patch>`

## Objects applied
### Table
- `public.alumni_referrals` (with `tenant_id`, PK, FKs, indexes, triggers, RLS policies, grants)

### Missing RPCs (now created)
- `apply_to_placement_drive_secure(uuid, uuid, uuid)`
- `check_student_eligibility(uuid, uuid)`
- `check_student_eligibility_for_profile(uuid, uuid, uuid)`
- `get_drive_applicants(uuid)` and `get_drive_applicants(uuid, integer, integer)`
- `get_eligible_students_for_drive(uuid, uuid)`
- `get_my_referral_impact()`
- `get_placement_drive_summary(uuid)`
- `record_interview_feedback(uuid, text, text, integer)`
- `schedule_interview(uuid, timestamptz, integer, text)`
- `update_application_pipeline_status(uuid, text, text)`
- `update_placement_drive_status(uuid, text)`

### Dependency functions/triggers
- `set_updated_at()`
- `is_valid_drive_status_transition(text, text)`
- `populate_alumni_referral_on_apply()`
- `update_alumni_referral_outcome()`
- `notify_referral_conversion()`
- `fc_is_placement_admin()`, `fc_is_placement_staff()`, `fc_is_placement_officer()` (local no-arg overloads)
- `trg_job_applications_sync_ids` (bridges `applicant_id` ↔ `user_id`)
- `trg_notifications_canonical_sync` (bridges canonical `recipient_id/type/message/link/metadata` to local V2 columns)
- `trg_alumni_referrals_updated_at`, `trg_populate_alumni_referral`, `trg_referral_conversion_notify`, `trg_update_alumni_referral_outcome`

### Supporting schema compatibility additions
- `public.activity_events` table (canonical audit columns, PK, no RLS)
- Added columns to `public.jobs`: `is_active`, `job_origin`, `shared_by_profile_id`, `placement_visibility`, `posted_by`, `employer_owner_id`
- Added columns to `public.job_applications`: `applicant_id`, `placement_drive_id`, `placement_status`, `placement_notes`, `shortlisted_at`, `interview_scheduled_at`, `interview_round`, `interview_feedback`, `interview_notes`
- Added columns to `public.student_placement_profiles`: `profile_id`, `backlog_status`; backfilled missing `student_placement_profiles` rows for `student`/`alumni` profiles
- Added columns to `public.profiles`: `department`, `batch`
- Added columns to `public.placement_eligibility_rules`: `placement_drive_id`, `job_id`, `min_cgpa`, `max_backlogs`, `eligible_departments`, `eligible_batches`
- Added columns to `public.placement_eligibility_overrides`: `application_id`, `eligible` (generated from `is_eligible`)
- Added columns to `public.notifications`: `recipient_id`, `type`, `message`, `link`, `metadata`; set `tenant_id` default to `current_tenant_id()`

### Canonical-to-local text-type adaptations
- `check_student_eligibility`: `v_user_status != 'approved'::profile_approval_status` → `v_user_status != 'approved'`
- `get_eligible_students_for_drive`: `p.role = ANY(ARRAY['student','alumni'])` (text array); `p.approval_status = 'approved'`
- `alumni_referrals` placement-staff policy: `COALESCE(..., 'pending') = 'approved'` (text)

### Security grants
- Every new/replaced function/table: `REVOKE ALL ... FROM PUBLIC, anon;` and `GRANT ... TO authenticated, service_role;`.

## Verification
1. Object existence check confirmed:
   - `alumni_referrals` table exists.
   - All 11 missing RPCs (plus dependency functions) are present in `pg_proc`.
   - Pre-existing `create_placement_offer`, `respond_to_placement_offer`, `get_placement_outcome_summary` remain.

2. `supabase/scripts/db_health_check.sql` result (second run; first run hit a transient deadlock and was rerun):

| check_name | expected | actual | status |
|------------|----------|--------|--------|
| anon_executable_non_sd | 0 | 0 | PASS |
| anon_executable_sd | 0 | 0 | PASS |
| auth_rls_initplan | 0 | 0 | PASS |
| duplicate_index | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| multiple_permissive | 73 | 9 | PASS |
| no_primary_key | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| unindexed_fk | 0 | 0 | PASS |

## Issues encountered
- **First patch run failed** on `ALTER TABLE ... ADD CONSTRAINT IF NOT EXISTS` (Postgres does not support `IF NOT EXISTS` in `ADD CONSTRAINT`). Fixed by replacing those four statements with `DROP CONSTRAINT IF EXISTS ...; ALTER TABLE ... ADD CONSTRAINT ...;` in the patch.
- **First `db_health_check.sql` run deadlocked** between two backend processes. Re-ran immediately and it passed.

## Notes / compliance
- No application source code was edited.
- No files were committed or pushed.
- No secrets or credentials were touched.
- This is a local dev compatibility patch, not a Supabase migration.

## Rollback (manual)
To undo, drop the created objects and columns:
```sql
DROP TABLE IF EXISTS public.alumni_referrals CASCADE;
DROP TABLE IF EXISTS public.activity_events CASCADE;
DROP FUNCTION IF EXISTS public.apply_to_placement_drive_secure(uuid, uuid, uuid) CASCADE;
-- ... repeat for each created function/trigger/policy as needed
```
Full rollback can be derived from `supabase/scripts/local_fix_circle25_placement.sql` by reversing each statement.
