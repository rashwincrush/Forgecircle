# ForgeCircle V2 Table Disposition Map - part3

## Notifications

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| admin_notifications | compatibility view | notifications | Admin-only notifications; expose as a compatibility view over V2 notifications with admin filter. |
| email_logs | migrate | email_logs | Email delivery logs; V2 notification/platform ops. |
| email_preferences | merge | notification_preferences | Per-user email preferences; fold into notification_preferences. |
| email_queue | migrate | email_queue | Outgoing email queue; V2 notification/platform ops. |
| email_suppression | migrate | email_suppression | Email suppression list; V2 notifications. |
| email_webhook_events | migrate | email_webhook_events | Email provider webhook events; V2 notifications ops. |
| notification_delivery_log | migrate | notification_delivery_log | Per-notification delivery attempts; V2 notifications. |
| notification_digest_queue | migrate | notification_digest_queue | Pending digest generation jobs; V2 notifications. |
| notification_digests | migrate | notification_digests | User notification digest settings; V2 notifications. |
| notification_events | migrate | notification_events | Notification-worthy events log; V2 notifications. |
| notification_preferences | migrate | notification_preferences | User notification preferences; V2 notifications Tier 3. |
| notification_provider_configs | migrate | notification_provider_configs | Notification provider configurations; V2 notifications. |
| notifications | migrate | notifications | User notifications root; V2 notifications Tier 1. |
| push_mock_outbox | drop | drop | Mock push notification outbox; not production data. |
| push_tokens | migrate | push_tokens | Push notification device tokens; V2 notifications. |
| whatsapp_mock_outbox | drop | drop | Mock WhatsApp outbox; not production data. |

## Imports

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| csv_import_history | migrate | import_batches | CSV import history; keep as V2 import batch history. |
| data_validation_runs | migrate | data_validation_runs | Import data validation runs; V2 imports. |
| import_batch_rows | migrate | import_batch_rows | Import batch row data; V2 imports Tier 2. |
| import_batches | migrate | import_batches | Import batch root; V2 imports Tier 1. |

## Audit/Support

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| activity_events | merge | audit_events | Canonical audit trail data; fold into V2 canonical audit_events. |
| activity_log | merge | audit_events | Older audit log; merge into audit_events. |
| activity_logs | merge | audit_events | Duplicate audit log variant; merge into audit_events. |
| admin_actions | merge | audit_events | Privileged admin actions; merge into audit_events. |
| admin_analytics_audit_log | merge | audit_events | Admin analytics audit data; merge into audit_events. |
| admin_deletion_audit_log | merge | audit_events | Deletion audit records; merge into audit_events. |
| admin_impersonation_sessions | migrate | support_access_sessions | Admin impersonation/support sessions; migrate to V2 support_access_sessions. |
| admin_invalid_degree_programs_audit | merge | audit_events | Audit of invalid degree programs; merge into audit_events. |
| admin_narratives | archive | archive | Admin narrative notes; historical, not on active V2 path. |
| alumni_giving_audit_events | merge | audit_events | Alumni giving audit events; merge into audit_events. |
| blocked_user_actions_log | merge | audit_events | Blocked user action log; merge into audit_events. |
| calendar_consent_audit | merge | audit_events | Calendar consent audit events; merge into audit_events. |
| clarification_requests | archive | archive | Empty clarification requests; historical support artifact. |
| cookie_consent_logs | merge | audit_events | Cookie consent log events; merge into audit_events for audit trail. |
| cron_execution_log | merge | audit_events | Cron execution records; operational audit; merge into audit_events. |
| directory_audit_logs | merge | audit_events | Directory audit logs; merge into audit_events. |
| email_consent_audit | merge | audit_events | Email consent audit events; merge into audit_events. |
| export_audit_logs | merge | audit_events | Export audit logs; merge into audit_events. |
| export_requests | migrate | export_requests | Data export requests; V2 audit/support. |
| feature_access_audit | merge | audit_events | Feature access audit; merge into audit_events. |
| group_audit_log | merge | audit_events | Group audit log; merge into audit_events. |
| group_membership_audit | merge | audit_events | Group membership audit; merge into audit_events. |
| job_application_audit | merge | audit_events | Job application audit log; merge into audit_events. |
| job_portal_audit_log | merge | audit_events | Job portal audit log; merge into audit_events. |
| mentorship_audit_log | merge | audit_events | Mentorship audit log; merge into audit_events. |
| mentorship_schedule_audit | merge | audit_events | Mentorship schedule audit; merge into audit_events. |
| news_audit_log | merge | audit_events | News audit log; merge into audit_events. |
| news_comment_audit_log | merge | audit_events | News comment audit; merge into audit_events. |
| notification_audit | merge | audit_events | Notification audit log (5,053 rows); merge into audit_events. |
| notification_audit_log | merge | audit_events | Duplicate notification audit log; merge into audit_events. |
| privacy_incidents | migrate | privacy_incidents | Privacy breach/incident records; audit/support. |
| profile_approval_audit | merge | audit_events | Profile approval audit; merge into audit_events. |
| profile_approval_log | merge | audit_events | Profile approval log (duplicate of audit); merge into audit_events. |
| support_article_feedback | migrate | support_article_feedback | Support article feedback; V2 audit/support. |
| support_articles | migrate | support_articles | Support articles; V2 audit/support knowledge base. |
| support_search_logs | archive | archive | Support search logs; operational/search history, archive. |
| support_ticket_messages | migrate | support_ticket_messages | Support ticket messages; V2 audit/support Tier 2. |
| support_ticket_status_history | migrate | support_ticket_status_history | Support ticket status history; V2 audit/support Tier 2. |
| support_tickets | migrate | support_tickets | Support tickets root; V2 audit/support Tier 1. |
| user_activity_logs | merge | audit_events | User activity logs; merge into audit_events. |
| user_feedback_archived | archive | archive | Archived user feedback; historical support data. |

## Global Catalogs

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| api_versions | migrate | api_versions | API version registry; global catalog. |
| auth_config | migrate | auth_config | Auth/SMTP configuration reference; global platform catalog. |
| consent_versions | migrate | consent_versions | Published consent policy versions; global catalog. |
| degree_programs | migrate | degree_programs | Degree program catalog; global catalog. |
| degrees | migrate | degrees | Degree catalog; global catalog. |
| departments | migrate | departments | Department catalog; global catalog used by directory/jobs. |
| email_template_versions | migrate | email_template_versions | Email template versioning; global catalog. |
| email_templates | migrate | email_templates | Email template definitions; global catalog. |
| environment_marker | migrate | environment_marker | Environment marker; global platform catalog. |
| feature_catalog | merge | module_catalog | Feature registry; fold into V2 module_catalog. |
| feature_dependencies | migrate | feature_dependencies | Feature dependency edges; global catalog. |
| feature_flags | migrate | feature_flags | Feature flags; global catalog. |
| feature_role_permissions | migrate | feature_role_permissions | Feature role permission mappings; global catalog. |
| module_templates | merge | module_catalog | Module templates; fold into V2 module_catalog. |
| package_features | merge | tenant_module_entitlements | Package-to-feature mappings; fold into tenant_module_entitlements. |
| packages | merge | tenant_module_entitlements | Sellable packages; package concepts map to module entitlements. |
| payment_settings | migrate | payment_settings | Payment provider settings; global/platform catalog. |
| permissions | archive | archive | Legacy permission key catalog; historical RBAC reference. |
| profile_field_templates | migrate | profile_field_templates | Profile field templates; global catalog/directory. |
| programs | migrate | programs | Academic program catalog; global catalog. |
| retention_policies | migrate | retention_policies | Data retention schedule; global catalog. |
| role_permissions | archive | archive | Legacy role-permission mappings; historical RBAC reference. |
| roles | merge | tenant_memberships / platform_memberships | Legacy role name catalog; role values seed V2 membership enums; retain reference. |
| smtp_settings | migrate | smtp_settings | SMTP/email provider settings; global platform catalog. |
| sub_processors | migrate | sub_processors | Sub-processor registry; global catalog/privacy. |
| template_approvals | migrate | template_approvals | Template approval workflow; global catalog. |
| template_pack_items | migrate | template_pack_items | Template pack items; global catalog. |
| template_packs | migrate | template_packs | Template pack root; global catalog. |
| tenant_customizations | migrate | tenant_customizations | Tenant-level branding/config overrides; V2 tenant overrides. |
| tenant_entitlements | merge | tenant_module_entitlements | Tenant-to-package entitlements; merge into V2 tenant_module_entitlements. |
| tenant_feature_flags | migrate | tenant_feature_flags | Per-tenant feature flag overrides; V2 tenant overrides. |
