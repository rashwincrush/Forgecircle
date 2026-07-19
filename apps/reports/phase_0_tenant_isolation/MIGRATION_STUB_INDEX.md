# V2 Migration Stub Index

**Generated:** 2026-07-19T10:36:43.528847+00:00Z
**Source:** `postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live`
**Target:** `postgresql://postgres:postgres@127.0.0.1:54322/postgres`

| Order | File | Tables Covered | Unresolved Items |
|-------|------|----------------|------------------|
| 1 | `identity_core.sql` | `tenants`, `profiles`, `platform_memberships`, `tenant_memberships`, `tenant_customizations`, `tenant_module_entitlements` | 6 |
| 2 | `global_catalogs.sql` | `feature_catalog`, `packages`, `package_features`, `module_catalog`, `template_packs`, `degrees`, `degree_programs` | 5 |
| 3 | `alumni_directory.sql` | `alumni_profiles`, `student_placement_profiles`, `resume_profiles`, `profile_achievements` | 4 |
| 4 | `community_events_jobs.sql` | `groups`, `group_members`, `group_posts`, `events`, `event_attendees`, `event_rsvps`, `companies`, `jobs`, `job_applications`, `placement_drives` | 8 |
| 5 | `messaging_notifications_imports.sql` | `conversations`, `conversation_participants`, `messages`, `notifications`, `notification_preferences`, `import_batches`, `import_batch_rows`, `csv_import_history` | 8 |
| 6 | `audit_support_merge.sql` | `audit_events`, `audit_events`, `audit_events`, `support_tickets`, `support_ticket_messages`, `support_access_sessions` | 5 |

## Load Order

Run the stubs in the order listed above. Each stub is idempotent via `ON CONFLICT` clauses.

## Safety Rules
- Execute only in an isolated V2 rehearsal/clone environment.
- Use `service_role` or disable RLS during load.
- Re-enable RLS and run `db_health_check.sql` + `two_tenant_tests.sql` after data load.
- Resolve every item in `UNRESOLVED_MAPPING_DECISIONS.md` before cutover.

## Validation

Validated on 2026-07-19 in an isolated local Postgres environment.
See `V2_MIGRATION_STUBS_FOUR_STEP_VALIDATION_AND_REVERSE_ENGINEERING.md` for full evidence.

| Stub | Status |
|------|--------|
| `identity_core.sql` | PASS (after column/enum fixes) |
| `global_catalogs.sql` | PASS (after column fixes) |
| `alumni_directory.sql` | PASS (after column fixes) |
| `community_events_jobs.sql` | PASS (after column fixes) |
| `messaging_notifications_imports.sql` | PASS (after column fixes) |
| `audit_support_merge.sql` | PASS (after column fixes) |

- `db_health_check.sql`: 10/10 PASS after migration load and cleanup.
- `two_tenant_tests.sql`: PASS after migration load and cleanup.
- Synthetic tenant + profile migrated end-to-end into V2.
