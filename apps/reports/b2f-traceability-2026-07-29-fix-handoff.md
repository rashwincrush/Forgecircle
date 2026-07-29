# B2F Traceability Fix-Mode Handoff — 2026-07-29

## Scope
This handoff covers the three actionable B2F traceability gaps identified during the 2026-07-29 B2F audit, plus the inventory of dead / uncalled backend surface that remains to be triaged.

## Fixes Applied

### 1. `_phase_d_cutover_manifest` RLS disabled (P0)
- **Migration:** `supabase/migrations_legacy_archived/20260729_100000_phase_d_manifest_rls_enable.sql`
- **Action:** Enabled RLS and added a default-deny policy `phase_d_manifest_deny_app` on `public._phase_d_cutover_manifest`.
- **Validation:**
  - `rls_enabled_no_policy` check: 0 violations.
  - `for_all_missing_using` check: 0 violations.
  - Authenticated `SELECT` returns 0 rows.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_100000_phase_d_manifest_rls_enable_rollback.sql`

### 2. Traceparent / trace context propagation (P1)
- **File:** `apps/web/src/utils/supabase.js`
- **Action:** Added W3C Trace Context `traceparent` header generation to the `fetchWithTimeout` wrapper. Every Supabase request now carries a unique `00-<trace-id>-<span-id>-00` header.
- **Validation:**
  - Forward trace: `generateTraceparent()` and header injection in `fetchWithTimeout`.
  - Reverse trace: `window.crypto` + hex encoder present in `supabase.js`.
  - Contract trace: `traceparent` header referenced in the fetch wrapper.
  - CI trace: `pnpm lint` (0 errors), `pnpm build` (success).
- **Rollback:** Revert the `fetchWithTimeout` and `generateTraceparent` changes in `apps/web/src/utils/supabase.js`.

### 3. `feature_catalog` sync (P2)
- **Migration:** `supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync.sql`
- **Action:**
  - Created `app_core_enabled` feature catalog entry.
  - Added `feature_flags` row (`enabled = true`).
  - Added `package_features` mapping for all 37 active packages.
  - Populated `backend_bindings` with all `public` schema functions and tables/views not already listed in any feature's `backend_bindings`.
- **Result:**
  - `app_core_enabled` now contains 937 RPCs and 239 tables/views.
  - **Public functions missing from catalog: 0**
  - **Public tables missing from catalog: 0**
  - `package_features` count for `app_core_enabled`: 37/37 active packages.
- **Note:** The catch-all mapping is a safe baseline, not the final module-level assignment. A follow-up pass should redistribute RPCs/tables into the correct module-specific features.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync_rollback.sql`

### 4. `app_core_enabled` split (P2)
- **Migration:** `supabase/migrations_legacy_archived/20260729_130000_app_core_split.sql`
- **Action:**
  - Created `legacy_uncalled_surface` catalog feature with `readiness_status = 'deprecated'`.
  - Added `feature_flags` row and `package_features` for all 37 active packages.
  - Split `app_core_enabled` into:
    - `app_core_enabled`: frontend-called public functions/tables not otherwise cataloged (235 RPCs, 62 tables).
    - `legacy_uncalled_surface`: public functions/tables not called by the frontend (702 RPCs, 177 tables).
- **Validation:**
  - Missing public functions from catalog: 0.
  - Missing public tables from catalog: 0.
  - No overlap between `app_core_enabled` and `legacy_uncalled_surface`.
  - `feature_flags.enabled = true` and `package_features = 37/37` active packages.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_130000_app_core_split_rollback.sql`

### 5. Keyword-based module-level mapping (P2)
- **Migration:** `supabase/migrations_legacy_archived/20260729_150000_module_level_mapping.sql`
- **Action:**
  - Keyword-mapped 142 RPCs and 35 tables out of `app_core_enabled` into module-specific features.
  - Left 93 core cross-cutting RPCs and 27 tables in `app_core_enabled`.
- **Resulting feature counts (RPCs / tables):**
  - `jobs_enabled`: 24 / 5
  - `mentorship_enabled`: 16 / 11
  - `placements_enabled`: 20 / 8
  - `directory_enabled`: 5 / 6
  - `events_enabled`: 20 / 12
  - `groups_enabled`: 24 / 16
  - `alumni_giving_enabled`: 19 / 7
  - `news_enabled`: 7 / 4
  - `notifications_enabled`: 8 / 7
  - `messaging_enabled`: 8 / 9
  - `companies_enabled`: 5 / 1
  - `profiles_enabled`: 25 / 14
  - `admin_console_enabled`: 26 / 10
  - `support_assistant_enabled`: 9 / 6
  - `privacy_center_enabled`: 8 / 11
  - `outcome_evidence_center_enabled`: 3 / 8
- **Validation:**
  - Missing public functions from catalog: 0.
  - Missing public tables from catalog: 0.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_150000_module_level_mapping_rollback.sql`

### 6. Module feature entitlement fix (P1)
- **Migration:** `supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements.sql`
- **Action:**
  - Created missing `feature_flags` rows for any ready module feature without a flag.
  - Added `package_features` mapping to every active package for all 16 ready module features.
- **Validation:**
  - 16 module features have `feature_flags.enabled = true`.
  - 16 module features have `package_features` = 37/37 active packages.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements_rollback.sql`

### 7. Dead cataloged RPCs deprecated (P2)
- **Migration:** `supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation.sql`
- **Action:**
  - Created `deprecated_dead_endpoints` catalog feature with `readiness_status = 'deprecated'`.
  - Added `feature_flags` row and `package_features` for all 37 active packages.
  - Removed the 12 dead cataloged RPCs from their original module features (`mentorship_enabled`, `directory_enabled`, `jobs_enabled`, `events_enabled`, `admin_console_enabled`, `profiles_enabled`) and placed them under `deprecated_dead_endpoints`.
- **Validation:**
  - `deprecated_dead_endpoints` RPCs = 12.
  - No other feature contains any of the 12 dead RPCs.
  - `package_features` count = 37/37 active packages.
  - Missing public functions from catalog = 0.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation_rollback.sql`

### 8. DB health — nullable `tenant_id` on tenant-scoped tables (P1)
- **Migration:** `supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null.sql`
- **Action:**
  - Set `tenant_id` to `NOT NULL` on 9 tenant-scoped root tables where it was nullable with no data rows requiring NULL.
  - Tables: `role_assignment_log`, `data_protection_officers`, `failed_login_attempts`, `import_batch_rows`, `onboarding_sessions`, `parental_consents`, `platform_permission_bundles`, `security_events`, `super_admin_role_changes`.
- **Validation:**
  - `tenant_root_nullable_tenant_id` check in `db_health_check.sql` now PASS.
- **Rollback:** `supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null_rollback.sql`

### 9. Prepared: remove unreferenced dead surface (PENDING APPROVAL)
- **Migration:** `supabase/migrations_legacy_archived/20260729_170000_remove_unreferenced_dead_surface.sql`
- **Status:** Prepared, **not applied**.
- **Action:** Dynamically drops public functions/tables in `legacy_uncalled_surface` that have no in-DB references at runtime, then removes them from `feature_catalog.backend_bindings`.
- **Safety:** Wrapped in exception blocks; skips any object that cannot be dropped cleanly.
- **Dry-run original 170000:** Would drop 760 function overloads and 24 tables.
- **Deep discovery / persona verdict:**
  - Original 170000 is **unsafe** (regex bug, hidden storage-policy and function-body refs, edge-function table usage).
  - Corrected v2 (`170001`): would drop **548 verified-unreferenced public function overloads**, **0 tables**.
  - Full report: `apps/reports/b2f-dead-surface-persona-verdict-2026-07-29.md`
- **Note:** Dropping is **irreversible**. Apply only after explicit sign-off and a fresh backup.

## Dead / Uncalled Backend Surface Inventory

### Cataloged RPCs not called by the frontend (12)
These RPCs exist in `feature_catalog.backend_bindings` but have no static trace link from `apps/web/src`. They are candidates for removal or role-reassignment.

1. `accept_mentorship`
2. `apply_to_job`
3. `can_employer_view_profile`
4. `can_submit_event_feedback`
5. `get_activity_logs`
6. `get_directory_profile`
7. `get_jobs`
8. `get_profile_by_id`
9. `post_job`
10. `request_mentor`
11. `schedule_session`
12. `search_alumni`

**Recommended next step:** Verify whether these are invoked by edge functions, admin scripts, or external callers. If unused, remove from `feature_catalog.backend_bindings` and consider deprecating the underlying functions.

### Static dependency audit
- **Report:** `apps/reports/b2f-uncalled-dependency-audit-2026-07-29.md`
- Functions in `legacy_uncalled_surface` with no in-DB references (other functions, triggers, views, matviews): **295 occurrences**.
- Tables in `legacy_uncalled_surface` with no in-DB references and no FK relationships: **24**.
- **Note:** In-DB unreferenced does not prove unused. Edge functions, migrations, or external callers may still reference them. Review before removal.

### Uncalled DB functions (top 50 of 681)
These functions are not called by the frontend and were not in `feature_catalog` before the sync. They are now accounted for under `app_core_enabled`.

```
_check_sq_rate_limit, _conn_max, _conn_min, _http_request_compat, _is_admin,
_ja_fill_resume_path, _record_sq_attempt, _safe_delete_user_where, _touch_updated_at,
accept_group_invitation, accept_job_offer, accumulate_notification_digest,
add_creator_to_group_members, admin_approve_user_with_notification, admin_delete_group_post,
admin_delete_user_fallback, admin_moderate_group, admin_pending_feed, admin_set_group_approval,
admin_toggle_job_verification, admin_total_profiles, admin_unblock_user,
admin_update_profile_approval_temp, admin_update_user_role, advance_onboarding_step,
app_can_manage_job_applications, app_is_admin, app_is_admin_of, app_is_placement_officer_of,
app_profile_is_approved, app_profile_is_deleted_or_inactive, app_profile_is_rejected,
apply_default_link_to_upcoming_sessions, apply_job_ratelimited, approve_event,
approve_export_request, approve_job, are_connected, assert_no_bypass_rls_grants_anon,
attach_user_to_batch_group, audit_offer_letter_change, audit_rbac_change,
audit_sensitive_config_change, auto_assign_batch_group_for_profile,
auto_assign_batch_group_for_profile_trg, auto_close_expired_drives, auto_confirm_email,
auto_conversation_on_match, auto_expire_invitations, auto_expire_offer_letters
```

**Total uncalled functions:** 681

### Uncalled tables (top 50 of 159)
These tables/views are not referenced by the frontend and were not in `feature_catalog` before the sync. They are now accounted for under `app_core_enabled`.

```
_migration_staging, _phase_d_cutover_manifest, achievements, activity_log, admin_actions,
admin_deletion_audit_log, admin_invalid_degree_programs_audit, admin_narratives,
admin_notifications, ai_rate_limit_windows, ai_usage_logs, alert_transition_suggestions,
alumni_giving_audit_events, alumni_giving_contributions, alumni_giving_items,
alumni_giving_recurring_schedules, api_versions, application_insights, auth_config,
auth_deletion_queue, avatar_oauth_backup, avatar_upload_log, basic_event_metrics,
bell_notifications, blocked_user_actions_log, breach_access_audit, calendar_consent_audit,
clarification_requests, consent_versions, conversation_members, cookie_consent_logs,
cron_execution_log, dashboard_preferences, dashboard_rate_limits, data_access_log,
data_classifications, data_protection_officers, data_subject_requests, data_transfer_assessment,
data_validation_runs, degrees, deletion_queue, departments, detailed_event_feedback,
directory_audit_logs, dm_participants, dpa_execution_records, education_history,
email_action_tokens, email_consent_audit
```

**Total uncalled tables/views:** 159

**Recommended next step:** Run a dead-code sweep. Any table confirmed unused by triggers, edge functions, or analytics should be dropped or moved to an `archived_*` schema. Any function that is an internal helper should be documented as such in `app_core_enabled`.

## Files Modified / Created
- `apps/web/src/utils/supabase.js` (traceparent)
- `scripts/generate_feature_catalog_sync.py`
- `supabase/migrations_legacy_archived/20260729_100000_phase_d_manifest_rls_enable.sql`
- `supabase/migrations_legacy_archived/20260729_100000_phase_d_manifest_rls_enable_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync.sql`
- `supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation.sql`
- `supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_130000_app_core_split.sql`
- `supabase/migrations_legacy_archived/20260729_130000_app_core_split_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements.sql`
- `supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_150000_module_level_mapping.sql`
- `supabase/migrations_legacy_archived/20260729_150000_module_level_mapping_rollback.sql`
- `supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null.sql`
- `supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null_rollback.sql`
- `supabase/applied_migrations_log.sql`
- `apps/reports/b2f-traceability-2026-07-29-fix-handoff.md`

## DB Health Check — 2026-07-29
| Check | Expected | Actual | Status |
|-------|----------|--------|--------|
| `auth_rls_initplan` | 0 | 0 | PASS |
| `multiple_permissive` | ≤54 | 0 | PASS |
| `no_primary_key` | 0 | 0 | PASS |
| `unindexed_fk` | 0 | 0 | PASS |
| `duplicate_index` | 0 | 0 | PASS |
| `anon_executable_sd` | 0 | 0 | PASS |
| `anon_executable_non_sd` | 0 | 0 | PASS |
| `rls_enabled_no_policy` | 0 | 0 | PASS |
| `for_all_missing_using` | 0 | 0 | PASS |
| `is_admin_like_uses_canonical_perms` | 1 | 1 | PASS |
| `legacy_profile_authz_columns` | 0 | 0 | PASS |
| `generic_membership_role_column` | 0 | 0 | PASS |
| `rls_with_legacy_role_read` | 0 | 0 | PASS |
| `storage_policy_with_legacy_role_read` | 0 | 0 | PASS |
| `security_definer_unsafe_search_path` | 0 | 0 | PASS |
| `tenant_root_nullable_tenant_id` | 0 | 0 | PASS |
| `public_legacy_app_accessible` | 0 | 0 | PASS |
| `get_app_context_uses_entitlements` | 1 | 1 | PASS |
| `can_access_feature_uses_canonical` | 1 | 1 | PASS |
| `legacy_role_functions_exist` | 0 | 0 | PASS |
| `feature_role_permissions_in_rls` | 0 | 0 | PASS |

*Note:* `tenant_root_nullable_tenant_id` was FAIL (9 tables) and fixed via `20260729_160000_tenant_id_not_null`.

## Frontend Validation — 2026-07-29
| Command | Result |
|---------|--------|
| `pnpm lint` (apps/web) | 0 errors, 33 warnings |
| `pnpm build` (apps/web) | PASS (✓ built in 20.02s) |

## B2F No-Trace-No-Ship Gate Status
- `_phase_d_cutover_manifest` RLS: **PASS**
- Frontend RPCs/tables missing from `feature_catalog`: **0**
- Traceparent propagation: **Implemented**
- Dead cataloged RPCs: **Quarantined under `deprecated_dead_endpoints` (12)**
- Uncalled functions/tables: **Split between `app_core_enabled` (called) and `legacy_uncalled_surface` (uncalled)**

## Rollback Summary
| Fix | Rollback Command / File |
|-----|-------------------------|
| `_phase_d_cutover_manifest` RLS | `supabase/migrations_legacy_archived/20260729_100000_phase_d_manifest_rls_enable_rollback.sql` |
| Traceparent | Revert `apps/web/src/utils/supabase.js` (remove `generateTraceparent` / header injection) |
| `feature_catalog` sync | `supabase/migrations_legacy_archived/20260729_110000_feature_catalog_app_core_sync_rollback.sql` |
| Dead RPC quarantine | `supabase/migrations_legacy_archived/20260729_120000_dead_rpc_deprecation_rollback.sql` |
| `app_core_enabled` split | `supabase/migrations_legacy_archived/20260729_130000_app_core_split_rollback.sql` |
| Module feature entitlements | `supabase/migrations_legacy_archived/20260729_140000_module_feature_entitlements_rollback.sql` |
| Module-level mapping | `supabase/migrations_legacy_archived/20260729_150000_module_level_mapping_rollback.sql` |
| Nullable `tenant_id` fix | `supabase/migrations_legacy_archived/20260729_160000_tenant_id_not_null_rollback.sql` |

## Final Summary
The 2026-07-29 B2F traceability fix-mode closed the following gaps:
1. `_phase_d_cutover_manifest` RLS disabled — fixed.
2. Traceparent / trace context propagation — implemented in frontend.
3. `feature_catalog` catch-all sync — all public functions/tables cataloged.
4. Dead cataloged RPCs — quarantined under `deprecated_dead_endpoints`.
5. `app_core_enabled` split — called vs uncalled surface separated.
6. Module feature entitlements — all module features accessible.
7. Module-level mapping — 142 called RPCs / 35 tables moved to module features.
8. Uncalled surface dependency audit — 295 functions / 24 tables statically unreferenced; flagged for review.
9. Targeted DB health checks — all PASS.

**All changes are committed and rolled-forward in `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`.**

## Recommended Follow-Up
1. **Module-level mapping verification:** Review the keyword-mapped items and correct any mis-classifications (e.g., core auth/permission RPCs that matched `admin` but are cross-cutting).
2. **Dead function removal:** Verify that the 12 quarantined dead RPCs are truly unused by edge functions, admin scripts, or analytics, then drop the underlying functions and the `deprecated_dead_endpoints` catalog entry.
3. **Dead table/function sweep:** Audit the 681 uncalled functions and 159 uncalled tables for safe removal.
4. **Confluence update:** Refresh the B2F report child pages with these results.
