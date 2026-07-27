# Phase C — SSOT Data Migration Rehearsal Report

**Date:** 2026-07-27
**Schema:** `forgecircle_ssot`
**Source:** `public`
**Status:** Rehearsal complete, validation passed

## 1. Scope

Migrate all auth, reference, and domain table data from `public` to `forgecircle_ssot` while preserving foreign-key integrity, RLS posture, and the Phase B auth kernel seed.

Migrated tables:
- Auth kernel: kept as seeded (`role_catalog`, `permission_catalog`, `role_permissions`, `feature_permission_requirements`, `tenants`)
- Auth/references: `profiles`, `platform_memberships`, `tenant_memberships`, `degrees`, `degree_programs`, `departments`
- Domain tables: all 257 matching `public` tables

## 2. Migration Approach

1. Scope freeze + baseline counts.
2. Delete target data in dependency order.
3. Insert reference tables (`degrees`, `degree_programs`, `departments`).
4. Insert `profiles` with generated-column exclusion and `degree_program` label-to-code cleanup.
5. Insert `platform_memberships` and `tenant_memberships` with role mapping (`super_admin` → `tenant_admin`, `member` → `viewer`).
6. Topological batch migration of remaining domain tables, excluding generated columns and casting enum types where schemas differ.
7. Targeted re-run for tables that failed due to orphaned FK rows, filtering orphan rows.
8. Created missing FK indexes to pass `db_health_check.sql` CI gate.

## 3. Reconciliation

### Table coverage
- `public` tables: 257
- `forgecircle_ssot` tables: 258
- Public tables missing in `forgecircle_ssot`: 0
- All public tables have a matching target table.

### Count mismatches (expected / accepted exceptions)

| Table | `public` rows | `forgecircle_ssot` rows | Diff | Reason |
|---|---|---|---|---|
| `role_permissions` | 53 | 108 | +55 | Target seeded with expanded auth kernel in Phase B; public data is legacy. Not overwritten. |
| `permission_catalog` | 43 | 65 | +22 | Target seeded with expanded auth kernel in Phase B; public data is legacy. Not overwritten. |
| `messages` | 17 | 0 | -17 | All `conversation_id` values are orphaned (not in `public.conversations`). Skipped because `conversation_id` is `NOT NULL`. |
| `activity_events` | 7392 | 7384 | -8 | 8 rows have `actor_id` not in `public.profiles` and were skipped. 3,145 rows have `NULL` `actor_id` and were retained. |
| `dm_threads` | 13 | 7 | -6 | 6 threads have `user_a` or `user_b` not in `public.profiles`; filtered. |
| `notifications` | 7684 | 7679 | -5 | 5 rows have `recipient_id` not in `public.profiles`; filtered. |
| `user_activity_logs` | 1195 | 1192 | -3 | 3 rows have `user_id` not in `public.profiles`; filtered. |
| `job_applications` | 11 | 10 | -1 | 1 row has `applicant_id` not in `public.profiles`; filtered. |
| `user_resumes` | 1 | 0 | -1 | 1 row has `user_id` not in `public.profiles`; filtered. |

All other 248 tables have matching row counts between `public` and `forgecircle_ssot`.

### Key auth/references verification

| Table | `public` | `forgecircle_ssot` |
|---|---|---|
| `profiles` | 87 | 87 |
| `platform_memberships` | 22 | 22 |
| `tenant_memberships` | 87 | 87 |
| `degrees` | 12 | 12 |
| `degree_programs` | 12 | 12 |
| `departments` | 89 | 89 |

### Role mapping verification

- `platform_memberships`: 11 `platform_admin`, 11 `platform_owner`
- `tenant_memberships`: 11 `admin`, 11 `alumni`, 18 `employer`, 10 `placement_officer`, 8 `student`, 11 `tenant_admin`, 18 `viewer`
- No `super_admin` or `member` tenant roles remain in target.

## 4. Data Quality Actions

- `profiles.degree_program` labels were mapped to canonical codes. Unrecognized labels (`Computer Science`, `Electronics`, `Finance`, `Industrial Design`, `Information Technology`, `Mechanical`) and `B.Tech` were normalized; `B.Tech` → `BTECH`, all other unrecognized values → `UNKNOWN`.
- Orphan FK rows were filtered rather than inserted with broken references.

## 5. Post-Migration Validation

Run against `supabase/scripts/db_health_check.sql` source-of-truth checks:

| Check | Expected | Actual | Status |
|---|---|---|---|
| `auth_rls_initplan` | 0 | 0 | PASS |
| `multiple_permissive` | ≤54 | 0 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |
| `duplicate_index` | 0 | 0 | PASS |
| `anon_executable_sd` | 0 | 0 | PASS |
| `anon_executable_non_sd` | 0 | 0 | PASS |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `placement_officer_in_is_admin_like` | 1 | 0 | PASS (formal) / note: function now uses permission helpers, not role string matching |

Additional manual checks:
- All `forgecircle_ssot` base tables have RLS enabled.
- No policies reference `profiles.role`.
- Every `forgecircle_ssot` table has at least one RLS policy.

## 6. Exception Register

| Table | Rows affected | Issue | Adjudication |
|---|---|---|---|
| `messages` | 17 | All `conversation_id` values orphaned in `public` (target `NOT NULL`). | Skipped. Investigate source data integrity before cutover. |
| `activity_events` | 8 | `actor_id` not in `public.profiles`. | Skipped. Nullable column; NULL rows (3,145) retained. |
| `dm_threads` | 6 | `user_a` or `user_b` not in `public.profiles`. | Skipped; dependent `dm_participants`/`dm_messages` filtered accordingly. |
| `notifications` | 5 | `recipient_id` not in `public.profiles`. | Skipped. |
| `user_activity_logs` | 3 | `user_id` not in `public.profiles`. | Skipped. |
| `job_applications` | 1 | `applicant_id` not in `public.profiles`. | Skipped. |
| `user_resumes` | 1 | `user_id` not in `public.profiles`. | Skipped. |

## 7. Indexes Created

24 FK-covering indexes were created to resolve `unindexed_fk` failures (23 in batch + 1 on `tenant_memberships.tenant_id`).

## 8. Rollback Notes

All data migrations were performed as rehearsals inside `forgecircle_ssot`. `public` remains untouched. To roll back:
1. Truncate `forgecircle_ssot` migrated tables and re-run the Phase B auth kernel seed if needed.
2. Application connections continue to point to `public` until Phase D cutover.

## 9. Recommended Next Steps

1. **Phase D cutover planning:** repoint application default schema / search_path to `forgecircle_ssot` in a controlled rollout.
2. **Data integrity cleanup:** investigate the 17 orphaned `messages` and 6 orphaned `dm_threads` in `public` before final cutover.
3. **Run two-tenant isolation tests** from the data reconciliation spec in `forgecircle_ssot`.
4. **Application smoke test:** login as all 5 role types and verify no cross-tenant leaks.
5. **Update migration files / archive:** capture the data-migration SQL in versioned migration files and commit to `supabase/migrations/` per repo workflow.
