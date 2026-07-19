# V2 App Compatibility Audit — Detailed Findings
**Scope:** Frontend and Edge Functions vs. V2 `public` schema.

Findings are aggregated per file and issue type. **Line(s)** shows all line numbers where the issue occurs; **Details** lists affected columns/RPCs/tables when applicable.

| Category | File | Line(s) | Issue | Details | Recommended Fix | Status |
|----------|------|---------|-------|---------|-----------------|--------|
| P0 | `apps/web/src/api/admin.js` | 18 | Unknown RPC 'admin_update_profile_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 32 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/admin.js` | 36 | Unknown RPC 'admin_list_profiles_for_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 55 | Unknown RPC 'admin_count_profiles_for_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 89 | Unknown RPC 'admin_get_profile_approval_audit' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 135 | Unknown RPC 'get_placement_outcome_summary' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 154 | Unknown RPC 'admin_create_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 175 | Unknown RPC 'admin_list_invitations' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 193 | Unknown RPC 'admin_revoke_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 209 | Unknown RPC 'admin_resend_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 223 | Unknown RPC 'validate_invitation_token' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/admin.js` | 239-257 | Unknown table reference 'feature_flags' | feature_flags | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/admin.js` | 281 | Unknown columns selected from 'feature_dependencies' | dependency_type, feature_key, notes | Update select list to V2 columns for 'feature_dependencies'. | Open |
| P0 | `apps/web/src/api/admin.js` | 281 | Unknown column in .eq() on 'feature_dependencies' | depends_on_feature_key | Replace 'depends_on_feature_key' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 17 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 28 | Unknown RPC 'admin_list_profiles_for_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 48 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 64 | Unknown RPC 'admin_list_users_with_last_login' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 112 | Unknown RPC 'admin_update_profile_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 124 | Unknown RPC 'admin_restore_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 135 | Unknown RPC 'admin_toggle_active' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 147 | Unknown RPC 'admin_soft_delete_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 158 | Unknown RPC 'admin_purge_user_data' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 168 | Unknown RPC 'admin_hard_delete_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/adminUsers.js` | 178 | Unknown RPC 'admin_delete_user_rpc' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 13 | Unknown RPC 'create_alumni_giving_item' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 45 | Unknown RPC 'get_alumni_giving_items_for_entity' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 73 | Unknown RPC 'update_alumni_giving_item_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 86 | Unknown RPC 'ensure_alumni_giving_item_for_event_payment' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 94 | Unknown RPC 'ensure_alumni_giving_item_for_group_campaign' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 112 | Unknown RPC 'backfill_legacy_event_payments' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 120 | Unknown RPC 'backfill_legacy_group_campaigns' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 134 | Unknown RPC 'get_alumni_giving_item_by_id' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 142 | Unknown RPC 'get_alumni_giving_item_stats' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 167 | Unknown RPC 'submit_alumni_giving_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 201 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 218 | Unknown RPC 'verify_alumni_giving_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 228 | Unknown RPC 'confirm_alumni_giving_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 242 | Unknown RPC 'get_alumni_giving_admin_queue' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 259 | Unknown RPC 'export_alumni_giving_audit_events' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 275 | Unknown RPC 'export_alumni_giving_analytics' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 290 | Unknown RPC 'create_recurring_schedule' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 309 | Unknown RPC 'cancel_recurring_schedule' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 317 | Unknown RPC 'advance_recurring_schedule' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 335 | Unknown RPC 'update_org_branding' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 347 | Unknown RPC 'get_alumni_giving_leaderboard' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/alumniGiving.js` | 360-386 | Unknown table reference 'alumni_giving_item_links' | alumni_giving_item_links | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 16 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 21 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 39-117 | Unknown table reference 'group_campaigns' | group_campaigns | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 101 | Unknown RPC 'review_campaign' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 138-212 | Unknown table reference 'campaign_contributions' | campaign_contributions | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 170 | Unknown RPC 'submit_campaign_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 188 | Unknown RPC 'verify_campaign_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/campaigns.js` | 199 | Unknown RPC 'confirm_campaign_contribution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/comments.js` | 9 | Unknown columns selected from 'group_comments' | edited_at, is_edited | Update select list to V2 columns for 'group_comments'. | Open |
| P0 | `apps/web/src/api/dm.js` | 27 | Unknown RPC 'ensure_dm_thread_with' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/dm.js` | 67-144 | Unknown table reference 'v_my_dm_threads' | v_my_dm_threads | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/dm.js` | 81 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/dm.js` | 120 | Unknown RPC 'send_dm_message' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/dm.js` | 188 | Unknown RPC 'dm_export_user_data' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/dm.js` | 215-225 | Unknown RPC 'get_directory_profiles_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/dm.js` | 338 | Unknown columns selected from 'conversation_participants' | joined_at | Update select list to V2 columns for 'conversation_participants'. | Open |
| P0 | `apps/web/src/api/dm.js` | 338 | Unknown column in .order() on 'conversation_participants' | joined_at | Replace 'joined_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/dm.js` | 350 | Unknown columns selected from 'dm_messages' | body, client_id, metadata, read_at, thread_id | Update select list to V2 columns for 'dm_messages'. | Open |
| P0 | `apps/web/src/api/dm.js` | 350 | Unknown column in .eq() on 'dm_messages' | thread_id | Replace 'thread_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/dm.js` | 350 | Unknown column in .is() on 'dm_messages' | deleted_at | Replace 'deleted_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/emailTemplates.js` | 16 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/emailTemplates.js` | 21 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/emailTemplates.js` | 99 | Unknown column in .eq() on 'email_template_versions' | template_id | Replace 'template_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/emailTemplates.js` | 115 | Unknown RPC 'rollback_email_template_version' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/events.js` | 26 | Unknown columns inserted/upserted into 'event_groups' | created_by | Use V2 columns for 'event_groups'. | Open |
| P0 | `apps/web/src/api/events.js` | 111 | Unknown columns selected from 'groups' | group_avatar_url, is_private | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/api/groups.js` | 17 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/groups.js` | 22-731 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/groups.js` | 56 | Unknown RPC 'create_group_and_add_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 69-652 | Unknown columns updated on 'groups' | category; max_comments_per_hour, max_reports_per_day | Use V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/api/groups.js` | 78 | Unknown columns selected from 'groups' | approval_status, group_avatar_url, is_admin_only_posts, is_approved, is_archived, is_private, tags | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/api/groups.js` | 100 | Unknown RPC 'list_groups_for_current_user_paged' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 113 | Unknown column in .eq() on 'groups' | group_id; user_id | Replace 'group_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/groups.js` | 159 | Unknown RPC 'set_group_admin_only_posts' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 169-353 | Unknown RPC 'archive_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 183 | Unknown columns inserted/upserted into 'group_posts' | user_id | Use V2 columns for 'group_posts'. | Open |
| P0 | `apps/web/src/api/groups.js` | 222 | Unknown RPC 'join_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 245 | Unknown RPC 'invite_member_by_email' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 253 | Unknown RPC 'list_pending_members' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 263 | Unknown RPC 'approve_group_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 277 | Unknown RPC 'reject_group_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 291 | Unknown RPC 'set_member_role' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 300 | Unknown RPC 'remove_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 309 | Unknown RPC 'leave_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 320 | Unknown RPC 'approve_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 330 | Unknown RPC 'reject_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 364 | Unknown columns inserted/upserted into 'group_post_reactions' | reaction | Use V2 columns for 'group_post_reactions'. | Open |
| P0 | `apps/web/src/api/groups.js` | 372 | Unknown column in .eq() on 'group_post_reactions' | reaction | Replace 'reaction' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/groups.js` | 382 | Unknown columns selected from 'group_post_reactions' | reaction | Update select list to V2 columns for 'group_post_reactions'. | Open |
| P0 | `apps/web/src/api/groups.js` | 392 | Unknown RPC 'set_group_alumni_only' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 405 | Unknown RPC 'update_group_avatar' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 418 | Unknown RPC 'cancel_group_join_request' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 428 | Unknown RPC 'accept_group_invite' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 439 | Unknown RPC 'reject_group_invite' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 450 | Unknown RPC 'cancel_group_invite' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 461 | Unknown RPC 'delete_group_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 477-525 | Unknown table reference 'group_post_reports' | group_post_reports | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/groups.js` | 556 | Unknown RPC 'log_group_audit_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/groups.js` | 580 | Unknown table reference 'group_audit_log' | group_audit_log | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/groups.js` | 609-752 | Unknown column in .eq() on 'group_members' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/groups.js` | 620 | Unknown table reference 'group_rate_limits' | group_rate_limits | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/groups.js` | 678-896 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 7 | Unknown RPC 'get_jobs_public_v5' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 28 | Unknown RPC 'get_job_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 36 | Unknown RPC 'get_expired_jobs_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 46 | Unknown RPC 'get_my_expired_jobs' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 72 | Unknown RPC 'job_apply' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 105 | Unknown RPC 'lookup_profiles_by_email' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/jobs.js` | 115-207 | Unknown table reference 'alumni_referrals' | alumni_referrals | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/jobs.js` | 131 | Unknown columns selected from 'jobs' | company_name | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/api/jobs.js` | 158 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/mentorshipApi.js` | 211 | Unknown columns selected from 'mentorship_requests' | mentee_id, mentor_id, scheduled_end_time, scheduled_start_time | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `apps/web/src/api/mentorshipApi.js` | 211 | Unknown column in .eq() on 'mentorship_requests' | is_video_session_scheduled | Replace 'is_video_session_scheduled' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/mentorshipApi.js` | 211 | Unknown column in .gte() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/mentorshipApi.js` | 211 | Unknown column in .lte() on 'mentorship_requests' | scheduled_end_time | Replace 'scheduled_end_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/mentorshipApi.js` | 248-269 | Unknown columns inserted/upserted into 'notifications' | message, metadata, reason, recipient_id, type; message, recipient_id, type | Use V2 columns for 'notifications'. | Open |
| P0 | `apps/web/src/api/news.js` | 14 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/news.js` | 19 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/news.js` | 324 | Unknown column in .eq() on 'profiles' | is_approved | Replace 'is_approved' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/news.js` | 348-424 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/news.js` | 412 | Unknown column in .eq() on 'group_members' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/news.js` | 593-637 | Unknown table reference 'news_comments' | news_comments | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/news.js` | 609 | Unknown RPC 'check_news_comment_rate_limit' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/news.js` | 654 | Unknown table reference 'admin_analytics_audit_log' | admin_analytics_audit_log | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/news.js` | 677 | Unknown RPC 'get_news_views_over_time' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/news.js` | 685 | Unknown RPC 'get_popular_news' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/news.js` | 711 | Unknown RPC 'export_news_analytics' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/notifications.ts` | 285 | Unknown RPC 'get_notifications_paginated' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/notifications.ts` | 304 | Unknown RPC 'mark_notification_read' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/notifications.ts` | 316 | Unknown RPC 'mark_notification_unread' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/notifications.ts` | 404 | Unknown table reference 'admin_bell_notifications' | admin_bell_notifications | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/payments.js` | 26 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/payments.js` | 31 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/payments.js` | 44 | Unknown RPC 'get_event_payment_info' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/payments.js` | 56 | Unknown RPC 'submit_event_payment' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/payments.js` | 106 | Unknown RPC 'verify_event_payment' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/payments.js` | 121 | Unknown RPC 'confirm_event_payment' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/payments.js` | 159 | Unknown columns inserted/upserted into 'event_payment_settings' | amount, currency, is_refundable, manual_instructions, payment_mode, reference_label, refund_policy, requires_proof | Use V2 columns for 'event_payment_settings'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 100-178 | Unknown columns selected from 'placement_drives' | academic_year, close_at, drive_type, is_deleted, open_at, season, title; academic_year, close_at, drive_type, open_at, season, title | Update select list to V2 columns for 'placement_drives'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 100-178 | Unknown column in .eq() on 'placement_drives' | company_id; is_deleted | Replace 'company_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 109-1135 | Unknown columns selected from 'jobs' | approval_status, company_name; approval_status, company_name, is_active, is_deleted; co_owner_id; company_name; is_active, is_approved, placement_status | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 118 | Unknown columns selected from 'company_team_members' | invited_at, invited_by, joined_at, permissions | Update select list to V2 columns for 'company_team_members'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 118 | Unknown column in .order() on 'company_team_members' | joined_at | Replace 'joined_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 165 | Unknown columns inserted/upserted into 'jobs' | placement_status, placement_visibility | Use V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 196 | Unknown RPC 'apply_to_placement_drive_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 210-1080 | Unknown columns selected from 'job_applications' | applicant_id, offer_response_status, offer_response_timestamp, placement_status; applicant_id, placement_status; placement_drive_id, placement_status | Update select list to V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 210-725 | Unknown column in .eq() on 'job_applications' | applicant_id; placement_drive_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 210 | Unknown column in .neq() on 'job_applications' | placement_status | Replace 'placement_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 228 | Unknown RPC 'update_placement_drive_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 267 | Unknown column in .eq() on 'companies' | is_deleted; verification_status | Replace 'verification_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 277-1135 | Unknown column in .eq() on 'jobs' | is_active; is_approved; is_rejected; job_origin; placement_visibility; shared_by_profile_id | Replace 'is_approved' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 298-1069 | Unknown columns updated on 'jobs' | co_owner_id; placement_status, placement_visibility | Use V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 324 | Unknown RPC 'get_placement_drive_summary' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 339 | Unknown column in .eq() on 'student_placement_profiles' | profile_id | Replace 'profile_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 359 | Unknown columns updated on 'profiles' | placement_profile_complete | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 377 | Unknown column in .eq() on 'placement_eligibility_rules' | placement_drive_id | Replace 'placement_drive_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 419-866 | Unknown RPC 'get_eligible_students_for_drive' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 434 | Unknown columns selected from 'placement_eligibility_overrides' | eligible | Update select list to V2 columns for 'placement_eligibility_overrides'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 454 | Unknown RPC 'get_drive_applicants' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 464 | Unknown RPC 'update_application_pipeline_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 474 | Unknown RPC 'schedule_interview' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 485 | Unknown RPC 'record_interview_feedback' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 496-969 | Unknown RPC 'manual_eligibility_override' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 506 | Unknown RPC 'check_student_eligibility' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 519-529 | Unknown column in .not() on 'job_applications' | interview_scheduled_at; placement_drive_id | Replace 'placement_drive_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 529 | Unknown column in .order() on 'job_applications' | interview_scheduled_at | Replace 'interview_scheduled_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 544 | Unknown RPC 'create_placement_offer' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 559-912 | Unknown columns selected from 'offer_letters' | application_id, ctc, file_name, file_path, job_id, location, notes, offer_source, responded_at, role; application_id, ctc, file_name, file_path, job_id, location, notes, offer_source, role; applicatio... | Update select list to V2 columns for 'offer_letters'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 559-912 | Unknown column in .eq() on 'offer_letters' | applicant_id; offer_source | Replace 'offer_source' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 617 | Unknown RPC 'respond_to_placement_offer' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 627 | Unknown RPC 'withdraw_placement_offer' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 636 | Unknown RPC 'withdraw_application' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 675-1103 | Unknown table reference 'alumni_referrals' | alumni_referrals | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 701 | Unknown RPC 'get_department_placement_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 707 | Unknown RPC 'get_batch_placement_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 713 | Unknown RPC 'get_company_hiring_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 719 | Unknown RPC 'get_unplaced_students' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 748 | Unknown RPC 'send_drive_bulk_message' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 763 | Unknown RPC 'get_placement_outcome_summary' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 795-1117 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 928 | Unknown table reference 'activity_events' | activity_events | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 956 | Unknown table reference 'user_activity_logs' | user_activity_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 984-997 | Unknown columns updated on 'placement_drives' | is_deleted | Use V2 columns for 'placement_drives'. | Open |
| P0 | `apps/web/src/api/placementApi.js` | 1050 | Unknown RPC 'notify_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/privacy.js` | 18-270 | Unknown columns selected from 'profiles' | is_private, profile_visibility, searchable_in_directory, show_contact_info, show_email, show_phone; role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/privacy.js` | 23-38 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/privacy.js` | 68 | Unknown RPC 'log_cookie_consent' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/privacy.js` | 91 | Unknown RPC 'submit_data_subject_request' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/privacy.js` | 116 | Unknown RPC 'update_data_subject_request' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/privacy.js` | 136 | Unknown RPC 'get_my_export_download_url' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/privacy.js` | 150-164 | Unknown table reference 'account_deletion_requests' | account_deletion_requests | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/privacy.js` | 178-209 | Unknown table reference 'privacy_incidents' | privacy_incidents | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/privacy.js` | 237 | Unknown table reference 'retention_policies' | retention_policies | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/privacy.js` | 290 | Unknown RPC 'update_my_consent_preference' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/reports.js` | 55 | Unknown RPC 'create_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/reports.js` | 94 | Unknown RPC 'admin_list_reports' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/reports.js` | 124 | Unknown RPC 'admin_resolve_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/reports.js` | 143 | Unknown table reference 'reports' | reports | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/api/support.js` | 60 | Unknown RPC 'create_support_ticket' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 87 | Unknown RPC 'list_my_support_tickets' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 108 | Unknown RPC 'get_support_ticket_detail' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 138-295 | Unknown RPC 'add_support_ticket_message' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 161 | Unknown RPC 'search_support_articles' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 182 | Unknown RPC 'record_support_search' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 215 | Unknown RPC 'admin_list_support_tickets' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 245 | Unknown RPC 'admin_update_support_ticket_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 266 | Unknown RPC 'admin_assign_support_ticket' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/support.js` | 318-343 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/warnings.js` | 19 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/api/warnings.js` | 24 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/api/warnings.js` | 49 | Unknown RPC 'admin_warn_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/warnings.js` | 80 | Unknown RPC 'admin_block_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/api/warnings.js` | 92 | Unknown RPC 'admin_resolve_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ActivityLogs.js` | 437 | Unknown RPC 'get_activity_logs' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/AdminGate.js` | 15 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 115-117 | Unknown column in .eq() on 'profiles' | approval_status; role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 115-117 | Unknown column in .gte() on 'profiles' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 115-117 | Unknown column in .lt() on 'profiles' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 118 | Unknown column in .eq() on 'jobs' | approval_status; is_deleted | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 118 | Unknown column in .gte() on 'jobs' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 118 | Unknown column in .lt() on 'jobs' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 119 | Unknown column in .gte() on 'events' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 119 | Unknown column in .lt() on 'events' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 119 | Unknown column in .eq() on 'events' | is_deleted | Replace 'is_deleted' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/AdminNotificationAnalytics.jsx` | 30 | Unknown RPC 'get_notification_analytics' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/AdminNotificationAnalytics.jsx` | 63 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/AdminSettings.js` | 38-333 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/AdminSettings.js` | 44 | Unknown RPC 'export_admin_metrics' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/AdminSettings.js` | 145-199 | Unknown columns selected from 'profiles' | first_name, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 99 | Unknown RPC 'get_admin_registration_chart' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 194 | Unknown RPC 'get_news_views_over_time' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 195-392 | Unknown RPC 'get_popular_news' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 272 | Unknown RPC 'get_recent_activity' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 290 | Unknown RPC 'get_job_success_rate' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 291 | Unknown RPC 'get_avg_time_to_fill' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/Analytics.js` | 342 | Unknown RPC 'get_mentorship_success_rate' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/AppSettings.js` | 30-143 | Unknown table reference 'app_settings' | app_settings | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Admin/CSVImportExport.js` | 296 | Unknown table reference 'csv_files' | csv_files | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Admin/CampaignContributionQueue.jsx` | 10 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/CampaignReviewQueue.jsx` | 38 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 58 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 71 | Unknown column in .eq() on 'events' | approval_status | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 79-113 | Unknown column in .eq() on 'groups' | is_archived | Replace 'is_archived' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 90-220 | Unknown table reference 'content_approvals' | content_approvals | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 167-192 | Unknown RPC 'admin_set_job_approval' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 170-195 | Unknown RPC 'admin_review_group' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 177 | Unknown RPC 'admin_approve_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 202 | Unknown RPC 'admin_reject_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 217 | Unknown RPC 'admin_delete_job' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/ContentApproval.js` | 218 | Unknown RPC 'admin_delete_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/DataVerificationDashboard.jsx` | 51 | Unknown columns selected from 'jobs' | applicant_id, job_id, resume_url; application_url, apply_url, deadline, external_url, is_active, is_approved, posted_by; name | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Admin/DataVerificationDashboard.jsx` | 52 | Unknown columns selected from 'job_applications' | applicant_id; created_by, name | Update select list to V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/components/Admin/EventFeedbackReport.js` | 29 | Unknown columns selected from 'event_feedback' | comment, communication_rating, content_rating, could_improve, future_suggestions, interest_level, logistics_rating, overall_rating, rsvp_status, speakers_rating, venue_rating, worked_well | Update select list to V2 columns for 'event_feedback'. | Open |
| P0 | `apps/web/src/components/Admin/EventFeedbackReport.js` | 61 | Unknown columns selected from 'event_attendees' | attendance_status | Update select list to V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/components/Admin/EventFeedbackReport.js` | 66 | Unknown columns selected from 'event_rsvps' | attendance_status | Update select list to V2 columns for 'event_rsvps'. | Open |
| P0 | `apps/web/src/components/Admin/EventFeedbackReport.js` | 107 | Unknown RPC 'admin_get_event_feedback_csv' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/FeatureCoverageConsole.jsx` | 193 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/InviteUsersPageNew.jsx` | 41 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/OutcomeEvidenceCenterPage.jsx` | 290 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/PackageBuilder.jsx` | 48 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/PackageManagementConsole.jsx` | 71 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/PaymentVerificationQueue.jsx` | 25 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/PaymentVerificationQueue.jsx` | 36 | Unknown columns selected from 'events' | has_cost, organizer_id, start_date | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/components/Admin/PaymentVerificationQueue.jsx` | 36 | Unknown column in .eq() on 'events' | has_cost | Replace 'has_cost' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/PaymentVerificationQueue.jsx` | 36 | Unknown column in .order() on 'events' | start_date | Replace 'start_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 35-326 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 45-91 | Unknown columns selected from 'profiles' | approval_status, first_name, is_active, last_name, role; first_name, is_active, last_name, role; name, slug | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 45 | Unknown column in .order() on 'profiles' | name | Replace 'name' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 49 | Unknown columns selected from 'tenants' | name | Update select list to V2 columns for 'tenants'. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 49 | Unknown column in .order() on 'tenants' | name | Replace 'name' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 145 | Unknown RPC 'add_tenant_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 166 | Unknown RPC 'remove_tenant_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Admin/PreviewWrapper.jsx` | 11-13 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/SecurityCheck.jsx` | 58 | Unknown table reference 'alumni_directory_public' | alumni_directory_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Admin/SuperAdminPanel.js` | 32-85 | Unknown columns selected from 'profiles' | first_name, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Admin/SuperAdminPanel.js` | 52-243 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/users/AdminUsersPage.jsx` | 40-120 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/users/UserDetailDrawer.jsx` | 20-21 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Admin/users/UserTable.jsx` | 30-31 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Auth/AuthCallback.js` | 27 | Unknown columns selected from 'profiles' | approval_status, company_name, degree_program, expected_graduation_year, first_name, graduation_year, is_profile_complete, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Auth/EmployerGuard.js` | 119 | Unknown columns selected from 'jobs' | posted_by, user_id | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Auth/EnhancedRegister.js` | 615 | Unknown RPC 'registration_check_identity' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Auth/EnhancedRegister.js` | 806 | Unknown columns inserted/upserted into 'profiles' | company_name, current_job_title, degree_code, department_id, first_name, last_name, location, phone, role | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Auth/ForgotPassword.js` | 44 | Unknown RPC 'get_security_question_for_email' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Auth/ForgotPassword.js` | 98 | Unknown RPC 'verify_security_answer_for_reset' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Auth/ForgotPassword.js` | 150 | Unknown RPC 'reset_password_with_security_token' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Auth/Profile.js` | 756 | Unknown RPC 'check_phone_taken' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Auth/Profile.js` | 1799-1978 | Unknown columns updated on 'profiles' | whatsapp_connected_at, whatsapp_phone | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Auth/ProfileResume.js` | 49 | Unknown column in .order() on 'user_resumes' | uploaded_at | Replace 'uploaded_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Auth/ProfileResume.js` | 64-199 | Unknown table reference 'resumes' | resumes | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Auth/ProfileResume.js` | 169-175 | Unknown columns updated on 'user_resumes' | is_primary | Use V2 columns for 'user_resumes'. | Open |
| P0 | `apps/web/src/components/Auth/RequestAlumniStatusButton.jsx` | 39-53 | Unknown table reference 'admin_worklist' | admin_worklist | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Auth/RequestAlumniStatusButton.jsx` | 66 | Unknown table reference 'activity_logs' | activity_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Auth/TwoFactorAuth.js` | 103-181 | Unknown table reference 'user_2fa_settings' | user_2fa_settings | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Companies/EditCompanyProfile.js` | 102-108 | Unknown table reference 'logos' | logos | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Companies/EditCompanyProfile.js` | 129 | Unknown columns updated on 'profiles' | company_size | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Companies/EmployerCompanyProfile.jsx` | 87 | Unknown RPC 'get_company_team_members' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Companies/PublicCompanyProfile.js` | 53 | Unknown columns selected from 'jobs' | logo_url, skills | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Dashboard/AdminDashboard-V3.jsx` | 37 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/AlumniDashboard-V3.jsx` | 87 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/AlumniEngagementScore.jsx` | 33 | Unknown RPC 'get_alumni_engagement_scores' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/CareerTrajectoryJobs.jsx` | 25 | Unknown RPC 'get_career_trajectory_jobs' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/CohortTrackingDashboard.jsx` | 22 | Unknown RPC 'get_cohort_tracking' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/DepartmentPlacementReport.jsx` | 31 | Unknown RPC 'get_department_placement_summary' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/DrivesMatchingProfile.jsx` | 42 | Unknown RPC 'get_drives_matching_profile' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/EmployerDashboard-V3.jsx` | 34 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/JobDeadlineAlerts.jsx` | 46 | Unknown RPC 'get_job_deadline_alerts' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/JobPostingFunnel.jsx` | 34 | Unknown RPC 'get_job_posting_funnel' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/MentorshipEffectivenessReport.jsx` | 22 | Unknown RPC 'get_mentorship_effectiveness_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/NAACAlumniOutcomeReport.jsx` | 22 | Unknown RPC 'get_naac_alumni_outcome_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/NIRFPlacementReport.jsx` | 22 | Unknown RPC 'get_nirf_placement_report' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` | 42 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` | 66 | Unknown column in .eq() on 'jobs' | is_active | Replace 'is_active' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Dashboard/PlacementFunnelChart.jsx` | 41 | Unknown RPC 'get_placement_funnel' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/PlacementOutcomePrediction.jsx` | 46 | Unknown RPC 'predict_placement_outcome' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/StudentDashboard-V3.jsx` | 44 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/StudentDashboard-V3.jsx` | 72 | Unknown RPC 'recommend_jobs_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/StudentDashboard-V3.jsx` | 73 | Unknown RPC 'recommend_mentors_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/StudentDashboard-V3.jsx` | 74 | Unknown RPC 'recommend_events_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Dashboard/SuperAdminDashboard-V3.jsx` | 34 | Unknown RPC 'get_dashboard_summary_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Directory/AlumniProfile.js` | 86 | Unknown RPC 'get_applicant_profile_for_job' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Directory/AlumniProfile.js` | 102 | Unknown table reference 'directory_profiles_public' | directory_profiles_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/AlumniProfile.js` | 149 | Unknown table reference 'v_profile_degrees_education' | v_profile_degrees_education | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/AlumniProfile.js` | 261 | Unknown columns selected from 'profiles' | experience | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Directory/DirectoryCardSplit.jsx` | 47 | Unknown table reference 'v_profile_degrees_education' | v_profile_degrees_education | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/DirectoryPage.jsx` | 186 | Unknown table reference 'v_profile_degrees_education' | v_profile_degrees_education | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/DirectoryPage.jsx` | 227 | Unknown table reference 'v_directory_connection_states' | v_directory_connection_states | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/DirectoryPage.jsx` | 241-251 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Directory/DirectoryPage.jsx` | 273 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Events/CreateEvent.js` | 281 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Events/CreateEvent.js` | 297 | Unknown RPC 'create_event_safe' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Events/EditEvent.js` | 363 | Unknown RPC 'update_event_safe' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Events/EmployerHostedEvents.jsx` | 132 | Unknown columns selected from 'events' | approval_status, category, end_date, is_approved, is_virtual, location, max_attendees, organizer_id, start_date, status, venue | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/components/Events/EmployerHostedEvents.jsx` | 132 | Unknown column in .order() on 'events' | start_date | Replace 'start_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 258 | Unknown columns inserted/upserted into 'event_rsvps' | attendance_status, wants_to_volunteer | Use V2 columns for 'event_rsvps'. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 277 | Unknown RPC 'admin_get_event_volunteers' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 345 | Unknown columns selected from 'event_attendees' | attendance_status, is_waitlisted | Update select list to V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 345-547 | Unknown column in .eq() on 'event_attendees' | attendance_status; is_waitlisted | Replace 'attendance_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 369 | Unknown columns selected from 'profiles' | current_position, first_name, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 472 | Unknown RPC 'delete_event_safe' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Events/EventDetail.js` | 590 | Unknown columns inserted/upserted into 'event_attendees' | attendance_status, is_waitlisted | Use V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/components/Events/EventFeedbackDashboard.js` | 104 | Unknown columns selected from 'event_feedback' | submitted_at | Update select list to V2 columns for 'event_feedback'. | Open |
| P0 | `apps/web/src/components/Events/EventFeedbackDashboard.js` | 104 | Unknown column in .order() on 'event_feedback' | submitted_at | Replace 'submitted_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Events/EventFeedbackDashboard.js` | 127 | Unknown columns selected from 'event_attendees' | attendance_status, registration_date | Update select list to V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/components/Events/EventModerationPanel.jsx` | 29 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 177-277 | Unknown columns selected from 'events' | address, approval_status, category, end_date, event_type, featured_image_url, is_published, is_virtual, location, start_date, venue; end_date, featured_image_url, is_featured, start_date | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 177 | Unknown column in .eq() on 'events' | is_featured | Replace 'is_featured' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 177 | Unknown column in .order() on 'events' | is_featured; start_date | Replace 'is_featured' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 333 | Unknown RPC 'get_event_attendance_counts' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 348 | Unknown columns selected from 'event_rsvps' | attendance_status | Update select list to V2 columns for 'event_rsvps'. | Open |
| P0 | `apps/web/src/components/Events/EventsList.js` | 368 | Unknown columns selected from 'event_attendees' | attendance_status | Update select list to V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/components/Founder/FounderCockpit.jsx` | 112 | Unknown table reference 'email_logs' | email_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Founder/FounderCockpit.jsx` | 231 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 74 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 239 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 340 | Unknown columns selected from 'tenants' | billing_cycle, tenant_id; role, tenant_id, user_id | Update select list to V2 columns for 'tenants'. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 341 | Unknown columns selected from 'tenant_memberships' | billing_cycle, status; created_at | Update select list to V2 columns for 'tenant_memberships'. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 341 | Unknown column in .order() on 'tenant_memberships' | created_at | Replace 'created_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 344 | Unknown table reference 'tenant_entitlements' | tenant_entitlements | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 375 | Unknown RPC 'update_tenant' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 387 | Unknown RPC 'create_tenant' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 408 | Unknown RPC 'add_tenant_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 425 | Unknown RPC 'remove_tenant_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Groups/CreateGroup.js` | 87-100 | Unknown table reference 'group_avatars' | group_avatars | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Groups/CreateGroup.js` | 114-130 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Groups/GroupCampaignsTab.jsx` | 340 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Groups/GroupDetail.js` | 230 | Unknown columns selected from 'group_members' | status | Update select list to V2 columns for 'group_members'. | Open |
| P0 | `apps/web/src/components/Groups/GroupDetail.js` | 230 | Unknown column in .eq() on 'group_members' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Groups/GroupDetail.js` | 264-2019 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Groups/GroupDetail.js` | 879-884 | Unknown table reference 'group_avatars' | group_avatars | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Groups/GroupPollsTab.jsx` | 38 | Unknown columns selected from 'group_polls' | closes_at, created_by, is_closed, is_multiple_choice | Update select list to V2 columns for 'group_polls'. | Open |
| P0 | `apps/web/src/components/Groups/GroupPollsTab.jsx` | 66 | Unknown columns inserted/upserted into 'group_poll_votes' | poll_id, voter_id | Use V2 columns for 'group_poll_votes'. | Open |
| P0 | `apps/web/src/components/Groups/GroupPollsTab.jsx` | 310 | Unknown columns inserted/upserted into 'group_polls' | created_by | Use V2 columns for 'group_polls'. | Open |
| P0 | `apps/web/src/components/Groups/GroupResourcesTab.jsx` | 53 | Unknown columns selected from 'group_resources' | download_count, file_size, is_pinned, mime_type, pin_order, resource_type, storage_path, url | Update select list to V2 columns for 'group_resources'. | Open |
| P0 | `apps/web/src/components/Groups/GroupResourcesTab.jsx` | 53 | Unknown column in .order() on 'group_resources' | is_pinned; pin_order | Replace 'is_pinned' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Groups/GroupResourcesTab.jsx` | 80 | Unknown columns updated on 'group_resources' | is_pinned, pin_order | Use V2 columns for 'group_resources'. | Open |
| P0 | `apps/web/src/components/Groups/GroupResourcesTab.jsx` | 293 | Unknown columns inserted/upserted into 'group_resources' | resource_type, uploaded_by, url | Use V2 columns for 'group_resources'. | Open |
| P0 | `apps/web/src/components/Groups/GroupsList.js` | 341 | Unknown columns selected from 'groups' | alumni_only, approval_status, category, group_avatar_url, is_admin_only_posts, is_approved, is_archived, is_private, tags | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/components/Jobs/ApplicationWithdraw.jsx` | 16 | Unknown RPC 'withdraw_application' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/ApplyDialog.jsx` | 100 | Unknown columns selected from 'jobs' | application_deadline, application_url, deadline, expires_at, external_url, is_active, is_approved, is_rejected | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/ApplyDialog.jsx` | 156 | Unknown table reference 'resumes' | resumes | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Jobs/ApplyDialog.jsx` | 167 | Unknown RPC 'job_apply' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 173-292 | Unknown RPC 'set_application_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 200 | Unknown columns selected from 'jobs' | co_owner_id | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 216 | Unknown columns selected from 'employer_pipeline_stages' | is_terminal, stage_bg, stage_color, stage_key, stage_label | Update select list to V2 columns for 'employer_pipeline_stages'. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 216 | Unknown column in .eq() on 'employer_pipeline_stages' | company_id; is_active | Replace 'company_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 239 | Unknown columns selected from 'job_applications' | applicant_id | Update select list to V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 461 | Unknown RPC 'save_employer_pipeline_stages' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CompanyTeamManagement.js` | 79-270 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Jobs/CompanyTeamManagement.js` | 84 | Unknown RPC 'get_company_team_members' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CompanyTeamManagement.js` | 111 | Unknown RPC 'add_company_team_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CompanyTeamManagement.js` | 141 | Unknown RPC 'update_team_member_role' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/CompanyTeamManagement.js` | 169 | Unknown RPC 'remove_team_member' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/EditJob.js` | 100 | Unknown columns selected from 'jobs' | application_deadline, application_url, apply_url, company_name, contact_email, contact_name, contact_phone, deadline, education_requirements, external_url, is_active, is_approved, logo_url, posted_by,... | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/JobAlerts.js` | 200 | Unknown RPC 'get_alert_performance_stats' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobAlerts.js` | 229 | Unknown RPC 'get_pending_transition_suggestions' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobAlerts.js` | 248 | Unknown RPC 'accept_transition_suggestion' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobAlerts.js` | 274 | Unknown RPC 'reject_transition_suggestion' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobApplicationStatus.js` | 50 | Unknown columns selected from 'job_applications' | rejection_reason | Update select list to V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/components/Jobs/JobApplicationStatus.js` | 50 | Unknown column in .eq() on 'job_applications' | applicant_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Jobs/JobApplicationStatus.js` | 72 | Unknown table reference 'resumes' | resumes | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Jobs/JobApplicationStatus.js` | 105 | Unknown RPC 'get_offer_letter_for_applicant' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobDetails.js` | 69 | Unknown RPC 'get_job_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobDetails.js` | 88 | Unknown columns selected from 'jobs' | ${safeFields}${adminFields} | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/JobDetails.js` | 326 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 204-1803 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1114 | Unknown RPC 'get_my_posted_jobs' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1127 | Unknown columns selected from 'jobs' | skills | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1158 | Unknown RPC 'search_jobs_with_education' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1177 | Unknown RPC 'get_jobs_public_v5' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1196 | Unknown table reference 'v_jobs_feed_inr' | v_jobs_feed_inr | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 212 | Unknown columns selected from 'jobs' | posted_by, user_id | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 251 | Unknown RPC 'get_applications_for_job_v2' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 278-760 | Unknown table reference 'resumes' | resumes | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 290 | Unknown columns selected from 'profiles' | first_name, last_name, name | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 478-638 | Unknown RPC 'set_application_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 576 | Unknown RPC 'send_offer_letter' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 703 | Unknown columns updated on 'job_applications' | employer_internal_notes, interview_notes | Use V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 906 | Unknown RPC 'bulk_set_application_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/OfferLetterActions.jsx` | 42 | Unknown RPC 'respond_to_offer' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/OfferLetterView.jsx` | 28 | Unknown RPC 'get_offer_letter_signed_url' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Jobs/PostJob.js` | 137 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Jobs/PostJob.js` | 1040-1319 | Unknown table reference 'logos' | logos | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Jobs/PostJob.js` | 1261 | Unknown columns selected from 'jobs' | company_name, deadline | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Jobs/SavedJobsPage.js` | 69 | Unknown columns selected from 'jobs' | application_deadline, application_url, company_name, deadline, expires_at, external_url, is_active, is_approved, is_rejected, source_type | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/components/Layout/Header.js` | 184-186 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Layout/Header.js` | 415 | Unknown RPC 'end_impersonation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Layout/V3Sidebar.jsx` | 160-161 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Mentorship/AdminMentorApprovals.js` | 324 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/AdminMentorApprovals.js` | 353-888 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorContactPanel.js` | 22 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorContactPanel.js` | 35 | Unknown column in .eq() on 'mentorship_requests' | mentee_id; mentor_id | Replace 'mentor_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorContactPanel.js` | 43 | Unknown column in .eq() on 'mentorship_relationships' | mentee_id; mentor_id | Replace 'mentor_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorProfile.js` | 79-174 | Unknown column in .eq() on 'mentorship_requests' | mentee_id; mentor_id | Replace 'mentor_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorProfile.js` | 131-141 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipCalendar.jsx` | 35 | Unknown columns selected from 'mentorship_requests' | meeting_url, mentee_id, mentor_id, scheduled_end_time, scheduled_start_time, session_notes | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipCalendar.jsx` | 35 | Unknown column in .eq() on 'mentorship_requests' | is_video_session_scheduled | Replace 'is_video_session_scheduled' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipCalendar.jsx` | 35 | Unknown column in .not() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipCalendar.jsx` | 35 | Unknown column in .order() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipCalendar.jsx` | 80 | Unknown table reference 'sessions_history' | sessions_history | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipSessionHistory.jsx` | 35 | Unknown RPC 'get_mentorship_session_history' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipSessionHistory.jsx` | 47 | Unknown column in .eq() on 'mentorship_sessions' | mentorship_request_id | Replace 'mentorship_request_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipSessionHistory.jsx` | 47 | Unknown column in .order() on 'mentorship_sessions' | scheduled_time | Replace 'scheduled_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipStatus.js` | 31 | Unknown table reference 'v_my_mentorship_requests' | v_my_mentorship_requests | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipStatus.js` | 36 | Unknown table reference 'v_my_mentorship_dashboard' | v_my_mentorship_dashboard | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipStatus.js` | 123 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/MentorshipTabs.jsx` | 39 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Mentorship/ScheduleVideoSessionModal.jsx` | 77 | Unknown RPC 'schedule_mentorship_video_session' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/SessionDetails.jsx` | 84 | Unknown RPC 'create_session_history_from_request' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/SessionDetails.jsx` | 113 | Unknown RPC 'update_session_feedback' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 85-137 | Unknown table reference 'sessions_history' | sessions_history | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 125 | Unknown RPC 'get_mentorship_session_history' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 795 | Unknown RPC 'get_mentorship_progress' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 810 | Unknown RPC 'toggle_goal_achieved' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 838 | Unknown RPC 'update_mentorship_goals' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/cards/MentorshipRelationshipCard.jsx` | 862 | Unknown RPC 'submit_mentorship_feedback' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/FindMentorsPanel.jsx` | 43 | Unknown RPC 'get_mentors_for_current_mentee' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 28 | Unknown columns selected from 'mentorship_appointments' | availability_id, meeting_url, mentee_id, topic | Update select list to V2 columns for 'mentorship_appointments'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 62 | Unknown columns selected from 'mentorship_relationships' | mentor_id | Update select list to V2 columns for 'mentorship_relationships'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 62 | Unknown column in .eq() on 'mentorship_relationships' | mentee_id | Replace 'mentee_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 71 | Unknown columns selected from 'mentor_availability' | mentor_id, notes, status | Update select list to V2 columns for 'mentor_availability'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 71 | Unknown column in .eq() on 'mentor_availability' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 88 | Unknown columns inserted/upserted into 'mentorship_appointments' | availability_id, mentee_id, topic | Use V2 columns for 'mentorship_appointments'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipAppointmentsPanel.jsx` | 102-132 | Unknown columns updated on 'mentor_availability' | status | Use V2 columns for 'mentor_availability'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 34 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 58 | Unknown table reference 'v_my_mentorship_relationships' | v_my_mentorship_relationships | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 85 | Unknown columns selected from 'mentorship_requests' | goals, is_video_session_scheduled, mentee_id, mentor_id, scheduled_end_time, scheduled_start_time, video_meeting_link | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 85-120 | Unknown column in .eq() on 'mentorship_requests' | is_video_session_scheduled; mentee_id; mentor_id | Replace 'is_video_session_scheduled' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 85 | Unknown column in .gte() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipHomePanel.jsx` | 85 | Unknown column in .order() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipPlansPanel.jsx` | 26 | Unknown table reference 'v_my_mentorship_relationships' | v_my_mentorship_relationships | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipPlansPanel.jsx` | 63 | Unknown columns inserted/upserted into 'mentorship_plans' | mentee_id, mentor_id, milestones, plan | Use V2 columns for 'mentorship_plans'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipProgramsPanel.jsx` | 26 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` | 43 | Unknown columns selected from 'profiles' | is_available_for_mentorship | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` | 83 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MyMenteesPanel.jsx` | 26 | Unknown table reference 'v_my_mentorship_relationships' | v_my_mentorship_relationships | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MyMenteesPanel.jsx` | 53 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/MyMentorsPanel.jsx` | 28 | Unknown table reference 'v_my_mentorship_relationships' | v_my_mentorship_relationships | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/SessionsPanel.jsx` | 47 | Unknown columns selected from 'mentorship_requests' | scheduled_start_time | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/SessionsPanel.jsx` | 47 | Unknown column in .eq() on 'mentorship_requests' | is_video_session_scheduled | Replace 'is_video_session_scheduled' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/SessionsPanel.jsx` | 47 | Unknown column in .gte() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Mentorship/panels/SessionsPanel.jsx` | 47 | Unknown column in .lte() on 'mentorship_requests' | scheduled_start_time | Replace 'scheduled_start_time' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 141 | Unknown columns selected from 'mentorship_requests' | mentee_id, mentor_id | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 150 | Unknown column in .eq() on 'mentorship_relationships' | mentee_id; mentor_id | Replace 'mentor_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 166 | Unknown columns selected from 'mentorship_relationships' | end_date, mentee_id, mentor_id, start_date | Update select list to V2 columns for 'mentorship_relationships'. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 266-655 | Unknown table reference 'v_my_dm_threads' | v_my_dm_threads | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 299-347 | Unknown table reference 'alumni_directory_public' | alumni_directory_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 322 | Unknown RPC 'dm_mark_thread_read' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Messages/ChatWindow.js` | 752 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/Notifications/NotificationBell.js` | 50 | Unknown RPC 'get_unread_notifications_count_by_type' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Notifications/NotificationBell.js` | 157 | Unknown RPC 'mark_notification_read' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/components/Notifications/NotificationsPage.js` | 115-247 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/Notifications/NotificationsPage.js` | 150 | Unknown columns selected from 'profiles' | digest_preference | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 122 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 187 | Unknown columns updated on 'profiles' | onboarding_skipped | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 219 | Unknown columns updated on 'companies' | industry, linkedin_url, location | Use V2 columns for 'companies'. | Open |
| P0 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 237 | Unknown columns inserted/upserted into 'student_placement_profiles' | backlog_status, certifications, profile_id | Use V2 columns for 'student_placement_profiles'. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 40 | Unknown columns selected from 'companies' | industry, location; title | Update select list to V2 columns for 'companies'. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 40 | Unknown column in .ilike() on 'companies' | title | Replace 'title' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 40 | Unknown column in .eq() on 'companies' | is_deleted | Replace 'is_deleted' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 41 | Unknown columns selected from 'placement_drives' | title | Update select list to V2 columns for 'placement_drives'. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 41 | Unknown column in .ilike() on 'placement_drives' | title | Replace 'title' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 41 | Unknown column in .eq() on 'placement_drives' | is_deleted | Replace 'is_deleted' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 43 | Unknown column in .eq() on 'profiles' | role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/components/Profile/PublicProfilePreview.jsx` | 34 | Unknown table reference 'directory_profiles_public' | directory_profiles_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/components/User/ClarificationModal.js` | 45 | Unknown columns inserted/upserted into 'notifications' | recipient_id, type | Use V2 columns for 'notifications'. | Open |
| P0 | `apps/web/src/components/common/Avatar.jsx` | 14 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/components/shared/ConnectionCTA.jsx` | 15-86 | Unknown columns inserted/upserted into 'notifications' | accepted_by, message, metadata, recipient_id, type; message, recipient_id, type | Use V2 columns for 'notifications'. | Open |
| P0 | `apps/web/src/contexts/AuthContext.js` | 421 | Unknown RPC 'revoke_my_session' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/contexts/AuthContext.js` | 616-980 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/contexts/AuthContext.js` | 799 | Unknown RPC 'is_session_revoked' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/contexts/RoleplayContext.jsx` | 106 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/contexts/ViewAsRoleContext.jsx` | 87 | Unknown table reference 'admin_impersonation_sessions' | admin_impersonation_sessions | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useAcademicsCatalog.ts` | 20 | Unknown table reference 'v_degrees' | v_degrees | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useAcademicsCatalog.ts` | 21 | Unknown table reference 'v_degree_department_groups' | v_degree_department_groups | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useConnectionRel.js` | 19 | Unknown table reference 'v_directory_connection_states' | v_directory_connection_states | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useConnectionStatus.js` | 16 | Unknown RPC 'get_connection_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useConnectionStatus.js` | 27 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useConnections.js` | 20-259 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useConnections.js` | 70 | Unknown columns selected from 'profiles' | company_name, current_job_title, degree_program, department, first_name, graduation_year, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/hooks/useConnections.js` | 255 | Unknown RPC 'remove_connection' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useConnectionsPanel.js` | 18-157 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useConnectionsPanel.js` | 37 | Unknown columns selected from 'profiles' | company_name, current_job_title, degree_program, department, first_name, graduation_year, last_name, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/hooks/useConnectionsPanel.js` | 100 | Unknown RPC 'connection_accept' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useDataValidation.js` | 21 | Unknown RPC 'admin_get_validation_runs' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useDataValidation.js` | 33 | Unknown RPC 'admin_run_validation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useDirectory.js` | 23-102 | Unknown table reference 'alumni_directory_public' | alumni_directory_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useDirectory.js` | 69 | Unknown RPC 'get_directory_profiles_search' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useDirectorySecure.js` | 55-80 | Unknown RPC 'get_directory_profiles_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 11 | Unknown table reference 'v_events_with_end_at' | v_events_with_end_at | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 27 | Unknown table reference 'v_my_event_rsvp' | v_my_event_rsvp | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 44 | Unknown columns selected from 'event_feedback' | comment | Update select list to V2 columns for 'event_feedback'. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 61 | Unknown table reference 'v_event_organizer' | v_event_organizer | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 92 | Unknown columns selected from 'event_attendees' | attendance_status | Update select list to V2 columns for 'event_attendees'. | Open |
| P0 | `apps/web/src/hooks/useEventData.js` | 104 | Unknown column in .eq() on 'events' | approval_status; is_published | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/useEventFeedback.js` | 40 | Unknown RPC 'get_my_event_feedback' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useEventFeedback.js` | 60 | Unknown RPC 'get_event_feedback_summary' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useEventFeedback.js` | 80 | Unknown RPC 'get_event_feedback_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useEventFeedback.js` | 98 | Unknown RPC 'submit_event_feedback' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useFeatureAccess.js` | 45-144 | Unknown RPC 'can_access_feature' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useFeatureDependencies.js` | 33 | Unknown columns selected from 'feature_dependencies' | dependency_type, depends_on_feature_key, feature_key | Update select list to V2 columns for 'feature_dependencies'. | Open |
| P0 | `apps/web/src/hooks/useFeatureFlag.js` | 179 | Unknown RPC 'can_access_feature' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useGlobalBadges.js` | 20 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useGroupManage.js` | 62-100 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/hooks/useMentorshipRoleContext.ts` | 37 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useMentorshipRoleContext.ts` | 63-69 | Unknown column in .eq() on 'mentorship_requests' | mentee_id; mentor_id | Replace 'mentee_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/useMentorshipRoleContext.ts` | 75-81 | Unknown column in .eq() on 'mentorship_relationships' | mentee_id; mentor_id | Replace 'mentee_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/useMentorshipSummary.js` | 42 | Unknown table reference 'v_my_mentorship_requests' | v_my_mentorship_requests | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useMentorshipSummary.js` | 46 | Unknown table reference 'v_my_mentorship_relationships' | v_my_mentorship_relationships | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useMentorshipSummary.js` | 49 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/hooks/useNotifications.ts` | 292-414 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/hooks/useOpenJobs.js` | 12 | Unknown columns selected from 'jobs' | application_deadline, company_name, deadline, department, experience_level, expires_at, is_active, is_approved, placement_visibility, posted_by | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/hooks/useProfileAchievements.js` | 42 | Unknown RPC 'get_profile_achievements' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useProfileAchievements.js` | 63 | Unknown RPC 'upsert_my_achievement' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useProfileAchievements.js` | 88 | Unknown RPC 'delete_my_achievement' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useProfileById.js` | 10 | Unknown columns selected from 'profiles' | first_name, last_name | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/hooks/useProfileContact.js` | 35 | Unknown RPC 'get_profile_contact_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useProfileDegrees.js` | 35 | Unknown RPC 'upsert_my_degree' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useProfileDegrees.js` | 61 | Unknown RPC 'delete_my_degree' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/usePublicEvents.js` | 20 | Unknown columns selected from 'events' | location, max_attendees, start_date | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/hooks/usePublicEvents.js` | 20 | Unknown column in .gte() on 'events' | start_date | Replace 'start_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/usePublicEvents.js` | 20 | Unknown column in .order() on 'events' | start_date | Replace 'start_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/usePublicJobs.js` | 17 | Unknown columns selected from 'jobs' | company_name | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/hooks/usePublicJobs.js` | 17 | Unknown column in .eq() on 'jobs' | is_active | Replace 'is_active' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/usePublicStats.js` | 17 | Unknown column in .eq() on 'jobs' | is_active | Replace 'is_active' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/hooks/useRecentActivity.js` | 23 | Unknown RPC 'get_recent_activity' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useSSOAuth.js` | 26 | Unknown RPC 'resolve_sso_provider' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useSecurityQuestion.js` | 51 | Unknown RPC 'set_my_security_question' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useSecurityQuestion.js` | 75 | Unknown RPC 'verify_my_security_answer' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/hooks/useSidebarNavigation.js` | 46-273 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/hooks/useSidebarNavigation.js` | 219 | Unknown RPC 'can_access_feature' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/lib/hydrateIdentity.ts` | 13 | Unknown table reference 'alumni_directory_public' | alumni_directory_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/lib/hydrateIdentity.ts` | 30 | Unknown columns selected from 'profiles' | location | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/lib/queries/mentorship.ts` | 12 | Unknown table reference 'v_my_mentorship_requests' | v_my_mentorship_requests | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/lib/queries/mentorship.ts` | 38 | Unknown table reference 'v_my_mentorship_dashboard' | v_my_mentorship_dashboard | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/lib/queries/mentorship.ts` | 64 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 76 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 130 | Unknown columns selected from 'events' | name; start_date | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 130 | Unknown column in .eq() on 'events' | is_archived | Replace 'is_archived' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 130 | Unknown column in .order() on 'events' | start_date | Replace 'start_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 131 | Unknown column in .eq() on 'groups' | is_archived | Replace 'is_archived' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminGroupsPage.jsx` | 69 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/AdminGroupsPage.jsx` | 96 | Unknown columns selected from 'groups' | alumni_only, approval_status, group_avatar_url, is_approved, is_archived, is_private, is_rejected, rejection_reason, tags | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/pages/AdminNewsPage.jsx` | 191-220 | Unknown table reference 'news_comments' | news_comments | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 83 | Unknown columns selected from 'notification_digest_queue' | category, item_count, severity | Update select list to V2 columns for 'notification_digest_queue'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 83 | Unknown column in .eq() on 'notification_digest_queue' | digest_sent | Replace 'digest_sent' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 99-122 | Unknown column in .eq() on 'profiles' | approval_status; status | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 100-128 | Unknown column in .eq() on 'jobs' | approval_status | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 101-134 | Unknown column in .eq() on 'events' | approval_status; status | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 102-318 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 122 | Unknown columns selected from 'profiles' | approval_status, company_name, posted_by, title; approval_status, created_by, is_approved, is_archived, is_rejected, name; approval_status, created_by, title; approval_status, role; status, user_id | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 128 | Unknown columns selected from 'jobs' | approval_status; approval_status, company_name, posted_by; approval_status, is_approved, is_archived, is_rejected, name; user_id | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 134 | Unknown columns selected from 'events' | approval_status; approval_status, is_approved, is_archived, is_rejected, name; status, user_id | Update select list to V2 columns for 'events'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 146 | Unknown columns selected from 'groups' | approval_status, is_approved, is_archived, is_rejected | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 302 | Unknown columns updated on 'jobs' | approval_status | Use V2 columns for 'jobs'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 310 | Unknown columns updated on 'events' | approval_status | Use V2 columns for 'events'. | Open |
| P0 | `apps/web/src/pages/AdminWorklistPage.jsx` | 326 | Unknown columns updated on 'groups' | approval_status, is_approved | Use V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/pages/AlumniGivingItemDetailPage.js` | 64 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/AlumniGivingPage.js` | 41 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/ContactUs.js` | 68 | Unknown table reference 'contact_submissions' | contact_submissions | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/GroupManage.jsx` | 94-413 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/InstitutionAdminPage.jsx` | 23 | Unknown columns selected from 'tenant_memberships' | created_at | Update select list to V2 columns for 'tenant_memberships'. | Open |
| P0 | `apps/web/src/pages/InstitutionAdminPage.jsx` | 23 | Unknown column in .order() on 'tenant_memberships' | created_at | Replace 'created_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/InstitutionAdminPage.jsx` | 28 | Unknown table reference 'tenant_invitations' | tenant_invitations | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/InstitutionSetupPage.jsx` | 105 | Unknown RPC 'update_institution_branding' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/InstitutionSetupPage.jsx` | 131 | Unknown RPC 'create_tenant_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/InstitutionSignupPage.jsx` | 58 | Unknown RPC 'create_institution' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/MyContributionsPage.js` | 18 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/Profile/Security.jsx` | 155 | Unknown table reference 'user_data_exports' | user_data_exports | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/Profile/Security.jsx` | 195 | Unknown RPC 'get_my_export_download_url' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/Profile/Security.jsx` | 294 | Unknown RPC 'request_account_deletion' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 131 | Unknown columns selected from 'notification_preferences' | category, email_enabled, frequency, in_app_enabled, priority, whatsapp_enabled | Update select list to V2 columns for 'notification_preferences'. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 148-236 | Unknown table reference 'email_preferences' | email_preferences | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 164 | Unknown columns selected from 'profiles' | whatsapp_connected_at, whatsapp_phone | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 320 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 615-635 | Unknown columns updated on 'profiles' | whatsapp_connected_at, whatsapp_phone | Use V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 766 | Unknown columns selected from 'notification_provider_configs' | enabled, is_mock, key | Update select list to V2 columns for 'notification_provider_configs'. | Open |
| P0 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 766 | Unknown column in .order() on 'notification_provider_configs' | key | Replace 'key' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/pages/SupportReportsDashboard.jsx` | 31 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/pages/UserProfilePage.js` | 55 | Unknown RPC 'get_profile_by_id_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/pages/UserProfilePage.js` | 74-76 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/routes/RequireGroupAdmin.jsx` | 34 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/services/adminMentorship.js` | 9 | Unknown RPC 'admin_update_mentee_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/adminMentorship.js` | 17 | Unknown RPC 'admin_update_mentor_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/adminMentorship.js` | 31 | Unknown RPC 'admin_update_mentor_status_bulk' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/adminMentorship.js` | 51 | Unknown RPC 'notify_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/avatar.js` | 13 | Unknown RPC 'get_signed_avatar_url' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/avatar.js` | 60 | Unknown RPC 'get_signed_avatar_urls' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/avatar.js` | 142-168 | Unknown table reference 'avatars' | avatars | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/services/avatar.js` | 153 | Unknown RPC 'update_user_avatar' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/avatar.js` | 188 | Unknown RPC 'admin_get_avatar' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 29-46 | Unknown RPC 'get_directory_profiles_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 68 | Unknown table reference 'directory_profiles_public' | directory_profiles_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 83 | Unknown RPC 'get_profile_contact_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 97 | Unknown RPC 'log_directory_action' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 113 | Unknown RPC 'get_profile_view_stats' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 127 | Unknown RPC 'log_profile_view' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 152 | Unknown RPC 'get_mentor_contact' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 170 | Unknown RPC 'toggle_profile_bookmark' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 188 | Unknown RPC 'get_profile_bookmarks' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/directoryApi.js` | 204 | Unknown RPC 'is_profile_bookmarked' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 24 | Unknown columns selected from 'job_alerts' | alert_name, experience_level, job_type, keywords, last_sent_at, location, max_salary, min_salary | Update select list to V2 columns for 'job_alerts'. | Open |
| P0 | `apps/web/src/services/jobService.js` | 24 | Unknown column in .eq() on 'job_alerts' | user_id | Replace 'user_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/jobService.js` | 81 | Unknown RPC 'create_job_validated' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 148 | Unknown RPC 'update_job_validated' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 180 | Unknown RPC 'toggle_job_visibility' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 215 | Unknown RPC 'disable_job_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 324 | Unknown RPC 'get_job_details' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 352 | Unknown RPC 'get_job_for_edit' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 376 | Unknown RPC 'create_job_alert' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 419 | Unknown RPC 'update_job_alert' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 458 | Unknown RPC 'delete_job_alert' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/jobService.js` | 492 | Unknown RPC 'job_apply' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentors.js` | 48-164 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/services/mentors.js` | 129 | Unknown RPC 'save_mentor_profile' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 104 | Unknown RPC 'mentorship_request_create' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 115-126 | Unknown RPC 'mentorship_request_respond_v2' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 137 | Unknown RPC 'mentorship_request_cancel' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 146 | Unknown RPC 'cancel_mentorship_session' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 156 | Unknown RPC 'mentorship_toggle_availability' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/mentorship.ts` | 167 | Unknown RPC 'admin_force_mentor_unavailable' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/services/socialLinks.ts` | 18 | Unknown table reference 'profile_social_links' | profile_social_links | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/services/socialLinks.ts` | 41 | Unknown columns selected from 'social_links' | type | Update select list to V2 columns for 'social_links'. | Open |
| P0 | `apps/web/src/services/templateService.js` | 79-99 | Unknown column in .eq() on 'template_packs' | discipline; status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 79 | Unknown column in .order() on 'template_packs' | discipline | Replace 'discipline' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 120 | Unknown column in .eq() on 'template_pack_items' | pack_id | Replace 'pack_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 138 | Unknown column in .eq() on 'profile_field_templates' | discipline; status | Replace 'discipline' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 138 | Unknown column in .order() on 'profile_field_templates' | display_order | Replace 'display_order' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 159 | Unknown column in .eq() on 'module_templates' | discipline; status | Replace 'discipline' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/services/templateService.js` | 159 | Unknown column in .order() on 'module_templates' | module | Replace 'module' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/shared/utils/saveEventImage.js` | 38 | Unknown columns updated on 'events' | featured_image_path, featured_image_url | Use V2 columns for 'events'. | Open |
| P0 | `apps/web/src/utils/__tests__/roles.test.js` | 119 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/acl.ts` | 8-102 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/activityLogger.js` | 34 | Unknown table reference 'user_activity_logs' | user_activity_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/batchYear.js` | 8-34 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/bookmarks.js` | 3 | Unknown RPC 'toggle_job_bookmark' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/changeUserRole.js` | 41 | Unknown column in .eq() on 'profiles' | role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/changeUserRole.js` | 43 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/changeUserRole.js` | 59 | Unknown RPC 'safe_change_user_role' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/connections.js` | 11-150 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/connections.js` | 25 | Unknown table reference 'v_directory_connection_states' | v_directory_connection_states | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/connections.js` | 215 | Unknown RPC 'update_connection_status' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/connections.js` | 241 | Unknown RPC 'connection_accept' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/connections.js` | 288 | Unknown RPC 'request_connection_for_job' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/connections.js` | 311 | Unknown RPC 'request_connection_for_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 36 | Unknown columns selected from 'group_members' | content, created_at, edited_at, is_edited, post_id; content, created_at, status; created_at, description, goal_amount, status, title; created_at, description, question, status; created_at, description... | Update select list to V2 columns for 'group_members'. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 36 | Unknown column in .order() on 'group_members' | created_at | Replace 'created_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 36 | Unknown column in .eq() on 'group_members' | author_id; created_by; uploaded_by | Replace 'author_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 41 | Unknown columns selected from 'group_posts' | description, goal_amount; description, question; description, resource_type, url; edited_at, is_edited, post_id | Update select list to V2 columns for 'group_posts'. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 41 | Unknown column in .eq() on 'group_posts' | created_by; uploaded_by; user_id | Replace 'user_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 46 | Unknown columns selected from 'group_comments' | description, goal_amount, group_id, status, title; description, group_id, question, status; description, group_id, resource_type, title, url; edited_at, is_edited | Update select list to V2 columns for 'group_comments'. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 46 | Unknown column in .eq() on 'group_comments' | created_by; uploaded_by | Replace 'created_by' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 51 | Unknown columns selected from 'group_polls' | goal_amount, title; resource_type, title, url | Update select list to V2 columns for 'group_polls'. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 51 | Unknown column in .eq() on 'group_polls' | created_by; uploaded_by | Replace 'created_by' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 56 | Unknown columns selected from 'group_resources' | goal_amount, status; resource_type, url | Update select list to V2 columns for 'group_resources'. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 56 | Unknown column in .eq() on 'group_resources' | uploaded_by | Replace 'uploaded_by' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/groupPrivacyExport.js` | 61 | Unknown table reference 'group_campaigns' | group_campaigns | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/jobApplications.js` | 8-27 | Unknown column in .eq() on 'job_applications' | applicant_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 34 | Unknown columns selected from 'job_applications' | alert_name, experience_level, frequency, is_active, job_type, keywords, location, max_salary, min_salary; application_id, expires_at, file_name, notes | Update select list to V2 columns for 'job_applications'. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 34 | Unknown column in .eq() on 'job_applications' | applicant_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 39 | Unknown columns selected from 'job_alerts' | alert_name, experience_level, job_type, keywords, location, max_salary, min_salary; application_id, expires_at, file_name, job_id, notes, status; job_id | Update select list to V2 columns for 'job_alerts'. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 39 | Unknown column in .eq() on 'job_alerts' | applicant_id; user_id | Replace 'user_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 44 | Unknown columns selected from 'job_bookmarks' | application_id, expires_at, file_name, notes, status | Update select list to V2 columns for 'job_bookmarks'. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 44 | Unknown column in .eq() on 'job_bookmarks' | applicant_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 49 | Unknown columns selected from 'offer_letters' | application_id, file_name, job_id, notes | Update select list to V2 columns for 'offer_letters'. | Open |
| P0 | `apps/web/src/utils/jobPrivacyExport.js` | 49 | Unknown column in .eq() on 'offer_letters' | applicant_id | Replace 'applicant_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/memberships.js` | 21 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/memberships.js` | 29 | Unknown columns selected from 'group_members' | status | Update select list to V2 columns for 'group_members'. | Open |
| P0 | `apps/web/src/utils/memberships.js` | 29 | Unknown column in .eq() on 'group_members' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/moderationApi.js` | 19 | Unknown RPC 'admin_approve_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/moderationApi.js` | 25 | Unknown RPC 'admin_reject_event' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/moderationApi.js` | 32 | Unknown column in .eq() on 'events' | approval_status | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/roles.js` | 35-51 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 124 | Unknown column in .order() on 'feature_catalog' | display_name; module | Replace 'module' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 149 | Unknown column in .order() on 'packages' | tier_order | Replace 'tier_order' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 169 | Unknown table reference 'tenant_entitlements' | tenant_entitlements | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 209 | Unknown RPC 'assign_tenant_entitlement' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 224 | Unknown RPC 'revoke_tenant_entitlement' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 239 | Unknown RPC 'update_package_feature_mapping' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 255 | Unknown RPC 'remove_package_feature_mapping' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 718-1439 | Unknown columns selected from 'profiles' | approval_status, company_name, current_position, degree_code, department_id, expected_graduation_year, first_name, graduation_year, is_active, is_approved, is_available_for_mentorship, is_private, is_... | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 728-763 | Unknown RPC 'get_profile_by_id_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 770 | Unknown column in .gte() on 'events' | event_date | Replace 'event_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 770 | Unknown column in .order() on 'events' | event_date | Replace 'event_date' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 797 | Unknown column in .eq() on 'jobs' | is_active | Replace 'is_active' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 838 | Unknown RPC 'get_user_conversations_v2' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 894-897 | Unknown RPC 'get_or_create_dm_thread' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 903 | Unknown RPC 'dm_get_or_create_thread' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 925 | Unknown columns selected from 'dm_messages' | body, metadata, read_at, thread_id | Update select list to V2 columns for 'dm_messages'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 925-971 | Unknown column in .eq() on 'dm_messages' | thread_id | Replace 'thread_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 925-984 | Unknown column in .is() on 'dm_messages' | deleted_at; read_at | Replace 'deleted_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 951 | Unknown columns updated on 'dm_threads' | last_message_at | Use V2 columns for 'dm_threads'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 961-971 | Unknown columns updated on 'dm_messages' | read_at | Use V2 columns for 'dm_messages'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 998-1009 | Unknown table reference 'message_attachments' | message_attachments | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1019 | Unknown table reference 'mentors' | mentors | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1030 | Unknown RPC 'mentorship_request_create' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1063-1100 | Unknown column in .eq() on 'groups' | is_archived; is_private | Replace 'is_archived' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1178 | Unknown RPC 'get_group_details_secure' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1216 | Unknown table reference 'alumni_directory_public' | alumni_directory_public | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1243 | Unknown RPC 'accept_group_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1250 | Unknown RPC 'reject_group_invitation' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1273 | Unknown RPC 'list_group_members_paged' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1295 | Unknown RPC 'count_group_members' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1304 | Unknown RPC 'create_group_and_add_admin' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1336 | Unknown column in .is() on 'group_posts' | parent_post_id | Replace 'parent_post_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1355 | Unknown column in .eq() on 'group_posts' | parent_post_id | Replace 'parent_post_id' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1493-1500 | Unknown columns selected from 'group_members' | created_at; created_at, status | Update select list to V2 columns for 'group_members'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1493-1500 | Unknown column in .eq() on 'group_members' | status | Replace 'status' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1493-1500 | Unknown column in .order() on 'group_members' | created_at | Replace 'created_at' with a V2 column or remove filter. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1549 | Unknown columns selected from 'groups' | approval_status, group_avatar_url, is_admin_only_posts, is_approved, is_archived, is_private, tags | Update select list to V2 columns for 'groups'. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1630 | Unknown table reference 'v_my_mentorship_requests' | v_my_mentorship_requests | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1634 | Unknown table reference 'v_my_mentorship_dashboard' | v_my_mentorship_dashboard | Replace with a V2 table or create compatibility view. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1682 | Unknown RPC 'are_users_connected' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `apps/web/src/utils/supabase.js` | 1693 | Unknown table reference 'connections' | connections | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/_shared/featureFlags.ts` | 14 | Unknown table reference 'feature_flags' | feature_flags | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/_shared/userStatus.ts` | 26 | Unknown columns selected from 'profiles' | approval_status | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/admin-invite-user/index.ts` | 39 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/admin-invite-user/index.ts` | 43 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 75-153 | Unknown columns selected from 'profiles' | action_code, entity_type; first_name; role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 79 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 88-203 | Unknown table reference 'ai_usage_logs' | ai_usage_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 143-145 | Unknown column in .eq() on 'profiles' | approval_status; role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 143-145 | Unknown column in .gte() on 'profiles' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 143-145 | Unknown column in .lt() on 'profiles' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 147 | Unknown columns selected from 'jobs' | action_code, entity_type; role | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 147 | Unknown column in .eq() on 'jobs' | approval_status; is_deleted | Replace 'approval_status' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 147 | Unknown column in .gte() on 'jobs' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 147 | Unknown column in .lt() on 'jobs' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 150 | Unknown columns selected from 'events' | action_code, entity_type; role | Update select list to V2 columns for 'events'. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 150 | Unknown column in .gte() on 'events' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 150 | Unknown column in .lt() on 'events' | start_at | Replace 'start_at' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 150 | Unknown column in .eq() on 'events' | is_deleted | Replace 'is_deleted' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/admin-narrative/index.ts` | 154 | Unknown table reference 'activity_events' | activity_events | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/ai-job-post-assistant/index.ts` | 53 | Unknown columns selected from 'profiles' | is_admin, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/check-job-fit/index.ts` | 112 | Unknown columns selected from 'jobs' | department, requirements, skills | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `supabase/functions/check-job-fit/index.ts` | 117 | Unknown columns selected from 'profiles' | bio, company_name, current_job_title, department, graduation_year, headline, location, skills | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/configure-smtp/index.ts` | 40 | Unknown columns selected from 'profiles' | is_admin, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/configure-smtp/index.ts` | 152 | Unknown RPC 'upsert_smtp_settings' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/email-unsubscribe/index.ts` | 87 | Unknown table reference 'email_queue' | email_queue | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-unsubscribe/index.ts` | 100 | Unknown table reference 'email_suppression' | email_suppression | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-unsubscribe/index.ts` | 109 | Unknown table reference 'email_preferences' | email_preferences | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-unsubscribe/index.ts` | 119 | Unknown table reference 'email_consent_audit' | email_consent_audit | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-webhook/index.ts` | 38-176 | Unknown table reference 'email_webhook_events' | email_webhook_events | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-webhook/index.ts` | 64-161 | Unknown table reference 'email_logs' | email_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-webhook/index.ts` | 96-126 | Unknown table reference 'email_suppression' | email_suppression | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-webhook/index.ts` | 137 | Unknown columns inserted/upserted into 'notifications' | message | Use V2 columns for 'notifications'. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 105 | Unknown table reference 'smtp_settings' | smtp_settings | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 119-149 | Unknown table reference 'email_rate_limits' | email_rate_limits | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 134-387 | Unknown table reference 'email_queue' | email_queue | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 192-281 | Unknown table reference 'email_preferences' | email_preferences | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 225 | Unknown column in .eq() on 'email_templates' | is_approved; locale | Replace 'locale' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 225 | Unknown column in .order() on 'email_templates' | version | Replace 'version' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 241 | Unknown table reference 'email_suppression' | email_suppression | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 333-364 | Unknown table reference 'email_logs' | email_logs | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/email-worker/index.ts` | 399 | Unknown columns inserted/upserted into 'notifications' | message | Use V2 columns for 'notifications'. | Open |
| P0 | `supabase/functions/find-mentor-match/index.ts` | 72-211 | Unknown columns selected from 'profiles' | bio, company_name, current_job_title, department, first_name, graduation_year, headline, interests, last_name, location, mentor_status, skills; bio, company_name, current_job_title, department, first_... | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/find-mentor-match/index.ts` | 81-202 | Unknown RPC 'recommend_mentors_for_user' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/find-mentor-match/index.ts` | 98 | Unknown column in .eq() on 'profiles' | mentor_status; role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/founder-roleplay-swap/index.ts` | 7-243 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/founder-roleplay-swap/index.ts` | 83-238 | Unknown columns selected from 'profiles' | approval_status, role; role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/founder-roleplay-swap/index.ts` | 190-251 | Unknown table reference 'admin_actions' | admin_actions | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/google-calendar-integration/index.ts` | 232 | Unknown columns selected from 'mentorship_requests' | mentee_id, mentor_id | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `supabase/functions/google-calendar-integration/index.ts` | 245 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/google-calendar-integration/index.ts` | 249 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/google-calendar-integration/index.ts` | 289 | Unknown columns updated on 'mentorship_requests' | google_calendar_event_id, google_meet_link | Use V2 columns for 'mentorship_requests'. | Open |
| P0 | `supabase/functions/graduation-transition-agent/index.ts` | 87 | Unknown columns selected from 'profiles' | expected_graduation_year, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/graduation-transition-agent/index.ts` | 87 | Unknown column in .eq() on 'profiles' | expected_graduation_year; role | Replace 'role' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/graduation-transition-agent/index.ts` | 120 | Unknown column in .eq() on 'job_alerts' | user_id | Replace 'user_id' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/graduation-transition-agent/index.ts` | 141-162 | Unknown table reference 'alert_transition_suggestions' | alert_transition_suggestions | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/graduation-transition-agent/index.ts` | 194 | Unknown columns updated on 'profiles' | role | Use V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/import-processor/processor.ts` | 38-60 | Unknown table reference 'csv_files' | csv_files | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/import-processor/processor.ts` | 113 | Unknown columns selected from 'events' | start_date | Update select list to V2 columns for 'events'. | Open |
| P0 | `supabase/functions/process-email-action/index.ts` | 59 | Unknown RPC 'process_email_action' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/send-event-broadcast/index.ts` | 69 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-event-broadcast/index.ts` | 98 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 73-127 | Unknown columns selected from 'profiles' | role; role, whatsapp_phone | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 107 | Unknown columns inserted/upserted into 'notifications' | link, message, metadata, recipient_id, type | Use V2 columns for 'notifications'. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 121 | Unknown columns selected from 'notification_provider_configs' | enabled, is_mock, key | Update select list to V2 columns for 'notification_provider_configs'. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 143 | Unknown RPC 'should_send_via_channel_v2' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 155 | Unknown RPC 'check_notification_rate_limit_v2' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 169 | Unknown column in .eq() on 'notification_delivery_log' | idempotency_key | Replace 'idempotency_key' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 183 | Unknown table reference 'whatsapp_mock_outbox' | whatsapp_mock_outbox | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 197 | Unknown table reference 'push_mock_outbox' | push_mock_outbox | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 217 | Unknown table reference 'email_queue' | email_queue | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/send-external-notification/index.ts` | 314 | Unknown columns inserted/upserted into 'notification_delivery_log' | idempotency_key, notification_type, recipient_id | Use V2 columns for 'notification_delivery_log'. | Open |
| P0 | `supabase/functions/send-job-notification/index.ts` | 80 | Unknown columns selected from 'jobs' | posted_by, user_id | Update select list to V2 columns for 'jobs'. | Open |
| P0 | `supabase/functions/send-job-notification/index.ts` | 86 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-job-notification/index.ts` | 90 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/send-mentorship-notification/index.ts` | 89 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-mentorship-notification/index.ts` | 93 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/send-mentorship-notification/index.ts` | 102 | Unknown columns selected from 'mentorship_requests' | mentee_id, mentor_id | Update select list to V2 columns for 'mentorship_requests'. | Open |
| P0 | `supabase/functions/send-resend-email/index.ts` | 61 | Unknown columns selected from 'profiles' | is_admin, role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-templated-email/index.ts` | 74 | Unknown columns selected from 'profiles' | role | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-templated-email/index.ts` | 78 | Legacy admin/super_admin string role check | — | Use tenant_memberships.role / platform_memberships.role and tenant_role_enum / platform_role_enum values. | Open |
| P0 | `supabase/functions/send-weekly-digest/index.ts` | 80 | Unknown columns selected from 'job_alerts' | user_id | Update select list to V2 columns for 'job_alerts'. | Open |
| P0 | `supabase/functions/send-weekly-digest/index.ts` | 123 | Unknown column in .eq() on 'notifications' | recipient_id; type | Replace 'recipient_id' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 119 | Unknown columns selected from 'profiles' | whatsapp_connected_at, whatsapp_phone | Update select list to V2 columns for 'profiles'. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 133 | Unknown columns selected from 'notification_preferences' | frequency, priority, whatsapp_enabled | Update select list to V2 columns for 'notification_preferences'. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 133 | Unknown column in .eq() on 'notification_preferences' | category | Replace 'category' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 169 | Unknown column in .eq() on 'notification_delivery_log' | idempotency_key | Replace 'idempotency_key' with a V2 column or remove filter. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 184 | Unknown RPC 'check_notification_rate_limit' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 238 | Unknown table reference 'whatsapp_mock_outbox' | whatsapp_mock_outbox | Replace with a V2 table or create compatibility view. | Open |
| P0 | `supabase/functions/send-whatsapp-notification/index.ts` | 250 | Unknown RPC 'log_notification_delivery' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/set-role/index.ts` | 88 | Unknown RPC 'set_own_role' | — | Verify function exists in V2 public functions or replace call. | Open |
| P0 | `supabase/functions/smart-digest-summary/index.ts` | 56 | Unknown columns selected from 'notifications' | read, type | Update select list to V2 columns for 'notifications'. | Open |
| P0 | `supabase/functions/whatsapp-webhook/index.ts` | 108 | Unknown table reference 'whatsapp_webhook_log' | whatsapp_webhook_log | Replace with a V2 table or create compatibility view. | Open |
| P1 | `apps/web/src/api/campaigns.js` | 16 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/dm.js` | 75 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/dm.js` | 200 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/api/dm.js` | 200 | References deprecated/legacy table 'dm_participants' | — | Migrate to canonical V2 table 'conversation_participants'. | Open |
| P1 | `apps/web/src/api/dm.js` | 262-287 | Missing explicit tenant_id filter on 'conversations' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/dm.js` | 350 | References deprecated/legacy table 'dm_messages' | — | Migrate to canonical V2 table 'messages'. | Open |
| P1 | `apps/web/src/api/emailTemplates.js` | 16 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/events.js` | 26-118 | Missing explicit tenant_id filter on 'event_groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/events.js` | 111 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/groups.js` | 17 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/groups.js` | 69-709 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/jobs.js` | 131 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/mentorshipApi.js` | 248-269 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/news.js` | 14-324 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/news.js` | 403 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/payments.js` | 26 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/payments.js` | 134-159 | Missing explicit tenant_id filter on 'event_payment_settings' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 44-267 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 100-1008 | Missing explicit tenant_id filter on 'placement_drives' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 109-1135 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 339-350 | Missing explicit tenant_id filter on 'student_placement_profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 359 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/placementApi.js` | 377-411 | Missing explicit tenant_id filter on 'placement_eligibility_rules' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/privacy.js` | 18-270 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/api/warnings.js` | 19 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 115-120 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 118 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/AdminNarrativeCard.jsx` | 119 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/AdminSettings.js` | 145-199 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/Analytics.js` | 231 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/CSVExport.js` | 209 | Missing explicit tenant_id filter on 'csv_import_history' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/CSVImportExport.js` | 131 | Missing explicit tenant_id filter on 'csv_import_history' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/ContentApproval.js` | 63 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/ContentApproval.js` | 71 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/ContentApproval.js` | 79-113 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/DataVerificationDashboard.jsx` | 51 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/DataVerificationDashboard.jsx` | 53 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/EventFeedbackReport.js` | 19 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/PaymentVerificationQueue.jsx` | 36 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/PlatformUserManagement.jsx` | 45-91 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Admin/SuperAdminPanel.js` | 32-85 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/AuthCallback.js` | 27 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/EmployerGuard.js` | 63 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/EmployerGuard.js` | 119 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/EnhancedRegister.js` | 797-806 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/Profile.js` | 229-968 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/Profile.js` | 933-1978 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Auth/ProfileCompletion.jsx` | 384 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/EditCompanyProfile.js` | 36-118 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/EditCompanyProfile.js` | 129 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/EmployerCompanyProfile.jsx` | 69 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/EmployerCompanyProfile.jsx` | 78 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/PublicCompanyProfile.js` | 27 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Companies/PublicCompanyProfile.js` | 53 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Dashboard/PlacementDashboard-V3.jsx` | 66 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Directory/AlumniProfile.js` | 261 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Events/EditEvent.js` | 111 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Events/EmployerHostedEvents.jsx` | 132 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Events/EventDetail.js` | 369 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Events/EventFeedbackDashboard.js` | 70 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Events/EventsList.js` | 177-277 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Founder/TenantManagementPanel.jsx` | 239 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Groups/GroupsList.js` | 341 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/ApplyDialog.jsx` | 100 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 200 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/CandidatePipeline.jsx` | 216 | Missing explicit tenant_id filter on 'employer_pipeline_stages' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/EditJob.js` | 100-367 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/JobDetails.js` | 88 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/JobListingsPage.js` | 1018-1127 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 212 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/ManageJobApplications.js` | 290 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/MyJobPostings.js` | 45 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/PostJob.js` | 1102-1361 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/PostJobWithLink.js` | 27 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Jobs/SavedJobsPage.js` | 69 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Mentorship/MenteeRegistrationForm.js` | 58-148 | Missing explicit tenant_id filter on 'mentee_profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Mentorship/panels/MentorshipProgramsPanel.jsx` | 33-69 | Missing explicit tenant_id filter on 'mentorship_programs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Mentorship/panels/MentorshipSettingsPanel.jsx` | 43 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Messages/ChatWindow.js` | 246-256 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/components/Messages/ChatWindow.js` | 256 | Missing explicit tenant_id filter on 'dm_threads' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Messages/MessagingSystem.js` | 183-184 | References deprecated/legacy table 'dm_messages' | — | Migrate to canonical V2 table 'messages'. | Open |
| P1 | `apps/web/src/components/Messages/MessagingSystem.js` | 185 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/components/Messages/MessagingSystem.js` | 192 | References deprecated/legacy table 'dm_participants' | — | Migrate to canonical V2 table 'conversation_participants'. | Open |
| P1 | `apps/web/src/components/Notifications/NotificationBell.js` | 131 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Notifications/NotificationsPage.js` | 150 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 122-207 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 219 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Onboarding/OnboardingWizard.jsx` | 237 | Missing explicit tenant_id filter on 'student_placement_profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 40 | Missing explicit tenant_id filter on 'companies' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 41 | Missing explicit tenant_id filter on 'placement_drives' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/Placement/GlobalSearch.jsx` | 43 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/User/ClarificationModal.js` | 35 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/User/ClarificationModal.js` | 45 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/components/shared/ConnectionCTA.jsx` | 15-86 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/contexts/AuthContext.js` | 187-1030 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useConnections.js` | 70 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useConnectionsPanel.js` | 37 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useConnectionsPanel.js` | 99 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/hooks/useDmRealtime.js` | 22-23 | References deprecated/legacy table 'dm_messages' | — | Migrate to canonical V2 table 'messages'. | Open |
| P1 | `apps/web/src/hooks/useEventData.js` | 104 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useGlobalBadges.js` | 38 | References deprecated/legacy table 'dm_messages' | — | Migrate to canonical V2 table 'messages'. | Open |
| P1 | `apps/web/src/hooks/useHealthCheck.js` | 10 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useOpenJobs.js` | 12 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/useProfileById.js` | 10 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/usePublicEvents.js` | 20 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/usePublicJobs.js` | 17 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/usePublicStats.js` | 17 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/hooks/usePublicStats.js` | 21 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/lib/hydrateIdentity.ts` | 30 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 130 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminAlumniGivingPage.js` | 131 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminGroupsPage.jsx` | 96 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminWorklistPage.jsx` | 83 | Missing explicit tenant_id filter on 'notification_digest_queue' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminWorklistPage.jsx` | 99-122 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminWorklistPage.jsx` | 100-302 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminWorklistPage.jsx` | 101-310 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/AdminWorklistPage.jsx` | 146-326 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 131-267 | Missing explicit tenant_id filter on 'notification_preferences' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 164-635 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/pages/Settings/NotificationSettings.jsx` | 766 | Missing explicit tenant_id filter on 'notification_provider_configs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/services/avatar.js` | 32-88 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/services/profile.js` | 52-93 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/services/templateService.js` | 138 | Missing explicit tenant_id filter on 'profile_field_templates' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/shared/utils/saveEventImage.js` | 38 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/changeUserRole.js` | 41 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/connections.js` | 240 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/utils/moderationApi.js` | 32 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 718-1439 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 770-788 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 797-815 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 918-984 | References deprecated/legacy table 'dm_messages' | — | Migrate to canonical V2 table 'messages'. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 919-951 | References deprecated/legacy table 'dm_threads' | — | Migrate to canonical V2 table 'conversations'. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 951 | Missing explicit tenant_id filter on 'dm_threads' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `apps/web/src/utils/supabase.js` | 1063-1549 | Missing explicit tenant_id filter on 'groups' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/_shared/userStatus.ts` | 26 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/admin-invite-user/index.ts` | 39 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/admin-narrative/index.ts` | 75-153 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/admin-narrative/index.ts` | 147 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/admin-narrative/index.ts` | 150 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/ai-job-post-assistant/index.ts` | 53 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/check-job-fit/index.ts` | 112 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/check-job-fit/index.ts` | 117 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/configure-smtp/index.ts` | 40 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/email-webhook/index.ts` | 137 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/email-worker/index.ts` | 399 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/find-mentor-match/index.ts` | 72-211 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/founder-roleplay-swap/index.ts` | 83-238 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/google-calendar-integration/index.ts` | 245 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/graduation-transition-agent/index.ts` | 87-194 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/import-processor/index.ts` | 187 | Missing explicit tenant_id filter on 'csv_import_history' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/import-processor/index.ts` | 215 | Missing explicit tenant_id filter on 'import_batches' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/import-processor/processor.ts` | 419-556 | Missing explicit tenant_id filter on 'import_batches' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/import-processor/processor.ts` | 435-562 | Missing explicit tenant_id filter on 'csv_import_history' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-event-broadcast/index.ts` | 69-112 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-event-broadcast/index.ts` | 86 | Missing explicit tenant_id filter on 'events' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-external-notification/index.ts` | 73-127 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-external-notification/index.ts` | 107 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-external-notification/index.ts` | 121 | Missing explicit tenant_id filter on 'notification_provider_configs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-external-notification/index.ts` | 192-267 | Missing explicit tenant_id filter on 'push_tokens' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-job-notification/index.ts` | 80 | Missing explicit tenant_id filter on 'jobs' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-job-notification/index.ts` | 86 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-mentorship-notification/index.ts` | 89 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-resend-email/index.ts` | 61 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-templated-email/index.ts` | 74 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-weekly-digest/index.ts` | 109 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-weekly-digest/index.ts` | 123 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-whatsapp-notification/index.ts` | 119 | Missing explicit tenant_id filter on 'profiles' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/send-whatsapp-notification/index.ts` | 133 | Missing explicit tenant_id filter on 'notification_preferences' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P1 | `supabase/functions/smart-digest-summary/index.ts` | 56 | Missing explicit tenant_id filter on 'notifications' | — | Add .eq('tenant_id', currentTenantId) or verify RLS tenant isolation. | Open |
| P2 | `apps/web/src/api/alumniGiving.js` | 182 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/api/groups.js` | 671 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/api/jobs.js` | 148 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/api/notifications.ts` | 269-324 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/api/placementApi.js` | 794-859 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/services/adminMentorship.js` | 43 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
| P2 | `apps/web/src/utils/activityLogger.js` | 3 | Direct auth.uid() usage | — | Use tenant-aware RLS helpers (current_tenant_id(), is_tenant_admin()) or membership checks. | Open |
