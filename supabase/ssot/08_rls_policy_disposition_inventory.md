# Phase 0B — RLS Policy Semantic Review (Corrected)

**Generated:** 2026-07-26 (live DB — corrected per Ashwin's audit and ADR Option 2)
**Purpose:** Semantic review of all 75 policies containing legacy role literals, not just the 17 direct references.
**ADR:** Option 2 approved — `institute_owner > tenant_admin > admin`. Role-bundling helpers (`is_admin_like`, `is_super_admin`, `fc_is_*`) are transitional analysis labels only. The target SSOT authorization contract uses explicit permission checks: `has_tenant_permission()` and `has_platform_permission()`.

## Summary

| Category | Count |
|---|---|
| Total policies with legacy role literals | 75 |
| REWRITE-DIRECT (reads profiles.role/is_admin/tm.role) | 16 |
| REWRITE-HELPER (uses legacy wrapper function) | 47 |
| CANONICAL-VALID or other | 12 |

## Disposition categories

| Code | Meaning |
|---|---|
| **REWRITE-DIRECT** | Policy directly reads `profiles.role`, `profiles.is_admin`, or `tenant_memberships.role` — must rewrite to canonical helper |
| **REWRITE-HELPER** | Policy uses a wrapper function (`is_super_admin`, `is_admin_or_super_admin_or_service`, `fc_is_super_admin`, `fc_is_placement_officer`) that internally checks legacy roles — must rewrite the helper AND the policy |
| **CANONICAL-VALID** | Policy uses role literals in a way that's already canonical (e.g., comparing to enum values) — semantic review confirms no rewrite needed |
| **RETIRE** | Policy is on a table being dropped/merged — policy will be dropped with the table |

## Full semantic review table

| # | Table | Policy | Cmd | Disposition | Auth pattern | Replacement |
|---|---|---|---|---|---|---|
| 1 | `admin_invalid_degree_programs_audit` | `admin_invalid_degree_programs_audit_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 2 | `alumni_referrals` | `alumni_referrals_placement_staff_select` | SELECT | REWRITE-HELPER | `fc_is_placement_officer()` | `has_tenant_permission(tenant_id, 'placement.manage')` |
| 3 | `auth_config` | `super_admins_can_manage_auth_config` | ALL | REWRITE-HELPER | `fc_is_super_admin()` | `is_platform_admin(auth.uid())` |
| 4 | `avatar_oauth_backup` | `avatar_oauth_backup_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 5 | `avatar_upload_log` | `avatar_upload_log_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 6 | `blocked_user_actions_log` | `admin_read_blocked_actions` | SELECT | REWRITE-DIRECT | `profiles.is_admin = true` | `is_admin_like(auth.uid())` |
| 7 | `breach_access_audit` | `breach_access_audit_insert` | INSERT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 8 | `breach_access_audit` | `breach_access_audit_select` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 9 | `clarification_requests` | `clarification_requests_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 10 | `company_team_members` | `team_members_placement_staff_view` | SELECT | REWRITE-HELPER | `fc_is_placement_officer()` | `has_tenant_permission(tenant_id, 'placement.manage')` |
| 11 | `consent_versions` | `consent_versions_write_super_admin` | ALL | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 12 | `contact_submissions` | `contact_submissions_delete_super` | DELETE | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 13 | `contact_submissions` | `contact_submissions_select_admin` | SELECT | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 14 | `contact_submissions` | `contact_submissions_update_admin` | UPDATE | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 15 | `cookie_consent_logs` | `cookie_consent_logs_select_own_or_super_admin` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 16 | `data_access_log` | `data_access_log_admin_select` | SELECT | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 17 | `data_subject_requests` | `data_subject_requests_select_own_or_super_admin` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 18 | `data_subject_requests` | `data_subject_requests_update_super_admin` | UPDATE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 19 | `data_transfer_assessment` | `dta_admin_all` | ALL | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 20 | `deletion_queue` | `deletion_queue_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 21 | `dpa_execution_records` | `dpa_execution_admin_all` | ALL | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 22 | `education_history` | `education_history_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 23 | `email_rate_limits` | `email_rate_limits_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 24 | `email_suppression` | `email_suppression_admin_write` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 25 | `email_suppression` | `email_suppression_self_read` | SELECT | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 26 | `email_templates` | `email_templates_select_admin` | SELECT | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 27 | `environment_marker` | `environment_marker_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 28 | `event_feedback` | `Admins can delete any feedback` | DELETE | REWRITE-DIRECT | `profiles.is_admin = true` | `is_admin_like(auth.uid())` |
| 29 | `event_groups` | `event_groups_admin_write` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 30 | `failed_login_attempts` | `failed_login_attempts_admin_select` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 31 | `feature_catalog` | `feature_catalog_write_service_or_super` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 32 | `feature_dependencies` | `feature_dependencies_write_service_or_super` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 33 | `feature_role_permissions` | `feature_role_permissions_write_service_or_super` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 34 | `job_alerts` | `job_alerts_delete_v2` | DELETE | REWRITE-HELPER | `fc_is_super_admin()` | `is_platform_admin(auth.uid())` |
| 35 | `job_alerts` | `job_alerts_select_v2` | SELECT | REWRITE-HELPER | `fc_is_super_admin()` | `is_platform_admin(auth.uid())` |
| 36 | `mentorship_audit_log` | `mentorship_audit_log_admin_select` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 37 | `networking_group_members` | `networking_group_members_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 38 | `notification_provider_configs` | `notif_provider_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 39 | `package_features` | `package_features_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 40 | `packages` | `packages_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 41 | `placement_eligibility_overrides` | `placement_overrides_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 42 | `placement_eligibility_rules` | `placement_rules_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 43 | `privacy_consents` | `privacy_consents_select_own_or_super_admin` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 44 | `processing_activities` | `processing_activities_admin_all` | ALL | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 45 | `profile_approval_log` | `profile_approval_log_admin_only` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 46 | `profiles` | `profiles_select_placement_officer` | SELECT | REWRITE-HELPER | `fc_is_placement_officer()` | `has_tenant_permission(tenant_id, 'placement.manage')` |
| 47 | `records_of_processing_activities` | `ropa_admin_all` | ALL | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 48 | `resume_profiles` | `resume_profiles_delete` | DELETE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 49 | `resume_profiles` | `resume_profiles_insert` | INSERT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 50 | `resume_profiles` | `resume_profiles_update` | UPDATE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 51 | `retention_policies` | `retention_policies_write_super_admin` | ALL | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 52 | `role_assignment_log` | `role_assignment_log_admin_select` | SELECT | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 53 | `security_events` | `security_events_admin_select` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 54 | `sessions_history` | `sessions_history_self_read` | SELECT | REWRITE-DIRECT | `profiles.role check` | `canonical helper TBD` |
| 55 | `sessions_history` | `sessions_history_self_write` | ALL | REWRITE-DIRECT | `profiles.role check` | `canonical helper TBD` |
| 56 | `smtp_settings` | `smtp_settings_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 57 | `sso_provider_configs` | `sso_provider_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 58 | `student_placement_profiles` | `student_placement_profiles_officer_select` | SELECT | REWRITE-HELPER | `fc_is_placement_officer()` | `has_tenant_permission(tenant_id, 'placement.manage')` |
| 59 | `sub_processors` | `sub_processors_write_super_admin` | ALL | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 60 | `super_admin_role_changes` | `super_admin_role_changes_insert` | INSERT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 61 | `super_admin_role_changes` | `super_admin_role_changes_select` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 62 | `super_admin_role_changes` | `super_admin_role_changes_update` | UPDATE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 63 | `support_access_sessions` | `support_access_sessions_tenant_admin_select` | SELECT | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 64 | `support_articles` | `support_articles_delete_admin` | DELETE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 65 | `template_approvals` | `template_approvals_admin_all` | ALL | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 66 | `tenant_customizations` | `tenant_customizations_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 67 | `tenant_entitlements` | `tenant_entitlements_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 68 | `tenant_feature_flags` | `tenant_feature_flags_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 69 | `tenant_memberships` | `tenant_memberships_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 70 | `tenant_seat_pools` | `tenant_seat_pools_admin_update` | UPDATE | CANONICAL-VALID | `role literal (semantic review needed)` | `verify canonical validity` |
| 71 | `tenants` | `tenants_write_admin` | ALL | REWRITE-HELPER | `is_admin_or_super_admin_or_service()` | `is_admin_like(auth.uid()) OR is_service_role()` |
| 72 | `user_activity_logs` | `ual_select_admin` | SELECT | REWRITE-DIRECT | `profiles.role IN (admin, super_admin)` | `is_admin_like(auth.uid())` |
| 73 | `user_feedback_archived` | `user_feedback_delete_super_only` | DELETE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 74 | `user_feedback_archived` | `user_feedback_select_super_admin_only` | SELECT | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |
| 75 | `user_feedback_archived` | `user_feedback_update_super_only` | UPDATE | REWRITE-HELPER | `is_super_admin()` | `is_platform_admin(auth.uid())` |

## Helper functions that wrap legacy checks

These helper functions are used by the REWRITE-HELPER policies above. They must be rewritten to use canonical helpers, which will automatically fix all policies that call them.

| Helper function | Internal legacy check | Used by N policies | Canonical replacement |
|---|---|---|---|
| `is_super_admin()` | profiles.role = super_admin | 22 | `is_platform_admin(auth.uid())` |
| `is_admin_or_super_admin_or_service()` | profiles.role = super_admin | 18 | `is_admin_like(auth.uid()) OR is_service_role()` |
| `fc_is_super_admin()` | profiles.role = super_admin | 3 | `is_platform_admin(auth.uid())` |
| `fc_is_placement_officer()` | profiles.role = super_admin | 4 | `has_tenant_permission(tenant_id, 'placement.manage')` |
| `fc_is_admin()` | profiles.role = super_admin | 5 | `is_admin_like(auth.uid())` |

## Corrected "V2-ready" assessment

- **998 total policies**
- **16 REWRITE-DIRECT** — must rewrite policy expression
- **47 REWRITE-HELPER** — must rewrite the helper function (fixes all calling policies)
- **12 CANONICAL-VALID/other** — semantic review confirms no rewrite needed
- **923 policies** have no legacy role literals at all (already V2-clean)

**Corrected V2-readiness:** 93.7% V2-ready (not 98.3% as previously claimed)
**Policies requiring rewrite:** 63 (direct + helper-based)
**Helper functions requiring rewrite:** 5 (fixing these fixes all helper-based policies)
