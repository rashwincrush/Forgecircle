# Object Disposition Inventory — Part 1: Audit Or Security Migrate

Auto-generated from `supabase/scripts/object_disposition_inventory_generator.sql`.


| object_name | object_type | kind | rls_enabled | has_tenant_id | has_id | column_count | proposed_disposition | validation_rule |
|-------------|-------------|------|-------------|---------------|--------|--------------|----------------------|-----------------|
| activity_log | table | ordinary table | True | True | True | 7 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| activity_logs | table | ordinary table | True | True | True | 8 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| admin_analytics_audit_log | table | ordinary table | True | True | True | 7 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| admin_deletion_audit_log | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| admin_invalid_degree_programs_audit | table | ordinary table | True | False | True | 3 | audit_or_security_migrate |  |
| admin_user_logins | table | view | False | False | True | 4 | audit_or_security_migrate |  |
| ai_usage_logs | table | ordinary table | True | True | True | 15 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| alumni_giving_audit_events | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| avatar_upload_log | table | ordinary table | True | True | True | 4 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| blocked_user_actions_log | table | ordinary table | True | True | True | 7 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| breach_access_audit | table | ordinary table | True | False | True | 7 | audit_or_security_migrate |  |
| calendar_consent_audit | table | ordinary table | True | True | True | 11 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| cookie_consent_logs | table | ordinary table | True | True | True | 12 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| cron_execution_log | table | ordinary table | True | False | True | 8 | audit_or_security_migrate |  |
| data_access_log | table | ordinary table | True | False | True | 10 | audit_or_security_migrate |  |
| data_protection_officers | table | ordinary table | True | True | True | 10 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| directory_audit_logs | table | ordinary table | True | True | True | 10 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| email_consent_audit | table | ordinary table | True | True | True | 11 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| email_logs | table | ordinary table | True | True | True | 28 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| export_audit_logs | table | ordinary table | True | True | True | 18 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| failed_login_attempts | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| feature_access_audit | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| group_audit_log | table | ordinary table | True | True | True | 8 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| group_membership_audit | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| job_application_audit | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| job_portal_audit_log | table | ordinary table | True | True | True | 10 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| mentorship_audit_log | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| mentorship_schedule_audit | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| news_audit_log | table | ordinary table | True | True | True | 12 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| news_comment_audit_log | table | ordinary table | True | True | True | 10 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| notification_audit | table | ordinary table | True | True | True | 8 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| notification_audit_log | table | ordinary table | True | True | True | 11 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| notification_delivery_log | table | ordinary table | True | True | True | 11 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| profile_approval_audit | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| profile_approval_log | table | ordinary table | True | True | True | 14 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| role_assignment_log | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| security_events | table | ordinary table | True | True | True | 9 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| storage_backup_log | table | ordinary table | True | False | True | 8 | audit_or_security_migrate |  |
| super_admin_role_changes | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| support_search_logs | table | ordinary table | True | True | True | 11 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| user_activity_logs | table | ordinary table | True | True | True | 13 | audit_or_security_migrate | tenant_id NOT NULL FK to tenants |
| v_activity_log_admin | table | view | False | False | True | 24 | audit_or_security_migrate |  |
| v_audit_export | table | view | False | False | False | 8 | audit_or_security_migrate |  |