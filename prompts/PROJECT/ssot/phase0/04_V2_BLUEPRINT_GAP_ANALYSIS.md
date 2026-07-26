# V2 Blueprint Gap Analysis — Phase 0

Public tables: 222; Forge tables: 153

Public tables missing in forge: 89

Forge tables not in public: 20


## Migration Gaps (public tables intended for V2 but not yet in forge)

| Public Table | V2 Disposition | V2 Target | Gap |
|--------------|----------------|-----------|-----|
| activity_events | merge | audit_events | Merge target not yet populated from public |
| activity_log | merge | audit_events | Merge target not yet populated from public |
| activity_logs | merge | audit_events | Merge target not yet populated from public |
| admin_deletion_audit_log | merge | audit_events | Merge target not yet populated from public |
| admin_invalid_degree_programs_audit | merge | audit_events | Merge target not yet populated from public |
| ai_rate_limit_windows | merge | rate_limit_buckets | Merge target not yet populated from public |
| alumni_giving_audit_events | merge | audit_events | Merge target not yet populated from public |
| blocked_user_actions_log | merge | audit_events | Merge target not yet populated from public |
| calendar_consent_audit | merge | audit_events | Merge target not yet populated from public |
| cookie_consent_logs | merge | audit_events | Merge target not yet populated from public |
| cron_execution_log | merge | audit_events | Merge target not yet populated from public |
| dashboard_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |
| directory_audit_logs | merge | audit_events | Merge target not yet populated from public |
| export_audit_logs | merge | audit_events | Merge target not yet populated from public |
| feature_access_audit | merge | audit_events | Merge target not yet populated from public |
| group_membership_audit | merge | audit_events | Merge target not yet populated from public |
| ip_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |
| job_application_audit | merge | audit_events | Merge target not yet populated from public |
| job_portal_audit_log | merge | audit_events | Merge target not yet populated from public |
| mentorship_audit_log | merge | audit_events | Merge target not yet populated from public |
| mentorship_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |
| mentorship_schedule_audit | merge | audit_events | Merge target not yet populated from public |
| news_audit_log | merge | audit_events | Merge target not yet populated from public |
| news_comment_audit_log | merge | audit_events | Merge target not yet populated from public |
| notification_audit | merge | audit_events | Merge target not yet populated from public |
| notification_audit_log | merge | audit_events | Merge target not yet populated from public |
| payment_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |
| profile_approval_audit | merge | audit_events | Merge target not yet populated from public |
| profile_approval_log | merge | audit_events | Merge target not yet populated from public |
| registration_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |
| roles | merge | tenant_memberships / platform_memberships | Merge target not yet populated from public |
| sessions_history | merge | mentorship_sessions | Merge target not yet populated from public |
| user_activity_logs | merge | audit_events | Merge target not yet populated from public |
| user_data_deletion_requests | merge | data_subject_requests | Target table(s) missing in forge: data_subject_requests |
| user_invitations | migrate | tenant_invitations | Target table(s) missing in forge: tenant_invitations |
| user_rate_limits | merge | rate_limit_buckets | Merge target not yet populated from public |

## Forge-Only Tables (new canonical / redesigned)

Total: 20. Key canonical tables:

| Forge Table |
|-------------|
| alumni_profiles |
| audit_events |
| content_moderation |
| feature_permission_requirements |
| group_post_reports |
| invitations |
| module_catalog |
| oauth_tokens |
| permission_catalog |
| platform_memberships |
| profile_approval_workflow |
| rate_limits |
| role_catalog |
| security_events |
| storage_backup_log |
| storage_backup_summaries |
| support_access_sessions |
| tenant_module_entitlements |
| user_consents |
| whatsapp_webhook_log |

## Blueprint SQL Issues

| File | Issue |
|------|-------|
| supabase/schema_blueprints/forgecircle_v2/010_module_global_catalogs.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/004_module_events.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/011_module_audit_support.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/006_module_mentorship.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/000_bootstrap_core.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/000_bootstrap_core.sql | Contains profiles.role (legacy auth) |
| supabase/schema_blueprints/forgecircle_v2/003_module_groups_community.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/002_module_alumni_directory.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/007_module_messaging.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/seed_data.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/008_module_notifications.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/012_v2_indexes.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/009_module_imports.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/001_module_identity_admin.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/005_module_jobs_placements.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/04_alumni_directory.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/02_identity_core.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/02_identity_core.sql | Contains generic membership.role (legacy auth) |
| supabase/schema_blueprints/forgecircle_v2/final_migration/03_global_catalogs.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/06_messaging_notifications_imports.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/05_community_events_jobs.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/07_audit_support_merge.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/01_quarantine_and_helpers.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/final_migration/99_post_load_validation.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/audit_support_merge.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/global_catalogs.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/community_events_jobs.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/identity_core.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/identity_core.sql | Contains generic membership.role (legacy auth) |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/messaging_notifications_imports.sql | Contains public. schema qualification |
| supabase/schema_blueprints/forgecircle_v2/migration_stubs/alumni_directory.sql | Contains public. schema qualification |