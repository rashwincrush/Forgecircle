# Per-Role Detailed Breakdown

## Platform Owner (`platform_owner`)

- **Home path:** /super-admin-dashboard
- **Layer:** Platform
- **Access level:** Admin console; Platform level; Support

### Canonical Permissions

`access:dashboard`, `platform.email.send`, `platform.email.send_templated`, `platform.entitlements.manage`, `platform.packages.manage`, `platform.roleplay.swap`, `platform.security.alert`, `platform.settings.manage`, `platform.smtp.configure`, `platform.storage.backup`, `platform.support.access`, `platform.tenants.manage`, `platform.users.invite`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Support Console — Read

- **Support Tickets** (`/admin/support`)

**Feature catalog sub-features:**

- Routes: `/admin/support`, `/admin/support/:ticketId`
- RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search` (+3)
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`

#### Admin Console — Full

- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Platform Operations — Full

- **Dashboard** (`/platform`)
- **Platform Health** (`/platform/health`)
- **Tenants** (`/platform/tenants`)
- **Create Tenant** (`/platform/tenants/new`)
- **Packages** (`/platform/packages`)
- **Template Studio** (`/platform/template-studio`)
- **Platform Users** (`/platform/users`)
- **Feature Coverage** (`/platform/feature-coverage`)
- **Access Control** (`/platform/access-control`)
- **Support Tickets** (`/admin/support`)

#### Internationalization (i18n) — Read

- **Language switcher**

## Platform Admin (`platform_admin`)

- **Home path:** /super-admin-dashboard
- **Layer:** Platform
- **Access level:** Admin console; Platform level; Support

### Canonical Permissions

`access:dashboard`, `platform.email.send`, `platform.email.send_templated`, `platform.entitlements.manage`, `platform.packages.manage`, `platform.security.alert`, `platform.settings.manage`, `platform.smtp.configure`, `platform.storage.backup`, `platform.support.access`, `platform.tenants.manage`, `platform.users.invite`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Support Console — Read

- **Support Tickets** (`/admin/support`)

**Feature catalog sub-features:**

- Routes: `/admin/support`, `/admin/support/:ticketId`
- RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search` (+3)
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`

#### Admin Console — Full

- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Platform Operations — Full

- **Dashboard** (`/platform`)
- **Platform Health** (`/platform/health`)
- **Tenants** (`/platform/tenants`)
- **Create Tenant** (`/platform/tenants/new`)
- **Packages** (`/platform/packages`)
- **Template Studio** (`/platform/template-studio`)
- **Platform Users** (`/platform/users`)
- **Feature Coverage** (`/platform/feature-coverage`)
- **Access Control** (`/platform/access-control`)
- **Support Tickets** (`/admin/support`)

#### Internationalization (i18n) — Read

- **Language switcher**

## CSM (`customer_success_manager`)

- **Home path:** /admin-dashboard
- **Layer:** Platform
- **Access level:** Admin console; Platform level; Support

### Canonical Permissions

`access:dashboard`, `platform.email.send`, `platform.email.send_templated`, `platform.support.access`, `platform.tenants.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Support Console — Read

- **Support Tickets** (`/admin/support`)

**Feature catalog sub-features:**

- Routes: `/admin/support`, `/admin/support/:ticketId`
- RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search` (+3)
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`

#### Admin Console — Full

- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Platform Operations — Full

- **Dashboard** (`/platform`)
- **Platform Health** (`/platform/health`)
- **Tenants** (`/platform/tenants`)
- **Create Tenant** (`/platform/tenants/new`)
- **Template Studio** (`/platform/template-studio`)
- **Support Tickets** (`/admin/support`)

#### Internationalization (i18n) — Read

- **Language switcher**

## AM (`account_manager`)

- **Home path:** /admin-dashboard
- **Layer:** Platform
- **Access level:** Admin console; Platform level; -

### Canonical Permissions

`access:dashboard`, `platform.email.send`, `platform.email.send_templated`, `platform.entitlements.manage`, `platform.packages.manage`, `platform.tenants.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Admin Console — Full

- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Platform Operations — Full

- **Dashboard** (`/platform`)
- **Platform Health** (`/platform/health`)
- **Tenants** (`/platform/tenants`)
- **Create Tenant** (`/platform/tenants/new`)
- **Packages** (`/platform/packages`)
- **Template Studio** (`/platform/template-studio`)
- **Feature Coverage** (`/platform/feature-coverage`)

#### Internationalization (i18n) — Read

- **Language switcher**

## IO (`implementation_officer`)

- **Home path:** /admin-dashboard
- **Layer:** Platform
- **Access level:** Admin console; Platform level; Support

### Canonical Permissions

`access:dashboard`, `platform.settings.manage`, `platform.support.access`, `platform.tenants.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Support Console — Read

- **Support Tickets** (`/admin/support`)

**Feature catalog sub-features:**

- Routes: `/admin/support`, `/admin/support/:ticketId`
- RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search` (+3)
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`

#### Admin Console — Full

- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Platform Operations — Full

- **Dashboard** (`/platform`)
- **Platform Health** (`/platform/health`)
- **Tenants** (`/platform/tenants`)
- **Create Tenant** (`/platform/tenants/new`)
- **Template Studio** (`/platform/template-studio`)
- **Support Tickets** (`/admin/support`)

#### Internationalization (i18n) — Read

- **Language switcher**

## Platform Support (`platform_support`)

- **Home path:** /admin/support
- **Layer:** Platform
- **Access level:** -; -; Support

### Canonical Permissions

`access:dashboard`, `platform.impersonation.start`, `platform.support.access`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Support Console — Full

- **Support Tickets** (`/admin/support`)
- **Tenant View-As** (`/admin/support/view-as`)

**Feature catalog sub-features:**

- Routes: `/admin/support`, `/admin/support/:ticketId`
- RPCs: `create_support_ticket`, `list_my_support_tickets`, `get_support_ticket_detail`, `add_support_ticket_message`, `search_support_articles`, `record_support_search` (+3)
- Tables: `support_tickets`, `support_ticket_messages`, `support_ticket_status_history`, `support_articles`, `support_search_logs`, `support_article_feedback`

#### Internationalization (i18n) — Read

- **Language switcher**

## Student (`student`)

- **Home path:** /student-dashboard
- **Layer:** Tenant
- **Access level:** -; -; -

### Canonical Permissions

`access:dashboard`, `directory.alumni.view`, `events.access`, `groups.access`, `jobs.apply`, `jobs.view`, `messaging.send`, `news.access`, `profile.settings.access`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Directory — Read

- **Alumni Directory** (`/directory`)

**Feature catalog sub-features:**

- Routes: `/directory`
- RPCs: `search_alumni`, `get_profile_by_id`
- Tables: `profiles`, `profile_bookmarks`, `profile_connections`

#### Jobs & Opportunities — Read

- **Campus Placement** (`/jobs?source=campus`)
- **Employer Jobs** (`/jobs?source=employer`)
- **Alumni / Referrals** (`/jobs?source=alumni`)
- **Saved Jobs** (`/jobs/saved`)
- **Job Alerts** (`/jobs/alerts`)

**Feature catalog sub-features:**

- Routes: `/jobs`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applicants` (+8)
- RPCs: `get_jobs`, `apply_to_job`, `post_job`
- Tables: `jobs`, `job_applications`, `job_alerts`

#### Events — Read

- **Events** (`/events`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Read

- **Groups** (`/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Read

- **News** (`/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Read

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Read

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Alumni (`alumni`)

- **Home path:** /alumni-dashboard
- **Layer:** Tenant
- **Access level:** -; -; -

### Canonical Permissions

`access:dashboard`, `directory.alumni.view`, `events.access`, `groups.access`, `jobs.apply`, `jobs.view`, `mentorship.request`, `messaging.send`, `news.access`, `profile.settings.access`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Directory — Read

- **Alumni Directory** (`/directory`)

**Feature catalog sub-features:**

- Routes: `/directory`
- RPCs: `search_alumni`, `get_profile_by_id`
- Tables: `profiles`, `profile_bookmarks`, `profile_connections`

#### Jobs & Opportunities — Read

- **Campus Placement** (`/jobs?source=campus`)
- **Employer Jobs** (`/jobs?source=employer`)
- **Alumni / Referrals** (`/jobs?source=alumni`)
- **Saved Jobs** (`/jobs/saved`)
- **Job Alerts** (`/jobs/alerts`)

**Feature catalog sub-features:**

- Routes: `/jobs`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applicants` (+8)
- RPCs: `get_jobs`, `apply_to_job`, `post_job`
- Tables: `jobs`, `job_applications`, `job_alerts`

#### Mentorship — Read

- **Mentorship** (`/mentorship`)

**Feature catalog sub-features:**

- Routes: `/mentorship`, `/mentorship/info`, `/mentorship/find`, `/mentorship/my-requests`, `/mentorship/requests-to-me`, `/mentorship/requests`, `/mentorship/me`, `/mentorship/my-mentorships` (+4)
- RPCs: `request_mentor`, `accept_mentorship`, `schedule_session`
- Tables: `mentorship_relationships`, `mentorship_sessions`, `mentorship_plans`

#### Events — Read

- **Events** (`/events`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Read

- **Groups** (`/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Alumni Giving — Read

- **Contributions** (`/alumni-giving`)

**Feature catalog sub-features:**

- Routes: `/alumni-giving`, `/alumni-giving/:itemId`, `/alumni-giving/my-contributions`, `/alumni-giving/recurring`, `/alumni-giving/leaderboard`, `/admin/alumni-giving`, `/admin/alumni-giving/verification`
- RPCs: `create_alumni_giving_item`, `submit_alumni_giving_contribution`, `verify_alumni_giving_contribution`, `confirm_alumni_giving_contribution`, `get_alumni_giving_leaderboard`, `create_recurring_schedule` (+2)
- Tables: `alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`, `alumni_giving_recurring_schedules`, `institution_settings`

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Read

- **News** (`/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Read

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Read

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Employer (`employer`)

- **Home path:** /employer-dashboard
- **Layer:** Tenant
- **Access level:** -; -; -

### Canonical Permissions

`access:dashboard`, `company.profile.manage`, `events.access`, `events.create`, `groups.access`, `job_applications.view`, `jobs.manage`, `jobs.post`, `jobs.view`, `messaging.send`, `news.access`, `profile.settings.access`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Jobs & Opportunities — Full

- **My Job Postings** (`/jobs/manage`)

**Feature catalog sub-features:**

- Routes: `/jobs`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applicants` (+8)
- RPCs: `get_jobs`, `apply_to_job`, `post_job`
- Tables: `jobs`, `job_applications`, `job_alerts`

#### Companies — Full

- **Company Profile** (`/company`)

**Feature catalog sub-features:**

- Routes: `/companies/:id`, `/company`, `/company/edit`, `/company/team`
- RPCs: `ensure_employer_company`
- Tables: `companies`

#### Events — Full

- **Events** (`/events`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Read

- **News** (`/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Read

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Read

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Placement Officer (`placement_officer`)

- **Home path:** /placement-dashboard
- **Layer:** Tenant
- **Access level:** -; -; -

### Canonical Permissions

`access:dashboard`, `company.crm.manage`, `events.access`, `groups.access`, `jobs.post`, `messaging.send`, `news.access`, `placement_drives.manage`, `placement_reports.view`, `profile.settings.access`, `tenant.placement.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Companies — Full

- **Company** (`/company`)

**Feature catalog sub-features:**

- Routes: `/companies/:id`, `/company`, `/company/edit`, `/company/team`
- RPCs: `ensure_employer_company`
- Tables: `companies`

#### Placements — Full

- **Companies** (`/admin/companies`)
- **Drives** (`/admin/placement-drives`)
- **Referral Impact** (`/admin/placement-referrals`)
- **Audit Trail** (`/admin/placement-audit-trail`)

**Feature catalog sub-features:**

- Routes: `/placement`, `/placement/drives`, `/placement/drives/:id`, `/placement/profile`, `/placement/status`, `/admin/companies`, `/admin/companies/new`, `/admin/companies/:id` (+14)
- RPCs: `apply_to_placement_drive_secure`, `check_student_eligibility`, `get_eligible_students_for_drive`, `update_placement_drive_status`, `get_placement_drive_summary`, `get_drive_applicants` (+7)
- Tables: `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles`, `companies`, `company_team_members` (+2)

#### Outcome Evidence Center — Read

- **Outcome Evidence** (`/admin/outcomes`)

**Feature catalog sub-features:**

- Routes: `/admin/outcomes`
- RPCs: `get_outcome_leadership_summary`, `get_placement_outcome_summary`
- Tables: `profiles`, `mentorship_relationships`, `mentorship_sessions`, `jobs`, `events`, `alumni_giving_contributions` (+2)

#### Events — Read

- **Events** (`/events`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Read

- **Groups** (`/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Read

- **News** (`/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Read

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Read

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Program Admin (`admin`)

- **Home path:** /admin-dashboard
- **Layer:** Tenant
- **Access level:** Admin console; -; -

### Canonical Permissions

`access:dashboard`, `admin.console.access`, `alumni_giving.access`, `company.crm.manage`, `directory.alumni.view`, `events.access`, `events.create`, `groups.access`, `jobs.post`, `jobs.view`, `mentorship.manage`, `messaging.send`, `news.access`, `notifications.access`, `placement_drives.manage`, `placement_reports.view`, `profile.settings.access`, `tenant.content.moderate`, `tenant.placement.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Directory — Read

- **Alumni Directory** (`/directory`)

**Feature catalog sub-features:**

- Routes: `/directory`
- RPCs: `search_alumni`, `get_profile_by_id`
- Tables: `profiles`, `profile_bookmarks`, `profile_connections`

#### Jobs & Opportunities — Full

- **Campus Placement** (`/jobs?source=campus`)
- **Employer Jobs** (`/jobs?source=employer`)
- **Alumni / Referrals** (`/jobs?source=alumni`)
- **Saved Jobs** (`/jobs/saved`)
- **Job Alerts** (`/jobs/alerts`)

**Feature catalog sub-features:**

- Routes: `/jobs`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applicants` (+8)
- RPCs: `get_jobs`, `apply_to_job`, `post_job`
- Tables: `jobs`, `job_applications`, `job_alerts`

#### Companies — Full

- **Company** (`/company`)

**Feature catalog sub-features:**

- Routes: `/companies/:id`, `/company`, `/company/edit`, `/company/team`
- RPCs: `ensure_employer_company`
- Tables: `companies`

#### Placements — Full

- **Companies** (`/admin/companies`)
- **Drives** (`/admin/placement-drives`)
- **Referral Impact** (`/admin/placement-referrals`)
- **Audit Trail** (`/admin/placement-audit-trail`)

**Feature catalog sub-features:**

- Routes: `/placement`, `/placement/drives`, `/placement/drives/:id`, `/placement/profile`, `/placement/status`, `/admin/companies`, `/admin/companies/new`, `/admin/companies/:id` (+14)
- RPCs: `apply_to_placement_drive_secure`, `check_student_eligibility`, `get_eligible_students_for_drive`, `update_placement_drive_status`, `get_placement_drive_summary`, `get_drive_applicants` (+7)
- Tables: `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles`, `companies`, `company_team_members` (+2)

#### Outcome Evidence Center — Read

- **Outcome Evidence** (`/admin/outcomes`)

**Feature catalog sub-features:**

- Routes: `/admin/outcomes`
- RPCs: `get_outcome_leadership_summary`, `get_placement_outcome_summary`
- Tables: `profiles`, `mentorship_relationships`, `mentorship_sessions`, `jobs`, `events`, `alumni_giving_contributions` (+2)

#### Mentorship — Full

- **Mentorship** (`/mentorship`)

**Feature catalog sub-features:**

- Routes: `/mentorship`, `/mentorship/info`, `/mentorship/find`, `/mentorship/my-requests`, `/mentorship/requests-to-me`, `/mentorship/requests`, `/mentorship/me`, `/mentorship/my-mentorships` (+4)
- RPCs: `request_mentor`, `accept_mentorship`, `schedule_session`
- Tables: `mentorship_relationships`, `mentorship_sessions`, `mentorship_plans`

#### Events — Full

- **Events** (`/events`)
- **Event Moderation** (`/admin/events/moderation`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Full

- **Groups** (`/groups`)
- **Group Moderation** (`/admin/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Alumni Giving — Full

- **Contributions** (`/alumni-giving`)
- **Contribution Reports** (`/admin/alumni-giving`)

**Feature catalog sub-features:**

- Routes: `/alumni-giving`, `/alumni-giving/:itemId`, `/alumni-giving/my-contributions`, `/alumni-giving/recurring`, `/alumni-giving/leaderboard`, `/admin/alumni-giving`, `/admin/alumni-giving/verification`
- RPCs: `create_alumni_giving_item`, `submit_alumni_giving_contribution`, `verify_alumni_giving_contribution`, `confirm_alumni_giving_contribution`, `get_alumni_giving_leaderboard`, `create_recurring_schedule` (+2)
- Tables: `alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`, `alumni_giving_recurring_schedules`, `institution_settings`

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Full

- **News** (`/admin/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Full

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Full

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Admin Console — Full

- **Users** (`/admin/users`)
- **Invite Users** (`/admin/invites`)
- **Activity Logs** (`/admin/activity-logs`)
- **Worklist** (`/admin/worklist`)
- **Mentor Approvals** (`/admin/mentor-approvals`)
- **Campaigns** (`/admin/campaigns`)
- **Analytics** (`/admin/analytics`)
- **Notification Analytics** (`/admin/notifications`)
- **Insights** (`/admin/insights`)
- **Data Verification** (`/admin/verify`)
- **Data Tools** (`/admin/data-tools`)
- **CSV Import/Export** (`/admin/csv`)
- **Settings** (`/admin/settings`)
- **Email Templates** (`/admin/email-templates`)
- **Payments** (`/admin/payments`)
- **Content Reports** (`/admin/reports`)
- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Institute Admin (`tenant_admin`)

- **Home path:** /admin-dashboard
- **Layer:** Tenant
- **Access level:** Admin console; -; -

### Canonical Permissions

`access:dashboard`, `admin.console.access`, `admin.console.manage_settings`, `alumni_giving.access`, `company.crm.manage`, `directory.alumni.view`, `events.access`, `events.create`, `groups.access`, `jobs.post`, `jobs.view`, `mentorship.manage`, `messaging.send`, `news.access`, `notifications.access`, `placement_drives.manage`, `placement_reports.view`, `profile.settings.access`, `tenant.content.moderate`, `tenant.members.assign_admin` (+ 3 more)

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Directory — Read

- **Alumni Directory** (`/directory`)

**Feature catalog sub-features:**

- Routes: `/directory`
- RPCs: `search_alumni`, `get_profile_by_id`
- Tables: `profiles`, `profile_bookmarks`, `profile_connections`

#### Jobs & Opportunities — Full

- **Campus Placement** (`/jobs?source=campus`)
- **Employer Jobs** (`/jobs?source=employer`)
- **Alumni / Referrals** (`/jobs?source=alumni`)
- **Saved Jobs** (`/jobs/saved`)
- **Job Alerts** (`/jobs/alerts`)

**Feature catalog sub-features:**

- Routes: `/jobs`, `/jobs/saved`, `/jobs/alerts`, `/jobs/post`, `/jobs/post/select`, `/jobs/post/link`, `/jobs/manage`, `/jobs/applicants` (+8)
- RPCs: `get_jobs`, `apply_to_job`, `post_job`
- Tables: `jobs`, `job_applications`, `job_alerts`

#### Companies — Full

- **Company** (`/company`)

**Feature catalog sub-features:**

- Routes: `/companies/:id`, `/company`, `/company/edit`, `/company/team`
- RPCs: `ensure_employer_company`
- Tables: `companies`

#### Placements — Full

- **Companies** (`/admin/companies`)
- **Drives** (`/admin/placement-drives`)
- **Referral Impact** (`/admin/placement-referrals`)
- **Audit Trail** (`/admin/placement-audit-trail`)

**Feature catalog sub-features:**

- Routes: `/placement`, `/placement/drives`, `/placement/drives/:id`, `/placement/profile`, `/placement/status`, `/admin/companies`, `/admin/companies/new`, `/admin/companies/:id` (+14)
- RPCs: `apply_to_placement_drive_secure`, `check_student_eligibility`, `get_eligible_students_for_drive`, `update_placement_drive_status`, `get_placement_drive_summary`, `get_drive_applicants` (+7)
- Tables: `placement_drives`, `placement_eligibility_rules`, `placement_eligibility_overrides`, `student_placement_profiles`, `companies`, `company_team_members` (+2)

#### Outcome Evidence Center — Read

- **Outcome Evidence** (`/admin/outcomes`)

**Feature catalog sub-features:**

- Routes: `/admin/outcomes`
- RPCs: `get_outcome_leadership_summary`, `get_placement_outcome_summary`
- Tables: `profiles`, `mentorship_relationships`, `mentorship_sessions`, `jobs`, `events`, `alumni_giving_contributions` (+2)

#### Mentorship — Full

- **Mentorship** (`/mentorship`)

**Feature catalog sub-features:**

- Routes: `/mentorship`, `/mentorship/info`, `/mentorship/find`, `/mentorship/my-requests`, `/mentorship/requests-to-me`, `/mentorship/requests`, `/mentorship/me`, `/mentorship/my-mentorships` (+4)
- RPCs: `request_mentor`, `accept_mentorship`, `schedule_session`
- Tables: `mentorship_relationships`, `mentorship_sessions`, `mentorship_plans`

#### Events — Full

- **Events** (`/events`)
- **Event Moderation** (`/admin/events/moderation`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Full

- **Groups** (`/groups`)
- **Group Moderation** (`/admin/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Alumni Giving — Full

- **Contributions** (`/alumni-giving`)
- **Contribution Reports** (`/admin/alumni-giving`)

**Feature catalog sub-features:**

- Routes: `/alumni-giving`, `/alumni-giving/:itemId`, `/alumni-giving/my-contributions`, `/alumni-giving/recurring`, `/alumni-giving/leaderboard`, `/admin/alumni-giving`, `/admin/alumni-giving/verification`
- RPCs: `create_alumni_giving_item`, `submit_alumni_giving_contribution`, `verify_alumni_giving_contribution`, `confirm_alumni_giving_contribution`, `get_alumni_giving_leaderboard`, `create_recurring_schedule` (+2)
- Tables: `alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`, `alumni_giving_recurring_schedules`, `institution_settings`

#### Messaging — Read

- **Messages** (`/messages`)

**Feature catalog sub-features:**

- Routes: `/messages`
- RPCs: `ensure_dm_thread_with`, `send_dm_message`, `dm_mark_thread_read`, `dm_export_user_data`, `are_users_connected`
- Tables: `dm_threads`, `dm_messages`, `dm_participants`, `connections`, `profiles`

#### News — Full

- **News** (`/admin/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Notifications — Full

- **Notifications** (`/notifications`)

**Feature catalog sub-features:**

- Routes: `/notifications`, `/settings/notifications`, `/admin/notifications`
- RPCs: `get_notifications_paginated`, `mark_notification_read`, `mark_notification_unread`, `mark_all_notifications_read`, `get_unread_notification_count`, `get_admin_unread_count`
- Tables: `notifications`, `notification_preferences`, `admin_notifications`, `profiles`

#### Profile — Read

- **Profile** (`/profile`)

#### Privacy Center — Full

- **Privacy Center** (`/privacy-center`)

**Feature catalog sub-features:**

- Routes: `/privacy-center`, `/privacy-policy`
- RPCs: `log_cookie_consent`, `get_my_cookie_consent_history`, `submit_data_subject_request`, `get_my_data_subject_requests`, `get_data_subject_requests_for_admin`, `update_data_subject_request` (+2)
- Tables: `export_requests`, `export_audit_logs`, `cookie_consent_logs`, `data_subject_requests`, `privacy_consents`, `consent_versions` (+4)

#### Admin Console — Full

- **Users** (`/admin/users`)
- **Invite Users** (`/admin/invites`)
- **Activity Logs** (`/admin/activity-logs`)
- **Worklist** (`/admin/worklist`)
- **Mentor Approvals** (`/admin/mentor-approvals`)
- **Campaigns** (`/admin/campaigns`)
- **Analytics** (`/admin/analytics`)
- **Notification Analytics** (`/admin/notifications`)
- **Insights** (`/admin/insights`)
- **Data Verification** (`/admin/verify`)
- **Data Tools** (`/admin/data-tools`)
- **CSV Import/Export** (`/admin/csv`)
- **Settings** (`/admin/settings`)
- **Email Templates** (`/admin/email-templates`)
- **Payments** (`/admin/payments`)
- **Content Reports** (`/admin/reports`)
- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

## Institute Owner (`institute_owner`)

- **Home path:** /super-admin-dashboard
- **Layer:** Tenant
- **Access level:** Admin console; -; -

### Canonical Permissions

`access:dashboard`, `admin.console.access`, `tenant.content.moderate`, `tenant.members.assign_admin`, `tenant.members.assign_tenant_admin`, `tenant.members.manage`, `tenant.owner.assign`, `tenant.owner.transfer`, `tenant.placement.manage`, `tenant.settings.manage`

### Modules & Sub-Modules

#### Home / Dashboard — Read

- **Dashboard** (`/dashboard`)

#### Events — Full

- **Event Moderation** (`/admin/events/moderation`)

**Feature catalog sub-features:**

- Routes: `/events`, `/events/my-registrations`, `/events/hosted`, `/events/create`, `/events/edit/:id`, `/events/:id/feedback`, `/admin/events/moderation`, `/admin/events/:id/feedback`
- RPCs: `create_event_safe`, `update_event_safe`, `delete_event_safe`, `get_event_attendance_counts`, `admin_approve_event`, `admin_reject_event` (+4)
- Tables: `events`, `event_attendees`, `event_rsvps`, `event_feedback`, `event_groups`, `event_payment_settings` (+1)

#### Groups — Full

- **Group Moderation** (`/admin/groups`)

**Feature catalog sub-features:**

- Routes: `/groups`, `/groups/:id/manage`
- RPCs: `create_group_and_add_admin`, `list_groups_for_current_user`, `join_group`, `leave_group`, `invite_member_by_email`, `approve_group_member` (+7)
- Tables: `groups`, `group_members`, `group_posts`, `group_comments`, `group_post_reactions`, `group_post_reports` (+8)

#### Alumni Giving — Full

- **Contribution Reports** (`/admin/alumni-giving`)

**Feature catalog sub-features:**

- Routes: `/alumni-giving`, `/alumni-giving/:itemId`, `/alumni-giving/my-contributions`, `/alumni-giving/recurring`, `/alumni-giving/leaderboard`, `/admin/alumni-giving`, `/admin/alumni-giving/verification`
- RPCs: `create_alumni_giving_item`, `submit_alumni_giving_contribution`, `verify_alumni_giving_contribution`, `confirm_alumni_giving_contribution`, `get_alumni_giving_leaderboard`, `create_recurring_schedule` (+2)
- Tables: `alumni_giving_items`, `alumni_giving_item_links`, `alumni_giving_contributions`, `alumni_giving_audit_events`, `alumni_giving_recurring_schedules`, `institution_settings`

#### News — Full

- **News** (`/admin/news`)

**Feature catalog sub-features:**

- Routes: `/news`, `/news/:slug`, `/admin/news`
- RPCs: `publish_scheduled_news`, `check_news_comment_rate_limit`, `get_news_views_over_time`, `get_popular_news`, `get_news_category_stats`, `get_news_admin_stats` (+1)
- Tables: `news`, `news_categories`, `news_views`, `news_comments`

#### Admin Console — Full

- **Users** (`/admin/users`)
- **Invite Users** (`/admin/invites`)
- **Activity Logs** (`/admin/activity-logs`)
- **Worklist** (`/admin/worklist`)
- **Mentor Approvals** (`/admin/mentor-approvals`)
- **Campaigns** (`/admin/campaigns`)
- **Analytics** (`/admin/analytics`)
- **Notification Analytics** (`/admin/notifications`)
- **Insights** (`/admin/insights`)
- **Data Verification** (`/admin/verify`)
- **Data Tools** (`/admin/data-tools`)
- **CSV Import/Export** (`/admin/csv`)
- **Settings** (`/admin/settings`)
- **Email Templates** (`/admin/email-templates`)
- **Payments** (`/admin/payments`)
- **Content Reports** (`/admin/reports`)
- **Breach Report** (`/admin/breach`)

**Feature catalog sub-features:**

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings`, `/admin/invites`, `/admin/csv`, `/admin/data-tools` (+19)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active`, `admin_soft_delete_user` (+8)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives`, `profiles` (+4)

#### Internationalization (i18n) — Read

- **Language switcher**

