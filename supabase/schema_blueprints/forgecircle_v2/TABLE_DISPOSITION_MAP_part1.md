# ForgeCircle V2 Table Disposition Map - part1

## Identity/Admin

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| _migration_staging | drop | drop | Staging table used for migrations; not a live V2 table. |
| account_deletion_requests | migrate | account_deletion_requests | User-initiated account deletion workflow; identity/admin. |
| ai_rate_limit_windows | merge | rate_limit_buckets | AI rate limit windows; merge into central rate_limit_buckets. |
| ai_usage_logs | migrate | ai_usage_logs | Active AI usage telemetry; keep in V2 platform ops. |
| alert_transition_suggestions | drop | drop | Empty ML/alert suggestion staging table; not needed. |
| application_insights | drop | drop | Empty application insights snapshot; unused. |
| auth_deletion_queue | drop | drop | Empty auth deletion queue; superseded by formal deletion request tables. |
| avatar_oauth_backup | drop | drop | Legacy OAuth avatar backup; not used for live rendering. |
| avatar_upload_log | drop | drop | Empty avatar upload log; not needed in V2. |
| contact_submissions | migrate | contact_submissions | Public contact form submissions; admin-only support. |
| dashboard_preferences | migrate | dashboard_preferences | Per-user dashboard preferences; Tier 3 user table. |
| dashboard_rate_limits | merge | rate_limit_buckets | Dashboard rate limits; merge into central rate_limit_buckets. |
| data_subject_requests | migrate | data_subject_requests | GDPR/data principal requests; identity/admin. |
| deletion_queue | drop | drop | Empty general deletion queue; superseded by deletion request tables. |
| email_action_tokens | migrate | email_action_tokens | Secure one-time email action tokens; identity/admin. |
| email_rate_limits | merge | rate_limit_buckets | Email rate limit records; merge into rate_limit_buckets. |
| ip_rate_limits | merge | rate_limit_buckets | IP rate limits; merge into rate_limit_buckets. |
| password_reset_tokens | migrate | password_reset_tokens | Password reset tokens; identity/admin. |
| payment_rate_limits | merge | rate_limit_buckets | Payment rate limits; merge into rate_limit_buckets. |
| privacy_consents | migrate | privacy_consents | Granular privacy consents per user; identity/admin. |
| profiles | migrate | profiles | User identity root; V2 core. Do not use profiles.role for authority. |
| rate_limit_buckets | migrate | rate_limit_buckets | Generic rate limit bucket; canonical V2 rate-limit table (absorb other *_rate_limits). |
| registration_rate_limits | merge | rate_limit_buckets | Registration rate limits; merge into rate_limit_buckets. |
| revoked_sessions | migrate | revoked_sessions | Revoked session records; identity/admin security. |
| security_question_attempts | migrate | security_question_attempts | Security question attempt logs; identity/admin. |
| security_questions | migrate | security_questions | Security question catalog; identity/admin. |
| sso_provider_configs | migrate | sso_provider_configs | SSO provider configurations; identity/admin. |
| system_alerts | archive | archive | System alerts; operational, not active V2 path. |
| system_analytics | drop | drop | Empty system analytics snapshot; unused. |
| telegram_verification_tokens | migrate | telegram_verification_tokens | Telegram verification tokens; identity/admin. |
| tenant_invitations | migrate | tenant_invitations | Invitations to join a tenant; identity/admin. |
| tenant_memberships | migrate | tenant_memberships | User-tenant-role memberships; V2 core. |
| tenants | migrate | tenants | College/institute tenants; V2 core Tier 0. |
| user_2fa_settings | migrate | user_2fa_settings | User 2FA settings; identity/admin. |
| user_data_deletion_requests | merge | data_subject_requests | Duplicate of data_subject_requests; merge into canonical data_subject_requests. |
| user_data_exports | migrate | user_data_exports | User data export requests; GDPR/identity. |
| user_invitations | migrate | tenant_invitations | Generic user invitations; migrate to tenant_invitations/platform invitations as appropriate. |
| user_rate_limits | merge | rate_limit_buckets | User rate limits; merge into rate_limit_buckets. |
| user_roles | compatibility view | tenant_memberships / platform_memberships | User-role mapping; old app read path as a view over V2 membership tables. |
| user_warnings | migrate | user_warnings | User warning records; identity/admin moderation. |

## Alumni Directory

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| achievements | migrate | achievements | Achievement catalog for alumni/student profiles. |
| alumni_giving_contributions | archive | archive | Historical alumni giving contributions; not on active V2 product path. |
| alumni_giving_item_links | archive | archive | Historical giving item links; archive. |
| alumni_giving_items | archive | archive | Historical giving item catalog; archive. |
| alumni_referrals | migrate | alumni_referrals | Alumni referral tracking; keep in V2 alumni directory. |
| campaign_contributions | archive | archive | Empty campaign contribution records; archive with giving data. |
| connections | migrate | connections | Alumni/student connections; directory feature. |
| education_history | migrate | education_history | Alumni/student education history; directory profile. |
| profile_achievements | migrate | profile_achievements | Profile achievement records; directory. |
| profile_bookmarks | migrate | profile_bookmarks | Profile bookmarks; directory Tier 3. |
| profile_degrees | migrate | profile_degrees | Profile-degree links; directory. |
| profile_views | migrate | profile_views | Profile view counts; directory. |
| resume_profiles | migrate | resume_profiles | Resume profile data; directory Tier 3. |
| social_links | migrate | social_links | Social links on profiles; directory. |
| user_resumes | merge | resume_profiles | Duplicate resume concept (1 row); merge into resume_profiles. |

## Groups/Community

| Current table | V2 disposition | V2 target / note | Rationale |
|---|---|---|---|
| content_approvals | migrate | content_approvals | User-submitted content approval workflow; community moderation. |
| group_campaigns | migrate | group_campaigns | Group campaigns; community feature. |
| group_comments | migrate | group_comments | Comments on group posts; V2 groups/community. |
| group_document_pins | migrate | group_document_pins | Group document pins; V2 groups. |
| group_documents | migrate | group_documents | Group documents; V2 groups. |
| group_invitations | migrate | group_invitations | Group invitations; V2 groups. |
| group_members | migrate | group_members | Group membership; V2 groups Tier 2. |
| group_memberships | merge | group_members | Older duplicate group membership table; merge into group_members. |
| group_poll_options | migrate | group_poll_options | Group poll options; V2 groups. |
| group_poll_votes | migrate | group_poll_votes | Group poll votes; V2 groups. |
| group_polls | migrate | group_polls | Group polls; V2 groups. |
| group_post_reactions | migrate | group_post_reactions | Reactions on group posts; V2 groups. |
| group_post_reports_archived | archive | archive | Archived group post reports; historical. |
| group_posts | migrate | group_posts | Group posts; V2 groups Tier 2 child. |
| group_rate_limits | merge | rate_limit_buckets | Group rate limits; merge into central rate_limit_buckets. |
| group_resources | migrate | group_resources | Group resource links; V2 groups. |
| groups | migrate | groups | Groups root; V2 groups Tier 1. |
| networking_group_members | merge | group_members | Duplicate networking group members; merge into group_members. |
| networking_groups | merge | groups | Duplicate networking groups concept; merge into groups. |
| news | migrate | news | News articles; community content. |
| news_categories | migrate | news_categories | News categories; community content. |
| news_comments | migrate | news_comments | News article comments; community content. |
| news_views | migrate | news_views | News article views; community content. |
| reports | archive | archive | Generic user reports; historical community moderation data. |
| resources | archive | archive | Generic resources table (0 rows); unclear usage, archive. |
