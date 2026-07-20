# CIRCLE-26 Privacy Center Local Compatibility Patch Report

## Objective
Bring the local ForgeCircle PostgreSQL instance into compatibility with the CIRCLE-26 Privacy Center module by creating the missing tables, constraints, indexes, RLS policies, grants and RPCs defined in `supabase/main_schema.sql`, and by enabling the required feature flags.

## Patch file
- `supabase/scripts/local_fix_circle26_privacy_center.sql`
- Applied with: `psql "postgresql://postgres:postgres@127.0.0.1:54322/postgres?sslmode=disable" -v ON_ERROR_STOP=1 -f <patch_file>`

## Local DB state before patch
- Existing true feature flags: `privacy_center_enabled`, `gdpr_rights_enabled`, `breach_workflow_enabled`, `cookie_consent_enabled`
- Missing feature flags: `consent_management_enabled`, `export_control_enabled`, `subprocessor_registry_enabled`, `retention_policy_enabled`
- Two existing tables with an incompatible old shape: `consent_versions`, `sub_processors`
- None of the expected RPCs existed
- Helper functions `is_super_admin` (both signatures) and `get_user_role_safe` were missing

## What the patch did
1. Dropped any existing target tables (`CASCADE`) to remove the incompatible `consent_versions`/`sub_processors` schemas.
2. Created helper / dependent functions:
   - `public.set_updated_at()`
   - `public.tg_set_updated_at()`
   - `public.is_super_admin()` and `public.is_super_admin(uuid)`
   - `public.get_user_role_safe(uuid)`
   - Revoked `anon` / `PUBLIC` execute and granted `authenticated` / `service_role`.
3. Created tables (11 total):
   - `account_deletion_requests`
   - `consent_versions`
   - `cookie_consent_logs`
   - `data_subject_requests`
   - `export_audit_logs`
   - `export_requests`
   - `privacy_consents`
   - `privacy_incidents`
   - `retention_policies`
   - `sub_processors`
   - `user_data_exports` (dependency for `request_my_data_export` / `get_my_export_download_url`)
4. Added primary keys, unique constraints and foreign keys.
5. Created indexes.
6. Enabled RLS and created all policies from `main_schema.sql`.
7. Applied table and function grants; explicitly revoked `anon` / `PUBLIC` execute on created functions.
8. Created the 8 manifest RPCs:
   - `get_data_subject_requests_for_admin`
   - `get_my_cookie_consent_history`
   - `get_my_data_subject_requests`
   - `get_my_export_download_url`
   - `log_cookie_consent`
   - `request_my_data_export`
   - `submit_data_subject_request`
   - `update_data_subject_request`
9. Upserted all 8 privacy-center feature flags to `enabled = true`.

## Verification

### Tables
```
account_deletion_requests
consent_versions
cookie_consent_logs
data_subject_requests
export_audit_logs
export_requests
privacy_consents
privacy_incidents
retention_policies
sub_processors
user_data_exports
```
All 11 tables present.

### RPCs
All 8 functions present with correct signatures.

### Feature flags
```
              key              | enabled
-------------------------------+---------
 breach_workflow_enabled       | t
 consent_management_enabled    | t
 cookie_consent_enabled        | t
 export_control_enabled        | t
 gdpr_rights_enabled           | t
 privacy_center_enabled        | t
 retention_policy_enabled      | t
 subprocessor_registry_enabled | t
```

## DB health check
Ran `supabase/scripts/db_health_check.sql`:

```
             check_name             | expected | actual | status
------------------------------------+----------+--------+--------
 anon_executable_non_sd             |        0 |      0 | PASS
 anon_executable_sd                 |        0 |      0 | PASS
 auth_rls_initplan                  |        0 |      0 | PASS
 duplicate_index                    |        0 |      0 | PASS
 for_all_missing_using              |        0 |      0 | PASS
 multiple_permissive                |       73 |      8 | PASS
 no_primary_key                     |        0 |      0 | PASS
 placement_officer_in_is_admin_like |        1 |      1 | PASS
 rls_enabled_no_policy              |        0 |      0 | PASS
 unindexed_fk                       |        0 |      0 | PASS
```

All checks pass.

## Notes
- `consent_versions` and `sub_processors` had pre-existing, incompatible schemas; they were empty (`COUNT(*) = 0`), so they were dropped and recreated to match `main_schema.sql`.
- `user_data_exports` is not listed in the manifest table set but is required by two manifest RPCs (`request_my_data_export` / `get_my_export_download_url`); it was included as a dependency.
- A stray `public.test_ref()` function created during local debugging triggered a temporary `anon_executable_non_sd` failure; it was dropped and the health check re-run.

## Rollback
The patch is wrapped in `BEGIN; ... COMMIT;`. To roll back, restore from a pre-patch backup or re-run the inverse DDL. Because the patch drops and recreates `consent_versions` and `sub_processors`, any future data in those tables would be lost on re-application.

## Files touched
- Created: `supabase/scripts/local_fix_circle26_privacy_center.sql`
- Created: `apps/reports/CIRCLE-26_privacy_center_patch_report.md`

No source code, secrets, or git operations were modified.
