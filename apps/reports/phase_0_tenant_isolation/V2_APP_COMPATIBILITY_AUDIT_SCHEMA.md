# V2 App Compatibility Audit — Schema Inventory
**Source:** `postgres@127.0.0.1:54322` public schema.

- **Tables:** 109
- **Columns:** 988
- **Enums:** 18 types, 103 values
- **Functions:** 30
- **RLS policies:** 1040

## Tables
| # | Table |
|---|-------|
| 1 | `alumni_profiles` |
| 2 | `api_versions` |
| 3 | `audit_events` |
| 4 | `companies` |
| 5 | `company_team_members` |
| 6 | `consent_versions` |
| 7 | `conversation_members` |
| 8 | `conversation_participants` |
| 9 | `conversations` |
| 10 | `csv_import_history` |
| 11 | `degree_programs` |
| 12 | `degrees` |
| 13 | `departments` |
| 14 | `dm_messages` |
| 15 | `dm_participants` |
| 16 | `dm_threads` |
| 17 | `education_history` |
| 18 | `email_template_versions` |
| 19 | `email_templates` |
| 20 | `employer_pipeline_stages` |
| 21 | `event_attendees` |
| 22 | `event_feedback` |
| 23 | `event_groups` |
| 24 | `event_payment_records` |
| 25 | `event_payment_settings` |
| 26 | `event_rsvps` |
| 27 | `events` |
| 28 | `feature_catalog` |
| 29 | `feature_dependencies` |
| 30 | `feature_role_permissions` |
| 31 | `group_comments` |
| 32 | `group_documents` |
| 33 | `group_invitations` |
| 34 | `group_members` |
| 35 | `group_memberships` |
| 36 | `group_poll_options` |
| 37 | `group_poll_votes` |
| 38 | `group_polls` |
| 39 | `group_post_reactions` |
| 40 | `group_posts` |
| 41 | `group_resources` |
| 42 | `groups` |
| 43 | `import_batch_rows` |
| 44 | `import_batches` |
| 45 | `job_alert_matches` |
| 46 | `job_alerts` |
| 47 | `job_applications` |
| 48 | `job_bookmarks` |
| 49 | `job_offer_responses` |
| 50 | `jobs` |
| 51 | `mentee_profiles` |
| 52 | `mentor_availability` |
| 53 | `mentor_calendar_auth` |
| 54 | `mentor_profiles` |
| 55 | `mentorship_appointments` |
| 56 | `mentorship_feedback` |
| 57 | `mentorship_goals` |
| 58 | `mentorship_messages` |
| 59 | `mentorship_plans` |
| 60 | `mentorship_programs` |
| 61 | `mentorship_progress` |
| 62 | `mentorship_relationships` |
| 63 | `mentorship_requests` |
| 64 | `mentorship_session_feedback` |
| 65 | `mentorship_sessions` |
| 66 | `mentorships` |
| 67 | `messages` |
| 68 | `module_catalog` |
| 69 | `module_templates` |
| 70 | `networking_group_members` |
| 71 | `networking_groups` |
| 72 | `notification_delivery_log` |
| 73 | `notification_digest_queue` |
| 74 | `notification_digests` |
| 75 | `notification_events` |
| 76 | `notification_preferences` |
| 77 | `notification_provider_configs` |
| 78 | `notifications` |
| 79 | `offer_letters` |
| 80 | `package_features` |
| 81 | `packages` |
| 82 | `placement_drives` |
| 83 | `placement_eligibility_overrides` |
| 84 | `placement_eligibility_rules` |
| 85 | `platform_memberships` |
| 86 | `profile_achievements` |
| 87 | `profile_approval_workflow` |
| 88 | `profile_bookmarks` |
| 89 | `profile_degrees` |
| 90 | `profile_field_templates` |
| 91 | `profile_views` |
| 92 | `profiles` |
| 93 | `programs` |
| 94 | `push_tokens` |
| 95 | `resume_profiles` |
| 96 | `social_links` |
| 97 | `student_placement_profiles` |
| 98 | `sub_processors` |
| 99 | `support_access_sessions` |
| 100 | `support_ticket_messages` |
| 101 | `support_tickets` |
| 102 | `template_approvals` |
| 103 | `template_pack_items` |
| 104 | `template_packs` |
| 105 | `tenant_customizations` |
| 106 | `tenant_memberships` |
| 107 | `tenant_module_entitlements` |
| 108 | `tenants` |
| 109 | `user_resumes` |

## Functions
| Function | Arguments |
|----------|-----------|
| `_event_tenant_id` | p_event_id uuid |
| `_is_group_member` | p_group_id uuid |
| `_is_networking_group_member` | p_networking_group_id uuid |
| `_profile_tenant_id` | p_profile_id uuid |
| `current_tenant_id` |  |
| `fc_has_active_support_access` | p_tenant_id uuid, p_required_sensitivity text DEFAULT 'metadata'::text, p_user_id uuid DEFAULT uid() |
| `fc_is_conversation_admin` | p_conversation_id uuid |
| `fc_is_conversation_participant` | p_conversation_id uuid |
| `fc_is_dm_participant` | p_dm_thread_id uuid |
| `fc_is_mentee_profile_owner` | p_profile_id uuid |
| `fc_is_mentor_profile_owner` | p_profile_id uuid |
| `fc_is_mentorship_participant` | p_mentorship_id uuid |
| `fc_is_placement_staff` | p_tenant_id uuid |
| `fc_is_relationship_participant` | p_relationship_id uuid |
| `fc_is_tenant_member` | p_tenant_id uuid, p_user_id uuid DEFAULT uid() |
| `fc_mentorship_request_user` | p_request_id uuid |
| `fc_support_can_read_messages` | p_tenant_id uuid |
| `fc_support_sensitivity_permits` | p_required text, p_granted text |
| `fc_tenant_module_enabled` | p_tenant_id uuid, p_module_key text |
| `fc_tenant_visible` | p_tenant_id uuid |
| `get_table_columns` | p_table_name text |
| `is_admin_like` | p_user_id uuid DEFAULT uid() |
| `is_platform_admin` | p_user_id uuid DEFAULT uid() |
| `is_platform_owner` | p_user_id uuid DEFAULT uid() |
| `is_tenant_admin` | p_tenant_id uuid DEFAULT current_tenant_id() |
| `postgres_fdw_disconnect` | text |
| `postgres_fdw_disconnect_all` |  |
| `postgres_fdw_get_connections` | OUT server_name text, OUT valid boolean |
| `postgres_fdw_handler` |  |
| `postgres_fdw_validator` | text[], oid |

## Enums
| Enum | Values |
|------|--------|
| `application_status_enum` | new, screening, interview, offered, hired, rejected, withdrawn |
| `audit_scope_type_enum` | platform, tenant, support_session, system |
| `digest_frequency_enum` | immediate, hourly, daily, weekly |
| `import_status_enum` | pending, validating, processing, completed, failed, cancelled, dry_run, preview, rolled_back, inserted, updated, skipped, duplicate, error |
| `job_status_enum` | draft, published, closed, archived |
| `mentorship_request_status_enum` | pending, accepted, rejected, cancelled |
| `mentorship_status_enum` | pending, active, paused, completed, cancelled |
| `notification_channel_enum` | in_app, email, sms, push |
| `notification_event_severity_enum` | info, warning, error, critical |
| `notification_status_enum` | pending, queued, sent, delivered, read, failed, cancelled |
| `offer_status_enum` | draft, sent, accepted, declined, expired |
| `placement_drive_status_enum` | draft, active, closed, archived |
| `platform_role_enum` | platform_owner, platform_admin, implementation_admin, support_admin, billing_admin, auditor |
| `support_session_status_enum` | requested, approved, denied, active, expired, revoked |
| `support_ticket_priority_enum` | low, medium, high, critical |
| `support_ticket_status_enum` | open, pending, resolved, closed |
| `tenant_role_enum` | tenant_owner, tenant_admin, placement_admin, placement_officer, alumni_admin, content_moderator, employer, mentor, alumni, student, member |
| `tenant_status_enum` | discovery, implementation, active, suspended, retirement_pending, retired |

## RLS Policies
| Schema | Table | Policy | Permissive | Roles | Cmd | Using | With Check |
|--------|-------|--------|------------|-------|-----|-------|------------|
| public | alumni_profiles | alumni_profiles_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR ((is_public = true) AND fc_tenant_visible(_profile_tenant_id(profile_id))) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | alumni_profiles | alumni_profiles_write | PERMISSIVE | {authenticated} | ALL | (fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) | (fc_tenant_module_enabled(tenant_id, 'alumni_directory'::text) AND ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |
| public | api_versions | api_versions_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | api_versions | api_versions_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | audit_events | audit_events_insert_own_tenant | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id = current_tenant_id()) AND (actor_id = ( SELECT uid() AS uid))) |
| public | audit_events | audit_events_select_own_actor | PERMISSIVE | {authenticated} | SELECT | ((actor_id = ( SELECT uid() AS uid)) AND ((tenant_id IS NULL) OR fc_tenant_visible(tenant_id))) |  |
| public | audit_events | audit_events_tenant_admin_select | PERMISSIVE | {authenticated} | SELECT | (((scope_type = 'tenant'::audit_scope_type_enum) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR is_platform_admin()) |  |
| public | audit_events | audit_events_tenant_baseline | RESTRICTIVE | {authenticated} | ALL | ((tenant_id IS NULL) OR fc_tenant_visible(tenant_id) OR is_platform_admin()) | ((tenant_id IS NULL) OR fc_tenant_visible(tenant_id) OR is_platform_admin()) |
| public | companies | companies_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | companies | companies_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | companies | companies_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR fc_is_placement_staff(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text) OR (EXISTS ( SELECT 1 |  |
| FROM company_team_members ctm |  |  |  |  |  |  |  |
| WHERE ((ctm.company_id = companies.id) AND (ctm.user_id = ( SELECT uid() AS uid)) AND (ctm.is_active = true)))))) |  |  |  |  |  |  |  |
| public | companies | companies_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | company_team_members | company_team_members_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = current_tenant_id()) AND fc_is_placement_staff(c.tenant_id)))) |  |  |  |  |  |  |  |
| public | company_team_members | company_team_members_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = current_tenant_id()) AND fc_is_placement_staff(c.tenant_id)))) |  |  |  |  |  |  |  |
| public | company_team_members | company_team_members_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = company_team_members.company_id) AND fc_tenant_visible(c.tenant_id)))) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT c.tenant_id |  |  |  |  |  |  |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE (c.id = company_team_members.company_id))) OR fc_has_active_support_access(( SELECT c.tenant_id |  |  |  |  |  |  |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE (c.id = company_team_members.company_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | company_team_members | company_team_members_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = current_tenant_id()) AND fc_is_placement_staff(c.tenant_id)))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = company_team_members.company_id) AND (c.tenant_id = current_tenant_id()) AND fc_is_placement_staff(c.tenant_id)))) |  |  |  |  |  |  |  |
| public | consent_versions | consent_versions_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | consent_versions | consent_versions_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | conversation_members | conversation_members_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = current_tenant_id()) AND ((c.created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id))))) |  |  |  |  |  |  |  |
| public | conversation_members | conversation_members_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = current_tenant_id()) AND ((c.created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id))))) |  |  |  |  |  |  |  |
| public | conversation_members | conversation_members_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_members.conversation_id) AND fc_tenant_visible(c.tenant_id) AND ((c.is_public = true) OR fc_is_conversation_participant(c.id) OR is_tenant_admin(c.tenant_id) OR fc_has_active_support_access(c.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | conversation_members | conversation_members_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_members.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id))))) |  |  |  |  |  |  |  |
| public | conversation_participants | conversation_participants_delete | PERMISSIVE | {authenticated} | DELETE | (((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND fc_tenant_visible(c.tenant_id))))) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id)))))) |  |  |  |  |  |  |  |
| public | conversation_participants | conversation_participants_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = current_tenant_id()) AND ((c.created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id))))) |  |  |  |  |  |  |  |
| public | conversation_participants | conversation_participants_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND fc_tenant_visible(c.tenant_id) AND ((c.is_public = true) OR fc_is_conversation_participant(c.id) OR is_tenant_admin(c.tenant_id) OR fc_has_active_support_access(c.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | conversation_participants | conversation_participants_update | PERMISSIVE | {authenticated} | UPDATE | (((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND fc_tenant_visible(c.tenant_id))))) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id)))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = conversation_participants.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id) OR (conversation_participants.user_id = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | conversations | conversations_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = current_tenant_id()) AND ((created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(id) OR is_tenant_admin(tenant_id))) |  |
| public | conversations | conversations_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = current_tenant_id()) AND (created_by = ( SELECT uid() AS uid))) |
| public | conversations | conversations_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND fc_tenant_visible(tenant_id) AND ((is_public = true) OR fc_is_conversation_participant(id) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | conversations | conversations_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = current_tenant_id()) AND ((created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(id) OR is_tenant_admin(tenant_id))) | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = current_tenant_id()) AND ((created_by = ( SELECT uid() AS uid)) OR fc_is_conversation_admin(id) OR is_tenant_admin(tenant_id))) |
| public | csv_import_history | csv_import_history_insert_own | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (user_id = ( SELECT uid() AS uid)) AND (tenant_id = current_tenant_id())) |
| public | csv_import_history | csv_import_history_select_own_or_admin | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND ((user_id = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | degree_programs | degree_programs_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_active = true) AND (EXISTS ( SELECT 1 |  |
| FROM degrees d |  |  |  |  |  |  |  |
| WHERE ((d.id = degree_programs.degree_id) AND (d.is_active = true))))) |  |  |  |  |  |  |  |
| public | degree_programs | degree_programs_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | degrees | degrees_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | degrees | degrees_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | departments | departments_select_tenant | PERMISSIVE | {authenticated} | SELECT | fc_tenant_visible(tenant_id) |  |
| public | departments | departments_write_admin | PERMISSIVE | {authenticated} | ALL | is_tenant_admin(tenant_id) | is_tenant_admin(tenant_id) |
| public | dm_messages | dm_messages_delete | PERMISSIVE | {authenticated} | DELETE | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_dm_participant(dm_thread_id)) |  |
| public | dm_messages | dm_messages_insert | PERMISSIVE | {authenticated} | INSERT |  | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_dm_participant(dm_thread_id)) |
| public | dm_messages | dm_messages_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM dm_threads dt |  |  |  |  |  |  |  |
| WHERE ((dt.id = dm_messages.dm_thread_id) AND (fc_is_dm_participant(dt.id) OR (fc_support_can_read_messages(dt.tenant_id) AND (is_tenant_admin(dt.tenant_id) OR fc_has_active_support_access(dt.tenant_id, 'metadata'::text))))))) |  |  |  |  |  |  |  |
| public | dm_messages | dm_messages_update | PERMISSIVE | {authenticated} | UPDATE | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_dm_participant(dm_thread_id)) | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_dm_participant(dm_thread_id)) |
| public | dm_participants | dm_participants_delete | PERMISSIVE | {authenticated} | DELETE | ((user_id = ( SELECT uid() AS uid)) OR (EXISTS ( SELECT 1 |  |
| FROM dm_threads dt |  |  |  |  |  |  |  |
| WHERE ((dt.id = dm_participants.dm_thread_id) AND (dt.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | dm_participants | dm_participants_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM dm_threads dt |  |  |  |  |  |  |  |
| WHERE ((dt.id = dm_participants.dm_thread_id) AND (dt.tenant_id = current_tenant_id()) AND (dt.created_by = ( SELECT uid() AS uid))))) |  |  |  |  |  |  |  |
| public | dm_participants | dm_participants_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM dm_threads dt |  |  |  |  |  |  |  |
| WHERE ((dt.id = dm_participants.dm_thread_id) AND (fc_is_dm_participant(dt.id) OR (fc_support_can_read_messages(dt.tenant_id) AND (is_tenant_admin(dt.tenant_id) OR fc_has_active_support_access(dt.tenant_id, 'metadata'::text))))))) |  |  |  |  |  |  |  |
| public | dm_threads | dm_threads_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (fc_is_dm_participant(id) OR (fc_support_can_read_messages(tenant_id) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))))) |  |
| public | dm_threads | dm_threads_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (tenant_id = current_tenant_id()) AND (created_by = ( SELECT uid() AS uid))) |
| public | dm_threads | dm_threads_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (fc_is_dm_participant(id) OR (fc_support_can_read_messages(tenant_id) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))))) |  |
| public | dm_threads | dm_threads_tenant_insert | PERMISSIVE | {authenticated} | INSERT |  | (tenant_id = current_tenant_id()) |
| public | dm_threads | dm_threads_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (fc_is_dm_participant(id) OR (fc_support_can_read_messages(tenant_id) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))))) | (fc_tenant_module_enabled(tenant_id, 'messaging'::text) AND (fc_is_dm_participant(id) OR (fc_support_can_read_messages(tenant_id) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))))) |
| public | education_history | education_history_select | PERMISSIVE | {authenticated} | SELECT | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(profile_id)))) |  |
| public | education_history | education_history_write | PERMISSIVE | {authenticated} | ALL | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) |
| public | email_template_versions | email_template_versions_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_active = true) AND (EXISTS ( SELECT 1 |  |
| FROM email_templates et |  |  |  |  |  |  |  |
| WHERE ((et.id = email_template_versions.email_template_id) AND (et.is_active = true))))) |  |  |  |  |  |  |  |
| public | email_template_versions | email_template_versions_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | email_templates | email_templates_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | email_templates | email_templates_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | employer_pipeline_stages | employer_pipeline_stages_delete | PERMISSIVE | {authenticated} | DELETE | ((tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | employer_pipeline_stages | employer_pipeline_stages_insert | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | employer_pipeline_stages | employer_pipeline_stages_select | PERMISSIVE | {authenticated} | SELECT | fc_tenant_visible(tenant_id) |  |
| public | employer_pipeline_stages | employer_pipeline_stages_update | PERMISSIVE | {authenticated} | UPDATE | ((tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) | ((tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | event_attendees | event_attendees_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'metadata'::text) OR fc_tenant_visible(_event_tenant_id(event_id))) |  |
| public | event_attendees | event_attendees_write | PERMISSIVE | {authenticated} | ALL | (is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_attendees.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) | (is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_attendees.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | event_feedback | event_feedback_delete | PERMISSIVE | {authenticated} | DELETE | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |  |
| public | event_feedback | event_feedback_insert | PERMISSIVE | {authenticated} | INSERT |  | (((user_id = ( SELECT uid() AS uid)) AND fc_tenant_visible(_event_tenant_id(event_id))) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |
| public | event_feedback | event_feedback_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'metadata'::text) OR ((is_public = true) AND fc_tenant_visible(_event_tenant_id(event_id)))) |  |
| public | event_feedback | event_feedback_update | PERMISSIVE | {authenticated} | UPDATE | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |
| public | event_groups | event_groups_delete | PERMISSIVE | {authenticated} | DELETE | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | event_groups | event_groups_insert | PERMISSIVE | {authenticated} | INSERT |  | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1 |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | event_groups | event_groups_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_visible(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | event_groups | event_groups_update | PERMISSIVE | {authenticated} | UPDATE | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_groups.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | event_payment_records | event_payment_records_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'metadata'::text)) |  |
| public | event_payment_records | event_payment_records_write | PERMISSIVE | {authenticated} | ALL | (is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_payment_records.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) | (is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM events e |  |  |  |  |  |  |  |
| WHERE ((e.id = event_payment_records.event_id) AND (e.created_by = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | event_payment_settings | event_payment_settings_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_visible(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | event_payment_settings | event_payment_settings_write | PERMISSIVE | {authenticated} | ALL | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |
| public | event_rsvps | event_rsvps_delete | PERMISSIVE | {authenticated} | DELETE | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |  |
| public | event_rsvps | event_rsvps_insert | PERMISSIVE | {authenticated} | INSERT |  | (((user_id = ( SELECT uid() AS uid)) AND fc_tenant_visible(_event_tenant_id(event_id))) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |
| public | event_rsvps | event_rsvps_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'metadata'::text) OR fc_tenant_visible(_event_tenant_id(event_id))) |  |
| public | event_rsvps | event_rsvps_update | PERMISSIVE | {authenticated} | UPDATE | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_event_tenant_id(event_id)) OR fc_has_active_support_access(_event_tenant_id(event_id), 'sensitive'::text)) |
| public | events | events_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'events'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |  |
| public | events | events_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'events'::text) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |
| public | events | events_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'events'::text) AND (fc_has_active_support_access(tenant_id, 'metadata'::text) OR is_tenant_admin(tenant_id) OR (fc_tenant_visible(tenant_id) AND (visibility = ANY (ARRAY['public'::text, 'tenant'::text]))) OR (fc_tenant_visible(tenant_id) AND (visibility = 'private'::text) AND (created_by = ( SELECT uid() AS uid))))) |  |
| public | events | events_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'events'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) | (fc_tenant_module_enabled(tenant_id, 'events'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |
| public | feature_catalog | feature_catalog_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | feature_catalog | feature_catalog_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | feature_dependencies | feature_dependencies_select_active | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM feature_catalog f |  |  |  |  |  |  |  |
| WHERE ((f.id = feature_dependencies.parent_feature_id) AND (f.is_active = true)))) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM feature_catalog f |  |  |  |  |  |  |  |
| WHERE ((f.id = feature_dependencies.child_feature_id) AND (f.is_active = true))))) |  |  |  |  |  |  |  |
| public | feature_dependencies | feature_dependencies_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | feature_role_permissions | feature_role_permissions_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_allowed = true) AND (EXISTS ( SELECT 1 |  |
| FROM feature_catalog f |  |  |  |  |  |  |  |
| WHERE ((f.id = feature_role_permissions.feature_id) AND (f.is_active = true))))) |  |  |  |  |  |  |  |
| public | feature_role_permissions | feature_role_permissions_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | group_comments | group_comments_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_comments.post_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_comments | group_comments_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_comments.post_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((gp.author_id = ( SELECT uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id))))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_comments.post_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((gp.author_id = ( SELECT uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id))))))) |  |  |  |  |  |  |  |
| public | group_documents | group_documents_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_documents.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_documents | group_documents_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_documents.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_documents.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_invitations | group_invitations_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_invitations.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_invitations.invited_by = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | group_invitations | group_invitations_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_invitations.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_invitations.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_members | group_members_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_members.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | group_members | group_members_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_members.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_members.user_id = ( SELECT uid() AS uid)) AND (g.visibility = ANY (ARRAY['public'::text, 'tenant'::text]))))))) |  |  |  |  |  |  |  |
| public | group_members | group_members_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_members.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_members | group_members_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_members.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT uid() AS uid)))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_members.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (group_members.user_id = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | group_memberships | group_memberships_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_memberships.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_memberships | group_memberships_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_memberships.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_memberships | group_memberships_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_memberships.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | group_memberships | group_memberships_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_memberships.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_memberships.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_memberships.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_poll_options | group_poll_options_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM (group_polls gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_poll_options.poll_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_poll_options | group_poll_options_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM (group_polls gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_poll_options.poll_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (gp.author_id = ( SELECT uid() AS uid)))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM (group_polls gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_poll_options.poll_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR (gp.author_id = ( SELECT uid() AS uid)))))) |  |  |  |  |  |  |  |
| public | group_poll_votes | group_poll_votes_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT g.tenant_id |  |
| FROM ((group_poll_options gpo |  |  |  |  |  |  |  |
| JOIN group_polls gp ON ((gp.id = gpo.poll_id))) |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE (gpo.id = group_poll_votes.option_id))) OR fc_has_active_support_access(( SELECT g.tenant_id |  |  |  |  |  |  |  |
| FROM ((group_poll_options gpo |  |  |  |  |  |  |  |
| JOIN group_polls gp ON ((gp.id = gpo.poll_id))) |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE (gpo.id = group_poll_votes.option_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | group_poll_votes | group_poll_votes_write | PERMISSIVE | {authenticated} | ALL | (user_id = ( SELECT uid() AS uid)) | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM ((group_poll_options gpo |  |  |  |  |  |  |  |
| JOIN group_polls gp ON ((gp.id = gpo.poll_id))) |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gpo.id = group_poll_votes.option_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id)))))) |  |  |  |  |  |  |  |
| public | group_polls | group_polls_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_polls.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_polls | group_polls_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_polls.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_polls.author_id = ( SELECT uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id))))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_polls.group_id) AND fc_tenant_visible(g.tenant_id) AND (is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text) OR ((group_polls.author_id = ( SELECT uid() AS uid)) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id))))))) |  |  |  |  |  |  |  |
| public | group_post_reactions | group_post_reactions_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT g.tenant_id |  |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE (gp.id = group_post_reactions.post_id))) OR fc_has_active_support_access(( SELECT g.tenant_id |  |  |  |  |  |  |  |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE (gp.id = group_post_reactions.post_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | group_post_reactions | group_post_reactions_write | PERMISSIVE | {authenticated} | ALL | (user_id = ( SELECT uid() AS uid)) | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM (group_posts gp |  |  |  |  |  |  |  |
| JOIN groups g ON ((g.id = gp.group_id))) |  |  |  |  |  |  |  |
| WHERE ((gp.id = group_post_reactions.post_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id)))))) |  |  |  |  |  |  |  |
| public | group_posts | group_posts_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_posts.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_posts | group_posts_insert | PERMISSIVE | {authenticated} | INSERT |  | ((author_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_posts.group_id) AND fc_tenant_visible(g.tenant_id) AND (_is_group_member(g.id) OR is_tenant_admin(g.tenant_id) OR (g.visibility = ANY (ARRAY['public'::text, 'tenant'::text]))))))) |  |  |  |  |  |  |  |
| public | group_posts | group_posts_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_posts.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_posts | group_posts_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_posts.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_posts.group_id) AND fc_tenant_visible(g.tenant_id) AND ((group_posts.author_id = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | group_resources | group_resources_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_resources.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.visibility = ANY (ARRAY['public'::text, 'tenant'::text])) OR _is_group_member(g.id) OR is_tenant_admin(g.tenant_id))))) |  |  |  |  |  |  |  |
| public | group_resources | group_resources_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_resources.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM groups g |  |  |  |  |  |  |  |
| WHERE ((g.id = group_resources.group_id) AND fc_tenant_visible(g.tenant_id) AND ((g.created_by = ( SELECT uid() AS uid)) OR is_tenant_admin(g.tenant_id) OR fc_has_active_support_access(g.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | groups | groups_delete_tenant_admin | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND is_tenant_admin(tenant_id)) |  |
| public | groups | groups_insert_tenant_admin | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND is_tenant_admin(tenant_id)) |
| public | groups | groups_select_public_tenant | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (fc_has_active_support_access(tenant_id, 'metadata'::text) OR is_tenant_admin(tenant_id) OR ((visibility = ANY (ARRAY['public'::text, 'tenant'::text])) AND fc_tenant_visible(tenant_id)) OR ((visibility = 'private'::text) AND fc_tenant_visible(tenant_id) AND _is_group_member(id)))) |  |
| public | groups | groups_update_tenant_admin_or_creator | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)))) | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)))) |
| public | import_batch_rows | import_batch_rows_delete_parent_join | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM import_batches b |  |  |  |  |  |  |  |
| WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = current_tenant_id()) AND is_tenant_admin(b.tenant_id)))) |  |  |  |  |  |  |  |
| public | import_batch_rows | import_batch_rows_insert_parent_join | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM import_batches b |  |  |  |  |  |  |  |
| WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = current_tenant_id()) AND is_tenant_admin(b.tenant_id)))) |  |  |  |  |  |  |  |
| public | import_batch_rows | import_batch_rows_select_parent_join | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM import_batches b |  |  |  |  |  |  |  |
| WHERE ((b.id = import_batch_rows.import_batch_id) AND fc_tenant_visible(b.tenant_id)))) |  |  |  |  |  |  |  |
| public | import_batch_rows | import_batch_rows_update_parent_join | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM import_batches b |  |  |  |  |  |  |  |
| WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = current_tenant_id()) AND is_tenant_admin(b.tenant_id)))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM import_batches b |  |  |  |  |  |  |  |
| WHERE ((b.id = import_batch_rows.import_batch_id) AND (b.tenant_id = current_tenant_id()) AND is_tenant_admin(b.tenant_id)))) |  |  |  |  |  |  |  |
| public | import_batches | import_batches_delete_admin | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |  |
| public | import_batches | import_batches_insert_admin | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | import_batches | import_batches_select_tenant | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND fc_tenant_visible(tenant_id)) |  |
| public | import_batches | import_batches_update_admin | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'imports'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | job_alert_matches | job_alert_matches_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM (job_alerts ja |  |  |  |  |  |  |  |
| JOIN student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = job_alert_matches.job_alert_id) AND (sp.tenant_id = current_tenant_id()) AND fc_is_placement_staff(sp.tenant_id)))) |  |  |  |  |  |  |  |
| public | job_alert_matches | job_alert_matches_insert | PERMISSIVE | {authenticated} | INSERT |  | ((EXISTS ( SELECT 1 |
| FROM (job_alerts ja |  |  |  |  |  |  |  |
| JOIN student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = job_alert_matches.job_alert_id) AND (sp.tenant_id = current_tenant_id()) AND fc_is_placement_staff(sp.tenant_id)))) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_alert_matches.job_id) AND (j.tenant_id = current_tenant_id()))))) |  |  |  |  |  |  |  |
| public | job_alert_matches | job_alert_matches_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM (job_alerts ja |  |  |  |  |  |  |  |
| JOIN student_placement_profiles sp ON ((sp.id = ja.student_placement_profile_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = job_alert_matches.job_alert_id) AND fc_tenant_visible(sp.tenant_id) AND ((sp.user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(sp.tenant_id) OR fc_has_active_support_access(sp.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | job_alerts | job_alerts_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(( SELECT sp.tenant_id |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = current_tenant_id()) AND ((sp.user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(sp.tenant_id)))))) |  |  |  |  |  |  |  |
| public | job_alerts | job_alerts_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(( SELECT sp.tenant_id |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND ((EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = current_tenant_id()) AND (sp.user_id = ( SELECT uid() AS uid))))) OR fc_is_placement_staff(current_tenant_id()))) |  |  |  |  |  |  |  |
| public | job_alerts | job_alerts_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(( SELECT sp.tenant_id |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = job_alerts.student_placement_profile_id) AND fc_tenant_visible(sp.tenant_id)))) AND ((( SELECT uid() AS uid) = ( SELECT sp.user_id |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id))) OR fc_is_placement_staff(( SELECT sp.tenant_id |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id))) OR fc_has_active_support_access(( SELECT sp.tenant_id |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | job_alerts | job_alerts_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(( SELECT sp.tenant_id |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = current_tenant_id()) AND ((sp.user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(sp.tenant_id)))))) | (fc_tenant_module_enabled(( SELECT sp.tenant_id |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = job_alerts.student_placement_profile_id)), 'jobs'::text) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = job_alerts.student_placement_profile_id) AND (sp.tenant_id = current_tenant_id()) AND ((sp.user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(sp.tenant_id)))))) |  |  |  |  |  |  |  |
| public | job_applications | job_applications_delete | PERMISSIVE | {authenticated} | DELETE | ((EXISTS ( SELECT 1 |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = current_tenant_id())))) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id))))) |  |  |  |  |  |  |  |
| public | job_applications | job_applications_insert | PERMISSIVE | {authenticated} | INSERT |  | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = current_tenant_id()) AND (j.status = 'published'::text)))) AND ((current_stage_id IS NULL) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM employer_pipeline_stages eps |  |  |  |  |  |  |  |
| WHERE ((eps.id = job_applications.current_stage_id) AND (eps.tenant_id = ( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id)))))))) |  |  |  |  |  |  |  |
| public | job_applications | job_applications_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_applications.job_id) AND fc_tenant_visible(j.tenant_id)))) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id))) OR fc_has_active_support_access(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | job_applications | job_applications_update | PERMISSIVE | {authenticated} | UPDATE | ((EXISTS ( SELECT 1 |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = current_tenant_id())))) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id))))) | ((EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_applications.job_id) AND (j.tenant_id = current_tenant_id())))) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id)))) AND ((current_stage_id IS NULL) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM employer_pipeline_stages eps |  |  |  |  |  |  |  |
| WHERE ((eps.id = job_applications.current_stage_id) AND (eps.tenant_id = ( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE (j.id = job_applications.job_id)))))))) |  |  |  |  |  |  |  |
| public | job_bookmarks | job_bookmarks_delete | PERMISSIVE | {authenticated} | DELETE | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_bookmarks.job_id) AND (j.tenant_id = current_tenant_id()))))) |  |  |  |  |  |  |  |
| public | job_bookmarks | job_bookmarks_insert | PERMISSIVE | {authenticated} | INSERT |  | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_bookmarks.job_id) AND (j.tenant_id = current_tenant_id()))))) |  |  |  |  |  |  |  |
| public | job_bookmarks | job_bookmarks_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |  |
| FROM jobs j |  |  |  |  |  |  |  |
| WHERE ((j.id = job_bookmarks.job_id) AND fc_tenant_visible(j.tenant_id))))) |  |  |  |  |  |  |  |
| public | job_offer_responses | job_offer_responses_delete | PERMISSIVE | {authenticated} | DELETE | ((responded_by = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = current_tenant_id()))))) |  |  |  |  |  |  |  |
| public | job_offer_responses | job_offer_responses_insert | PERMISSIVE | {authenticated} | INSERT |  | ((responded_by = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = current_tenant_id()) AND (ol.status = 'sent'::text))))) |  |  |  |  |  |  |  |
| public | job_offer_responses | job_offer_responses_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ol.id = job_offer_responses.offer_letter_id) AND fc_tenant_visible(j.tenant_id)))) AND ((( SELECT uid() AS uid) IN ( SELECT ja.user_id |  |  |  |  |  |  |  |
| FROM (offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| WHERE (ol.id = job_offer_responses.offer_letter_id))) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ol.id = job_offer_responses.offer_letter_id))) OR fc_has_active_support_access(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ol.id = job_offer_responses.offer_letter_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | job_offer_responses | job_offer_responses_update | PERMISSIVE | {authenticated} | UPDATE | ((EXISTS ( SELECT 1 |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = current_tenant_id())))) AND ((responded_by = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ol.id = job_offer_responses.offer_letter_id))))) | ((EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ol.id = job_offer_responses.offer_letter_id) AND (j.tenant_id = current_tenant_id())))) AND ((responded_by = ( SELECT uid() AS uid)) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM ((offer_letters ol |  |  |  |  |  |  |  |
| JOIN job_applications ja ON ((ja.id = ol.job_application_id))) |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ol.id = job_offer_responses.offer_letter_id))))) |  |  |  |  |  |  |  |
| public | jobs | jobs_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | jobs | jobs_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1 |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = jobs.company_id) AND (c.tenant_id = jobs.tenant_id))))) AND ((placement_drive_id IS NULL) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM placement_drives pd |  |  |  |  |  |  |  |
| WHERE ((pd.id = jobs.placement_drive_id) AND (pd.tenant_id = jobs.tenant_id)))))) |  |  |  |  |  |  |  |
| public | jobs | jobs_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND fc_tenant_visible(tenant_id) AND ((status = 'published'::text) OR fc_is_placement_staff(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text) OR (EXISTS ( SELECT 1 |  |
| FROM company_team_members ctm |  |  |  |  |  |  |  |
| WHERE ((ctm.company_id = jobs.company_id) AND (ctm.user_id = ( SELECT uid() AS uid)) AND (ctm.is_active = true)))))) |  |  |  |  |  |  |  |
| public | jobs | jobs_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id) AND ((company_id IS NULL) OR (EXISTS ( SELECT 1 |
| FROM companies c |  |  |  |  |  |  |  |
| WHERE ((c.id = jobs.company_id) AND (c.tenant_id = jobs.tenant_id))))) AND ((placement_drive_id IS NULL) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM placement_drives pd |  |  |  |  |  |  |  |
| WHERE ((pd.id = jobs.placement_drive_id) AND (pd.tenant_id = jobs.tenant_id)))))) |  |  |  |  |  |  |  |
| public | mentee_profiles | mentee_profiles_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |  |
| public | mentee_profiles | mentee_profiles_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |
| public | mentee_profiles | mentee_profiles_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND fc_tenant_visible(tenant_id)) |  |
| public | mentee_profiles | mentee_profiles_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |
| public | mentor_availability | mentor_availability_delete | PERMISSIVE | {authenticated} | DELETE | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_availability | mentor_availability_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_availability | mentor_availability_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentor_availability | mentor_availability_update | PERMISSIVE | {authenticated} | UPDATE | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id)))) | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_availability.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_calendar_auth | mentor_calendar_auth_delete | PERMISSIVE | {authenticated} | DELETE | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_calendar_auth | mentor_calendar_auth_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_calendar_auth | mentor_calendar_auth_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentor_calendar_auth | mentor_calendar_auth_update | PERMISSIVE | {authenticated} | UPDATE | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)))) | (fc_is_mentor_profile_owner(mentor_profile_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM mentor_profiles mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentor_calendar_auth.mentor_profile_id)))) |  |  |  |  |  |  |  |
| public | mentor_profiles | mentor_profiles_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |  |
| public | mentor_profiles | mentor_profiles_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |
| public | mentor_profiles | mentor_profiles_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND fc_tenant_visible(tenant_id)) |  |
| public | mentor_profiles | mentor_profiles_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id))) |
| public | mentorship_appointments | mentorship_appointments_delete | PERMISSIVE | {authenticated} | DELETE | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_appointments | mentorship_appointments_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_appointments | mentorship_appointments_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentorship_appointments | mentorship_appointments_update | PERMISSIVE | {authenticated} | UPDATE | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id)))) | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_appointments.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_feedback | mentorship_feedback_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND ((from_user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_feedback | mentorship_feedback_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(( SELECT mp.tenant_id |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND (from_user_id = ( SELECT uid() AS uid)) AND fc_is_relationship_participant(relationship_id)) |  |  |  |  |  |  |  |
| public | mentorship_feedback | mentorship_feedback_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR (from_user_id = ( SELECT uid() AS uid)) OR (to_user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_feedback.relationship_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorship_goals | mentorship_goals_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_goals | mentorship_goals_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(( SELECT mp.tenant_id |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_goals | mentorship_goals_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorship_goals | mentorship_goals_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id))))) | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_goals.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_messages | mentorship_messages_delete | PERMISSIVE | {authenticated} | DELETE | ((sender_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_messages.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_messages | mentorship_messages_insert | PERMISSIVE | {authenticated} | INSERT |  | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_relationship_participant(relationship_id)) |
| public | mentorship_messages | mentorship_messages_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_messages.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_messages.relationship_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentorship_messages | mentorship_messages_update | PERMISSIVE | {authenticated} | UPDATE | (sender_id = ( SELECT uid() AS uid)) | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_relationship_participant(relationship_id)) |
| public | mentorship_plans | mentorship_plans_delete | PERMISSIVE | {authenticated} | DELETE | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_plans | mentorship_plans_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_plans | mentorship_plans_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentorship_plans | mentorship_plans_update | PERMISSIVE | {authenticated} | UPDATE | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id)))) | (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_plans.relationship_id)))) |  |  |  |  |  |  |  |
| public | mentorship_programs | mentorship_programs_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |  |
| public | mentorship_programs | mentorship_programs_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | mentorship_programs | mentorship_programs_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | mentorship_programs | mentorship_programs_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | mentorship_progress | mentorship_progress_delete | PERMISSIVE | {authenticated} | DELETE | (fc_is_relationship_participant(( SELECT g.relationship_id |  |
| FROM mentorship_goals g |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id)))) |  |  |  |  |  |  |  |
| public | mentorship_progress | mentorship_progress_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_is_relationship_participant(( SELECT g.relationship_id |
| FROM mentorship_goals g |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id)))) |  |  |  |  |  |  |  |
| public | mentorship_progress | mentorship_progress_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_relationship_participant(( SELECT g.relationship_id |  |
| FROM mentorship_goals g |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentorship_progress | mentorship_progress_update | PERMISSIVE | {authenticated} | UPDATE | (fc_is_relationship_participant(( SELECT g.relationship_id |  |
| FROM mentorship_goals g |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id)))) | (fc_is_relationship_participant(( SELECT g.relationship_id |  |  |  |  |  |  |
| FROM mentorship_goals g |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_goals g ON ((g.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (g.id = mentorship_progress.goal_id)))) |  |  |  |  |  |  |  |
| public | mentorship_relationships | mentorship_relationships_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_relationships | mentorship_relationships_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(( SELECT mp.tenant_id |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (fc_is_mentorship_participant(mentorship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_relationships | mentorship_relationships_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorship_relationships | mentorship_relationships_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id))))) | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| WHERE (m.id = mentorship_relationships.mentorship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_requests | mentorship_requests_delete | PERMISSIVE | {authenticated} | DELETE | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (fc_mentorship_request_user(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorship_requests.mentorship_program_id))))) |  |  |  |  |  |  |  |
| public | mentorship_requests | mentorship_requests_insert | PERMISSIVE | {authenticated} | INSERT |  | ((requester_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = current_tenant_id()) AND (mp.status = 'active'::text))))) |  |  |  |  |  |  |  |
| public | mentorship_requests | mentorship_requests_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND fc_tenant_visible(mp.tenant_id)))) AND (fc_mentorship_request_user(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorship_requests.mentorship_program_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorship_requests.mentorship_program_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorship_requests | mentorship_requests_update | PERMISSIVE | {authenticated} | UPDATE | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (fc_mentorship_request_user(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorship_requests.mentorship_program_id))))) | ((EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorship_requests.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (fc_mentorship_request_user(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorship_requests.mentorship_program_id))))) |  |  |  |  |  |  |  |
| public | mentorship_session_feedback | mentorship_session_feedback_delete | PERMISSIVE | {authenticated} | DELETE | ((from_user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(( SELECT mp.tenant_id |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_sessions s ON ((s.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (s.id = mentorship_session_feedback.session_id)))) |  |  |  |  |  |  |  |
| public | mentorship_session_feedback | mentorship_session_feedback_insert | PERMISSIVE | {authenticated} | INSERT |  | ((from_user_id = ( SELECT uid() AS uid)) AND fc_is_relationship_participant(( SELECT s.relationship_id |
| FROM mentorship_sessions s |  |  |  |  |  |  |  |
| WHERE (s.id = mentorship_session_feedback.session_id)))) |  |  |  |  |  |  |  |
| public | mentorship_session_feedback | mentorship_session_feedback_select | PERMISSIVE | {authenticated} | SELECT | (fc_is_relationship_participant(( SELECT s.relationship_id |  |
| FROM mentorship_sessions s |  |  |  |  |  |  |  |
| WHERE (s.id = mentorship_session_feedback.session_id))) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_sessions s ON ((s.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (s.id = mentorship_session_feedback.session_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM (((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_sessions s ON ((s.relationship_id = mr.id))) |  |  |  |  |  |  |  |
| WHERE (s.id = mentorship_session_feedback.session_id)), 'metadata'::text)) |  |  |  |  |  |  |  |
| public | mentorship_sessions | mentorship_sessions_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_sessions | mentorship_sessions_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(( SELECT mp.tenant_id |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorship_sessions | mentorship_sessions_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorship_sessions | mentorship_sessions_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id))))) | (fc_tenant_module_enabled(( SELECT mp.tenant_id |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id)), 'mentorship'::text) AND (fc_is_relationship_participant(relationship_id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM ((mentorship_programs mp |  |  |  |  |  |  |  |
| JOIN mentorships m ON ((m.mentorship_program_id = mp.id))) |  |  |  |  |  |  |  |
| JOIN mentorship_relationships mr ON ((mr.mentorship_id = m.id))) |  |  |  |  |  |  |  |
| WHERE (mr.id = mentorship_sessions.relationship_id))))) |  |  |  |  |  |  |  |
| public | mentorships | mentorships_delete | PERMISSIVE | {authenticated} | DELETE | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id))) OR fc_is_mentorship_participant(id))) |  |  |  |  |  |  |  |
| public | mentorships | mentorships_insert | PERMISSIVE | {authenticated} | INSERT |  | ((EXISTS ( SELECT 1 |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id))) OR (mentor_id = ( SELECT uid() AS uid)) OR (mentee_id = ( SELECT uid() AS uid)))) |  |  |  |  |  |  |  |
| public | mentorships | mentorships_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorships.mentorship_program_id) AND fc_tenant_visible(mp.tenant_id)))) AND (fc_is_mentorship_participant(id) OR is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id))) OR fc_has_active_support_access(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | mentorships | mentorships_update | PERMISSIVE | {authenticated} | UPDATE | ((EXISTS ( SELECT 1 |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id))) OR fc_is_mentorship_participant(id))) | ((EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE ((mp.id = mentorships.mentorship_program_id) AND (mp.tenant_id = current_tenant_id())))) AND (is_tenant_admin(( SELECT mp.tenant_id |  |  |  |  |  |  |  |
| FROM mentorship_programs mp |  |  |  |  |  |  |  |
| WHERE (mp.id = mentorships.mentorship_program_id))) OR fc_is_mentorship_participant(id))) |  |  |  |  |  |  |  |
| public | messages | messages_delete | PERMISSIVE | {authenticated} | DELETE | ((sender_id = ( SELECT uid() AS uid)) OR (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = messages.conversation_id) AND (c.tenant_id = current_tenant_id()) AND (fc_is_conversation_admin(c.id) OR is_tenant_admin(c.tenant_id)))))) |  |  |  |  |  |  |  |
| public | messages | messages_insert | PERMISSIVE | {authenticated} | INSERT |  | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_conversation_participant(conversation_id)) |
| public | messages | messages_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM conversations c |  |  |  |  |  |  |  |
| WHERE ((c.id = messages.conversation_id) AND fc_tenant_visible(c.tenant_id) AND (fc_is_conversation_participant(c.id) OR is_tenant_admin(c.tenant_id) OR fc_has_active_support_access(c.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | messages | messages_update | PERMISSIVE | {authenticated} | UPDATE | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_conversation_participant(conversation_id)) | ((sender_id = ( SELECT uid() AS uid)) AND fc_is_conversation_participant(conversation_id)) |
| public | module_catalog | module_catalog_read | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | module_templates | module_templates_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_active = true) AND (EXISTS ( SELECT 1 |  |
| FROM module_catalog mc |  |  |  |  |  |  |  |
| WHERE ((mc.module_key = module_templates.module_key) AND (mc.is_active = true))))) |  |  |  |  |  |  |  |
| public | module_templates | module_templates_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | networking_group_members | networking_group_members_select | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM networking_groups ng |  |  |  |  |  |  |  |
| WHERE ((ng.id = networking_group_members.networking_group_id) AND fc_tenant_visible(ng.tenant_id) AND ((networking_group_members.user_id = ( SELECT uid() AS uid)) OR _is_networking_group_member(ng.id) OR is_tenant_admin(ng.tenant_id) OR fc_has_active_support_access(ng.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | networking_group_members | networking_group_members_write | PERMISSIVE | {authenticated} | ALL | (EXISTS ( SELECT 1 |  |
| FROM networking_groups ng |  |  |  |  |  |  |  |
| WHERE ((ng.id = networking_group_members.networking_group_id) AND fc_tenant_visible(ng.tenant_id) AND ((networking_group_members.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(ng.tenant_id) OR fc_has_active_support_access(ng.tenant_id, 'sensitive'::text))))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM networking_groups ng |  |  |  |  |  |  |  |
| WHERE ((ng.id = networking_group_members.networking_group_id) AND fc_tenant_visible(ng.tenant_id) AND ((networking_group_members.user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(ng.tenant_id) OR fc_has_active_support_access(ng.tenant_id, 'sensitive'::text))))) |  |  |  |  |  |  |  |
| public | networking_groups | networking_groups_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |  |
| public | networking_groups | networking_groups_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |
| public | networking_groups | networking_groups_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (fc_has_active_support_access(tenant_id, 'metadata'::text) OR is_tenant_admin(tenant_id) OR ((visibility = ANY (ARRAY['public'::text, 'tenant'::text])) AND fc_tenant_visible(tenant_id)) OR ((visibility = 'private'::text) AND fc_tenant_visible(tenant_id) AND _is_networking_group_member(id)))) |  |
| public | networking_groups | networking_groups_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR (created_by = ( SELECT uid() AS uid)) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) | (fc_tenant_module_enabled(tenant_id, 'groups'::text) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR (created_by = ( SELECT uid() AS uid)))) |
| public | notification_delivery_log | notification_delivery_log_insert_join | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM notifications n |  |  |  |  |  |  |  |
| WHERE ((n.id = notification_delivery_log.notification_id) AND (n.tenant_id = current_tenant_id()) AND is_tenant_admin(n.tenant_id)))) |  |  |  |  |  |  |  |
| public | notification_delivery_log | notification_delivery_log_select_join | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM notifications n |  |  |  |  |  |  |  |
| WHERE ((n.id = notification_delivery_log.notification_id) AND ((n.user_id = ( SELECT uid() AS uid)) OR ((n.tenant_id = current_tenant_id()) AND is_tenant_admin(n.tenant_id)) OR fc_has_active_support_access(n.tenant_id, 'metadata'::text))))) |  |  |  |  |  |  |  |
| public | notification_digest_queue | notification_digest_queue_insert_admin | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | notification_digest_queue | notification_digest_queue_select_user_or_admin | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND ((user_id = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | notification_digests | notification_digests_insert_admin | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | notification_digests | notification_digests_select_user_or_admin | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | notification_events | notification_events_insert_tenant_admin | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | notification_events | notification_events_select_tenant_admin | PERMISSIVE | {authenticated} | SELECT | (fc_has_active_support_access(tenant_id, 'metadata'::text) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id))) |  |
| public | notification_preferences | notification_preferences_insert_own | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid)) AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id()))) |
| public | notification_preferences | notification_preferences_select_own | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid))) |  |
| public | notification_preferences | notification_preferences_tenant_insert | PERMISSIVE | {authenticated} | INSERT |  | (tenant_id = current_tenant_id()) |
| public | notification_preferences | notification_preferences_update_own | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid))) | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid))) |
| public | notification_provider_configs | notification_provider_configs_select_admin | PERMISSIVE | {authenticated} | SELECT | (((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | notification_provider_configs | notification_provider_configs_write_admin | PERMISSIVE | {authenticated} | ALL | ((tenant_id IS NOT NULL) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) | ((tenant_id IS NOT NULL) AND (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text))) |
| public | notifications | notifications_insert_tenant_admin | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | notifications | notifications_select_own_or_tenant_admin | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND ((user_id = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | notifications | notifications_update_own_read | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid))) | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (user_id = ( SELECT uid() AS uid)) AND (tenant_id = current_tenant_id())) |
| public | notifications | notifications_update_tenant_admin | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'notifications'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | offer_letters | offer_letters_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = current_tenant_id()) AND fc_is_placement_staff(j.tenant_id)))) |  |  |  |  |  |  |  |
| public | offer_letters | offer_letters_insert | PERMISSIVE | {authenticated} | INSERT |  | (EXISTS ( SELECT 1 |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = current_tenant_id()) AND fc_is_placement_staff(j.tenant_id)))) |  |  |  |  |  |  |  |
| public | offer_letters | offer_letters_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = offer_letters.job_application_id) AND fc_tenant_visible(j.tenant_id)))) AND ((( SELECT uid() AS uid) = ( SELECT ja.user_id |  |  |  |  |  |  |  |
| FROM job_applications ja |  |  |  |  |  |  |  |
| WHERE (ja.id = offer_letters.job_application_id))) OR fc_is_placement_staff(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ja.id = offer_letters.job_application_id))) OR fc_has_active_support_access(( SELECT j.tenant_id |  |  |  |  |  |  |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE (ja.id = offer_letters.job_application_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | offer_letters | offer_letters_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = current_tenant_id()) AND fc_is_placement_staff(j.tenant_id)))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM (job_applications ja |  |  |  |  |  |  |  |
| JOIN jobs j ON ((j.id = ja.job_id))) |  |  |  |  |  |  |  |
| WHERE ((ja.id = offer_letters.job_application_id) AND (j.tenant_id = current_tenant_id()) AND fc_is_placement_staff(j.tenant_id)))) |  |  |  |  |  |  |  |
| public | package_features | package_features_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_active = true) AND (EXISTS ( SELECT 1 |  |
| FROM packages p |  |  |  |  |  |  |  |
| WHERE ((p.id = package_features.package_id) AND (p.is_active = true)))) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM feature_catalog f |  |  |  |  |  |  |  |
| WHERE ((f.id = package_features.feature_id) AND (f.is_active = true))))) |  |  |  |  |  |  |  |
| public | package_features | package_features_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | packages | packages_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | packages | packages_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | placement_drives | placement_drives_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | placement_drives | placement_drives_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | placement_drives | placement_drives_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR fc_is_placement_staff(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | placement_drives | placement_drives_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | placement_eligibility_overrides | placement_eligibility_overrides_delete | PERMISSIVE | {authenticated} | DELETE | (EXISTS ( SELECT 1 |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = current_tenant_id()) AND fc_is_placement_staff(er.tenant_id)))) |  |  |  |  |  |  |  |
| public | placement_eligibility_overrides | placement_eligibility_overrides_insert | PERMISSIVE | {authenticated} | INSERT |  | ((EXISTS ( SELECT 1 |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = current_tenant_id()) AND fc_is_placement_staff(er.tenant_id)))) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE ((sp.id = placement_eligibility_overrides.student_placement_profile_id) AND (sp.tenant_id = current_tenant_id()))))) |  |  |  |  |  |  |  |
| public | placement_eligibility_overrides | placement_eligibility_overrides_select | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND fc_tenant_visible(er.tenant_id)))) AND ((( SELECT uid() AS uid) = ( SELECT sp.user_id |  |  |  |  |  |  |  |
| FROM student_placement_profiles sp |  |  |  |  |  |  |  |
| WHERE (sp.id = placement_eligibility_overrides.student_placement_profile_id))) OR fc_is_placement_staff(( SELECT er.tenant_id |  |  |  |  |  |  |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE (er.id = placement_eligibility_overrides.placement_eligibility_rule_id))) OR fc_has_active_support_access(( SELECT er.tenant_id |  |  |  |  |  |  |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE (er.id = placement_eligibility_overrides.placement_eligibility_rule_id)), 'metadata'::text))) |  |  |  |  |  |  |  |
| public | placement_eligibility_overrides | placement_eligibility_overrides_update | PERMISSIVE | {authenticated} | UPDATE | (EXISTS ( SELECT 1 |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = current_tenant_id()) AND fc_is_placement_staff(er.tenant_id)))) | (EXISTS ( SELECT 1 |  |  |  |  |  |  |
| FROM placement_eligibility_rules er |  |  |  |  |  |  |  |
| WHERE ((er.id = placement_eligibility_overrides.placement_eligibility_rule_id) AND (er.tenant_id = current_tenant_id()) AND fc_is_placement_staff(er.tenant_id)))) |  |  |  |  |  |  |  |
| public | placement_eligibility_rules | placement_eligibility_rules_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | placement_eligibility_rules | placement_eligibility_rules_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | placement_eligibility_rules | placement_eligibility_rules_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND fc_tenant_visible(tenant_id)) |  |
| public | placement_eligibility_rules | placement_eligibility_rules_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'jobs'::text) AND (tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |
| public | platform_memberships | platform_memberships_delete_owner | PERMISSIVE | {authenticated} | DELETE | is_platform_owner() |  |
| public | platform_memberships | platform_memberships_insert_owner | PERMISSIVE | {authenticated} | INSERT |  | is_platform_owner() |
| public | platform_memberships | platform_memberships_select_own_or_admin | PERMISSIVE | {authenticated} | SELECT | is_platform_owner() |  |
| public | platform_memberships | platform_memberships_update_owner | PERMISSIVE | {authenticated} | UPDATE | is_platform_owner() | is_platform_owner() |
| public | profile_achievements | profile_achievements_select | PERMISSIVE | {authenticated} | SELECT | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(profile_id)))) |  |
| public | profile_achievements | profile_achievements_write | PERMISSIVE | {authenticated} | ALL | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) |
| public | profile_approval_workflow | profile_approval_workflow_delete | PERMISSIVE | {authenticated} | DELETE | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |  |
| public | profile_approval_workflow | profile_approval_workflow_insert | PERMISSIVE | {authenticated} | INSERT |  | (((requested_by = ( SELECT uid() AS uid)) AND fc_tenant_visible(tenant_id)) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |
| public | profile_approval_workflow | profile_approval_workflow_select | PERMISSIVE | {authenticated} | SELECT | ((requested_by = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | profile_approval_workflow | profile_approval_workflow_update | PERMISSIVE | {authenticated} | UPDATE | (((requested_by = ( SELECT uid() AS uid)) AND (status = 'pending'::text)) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text) OR ((requested_by = ( SELECT uid() AS uid)) AND (status = ANY (ARRAY['pending'::text, 'cancelled'::text])))) |
| public | profile_bookmarks | profile_bookmarks_delete | PERMISSIVE | {authenticated} | DELETE | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) |  |
| public | profile_bookmarks | profile_bookmarks_insert | PERMISSIVE | {authenticated} | INSERT |  | ((profile_id = ( SELECT uid() AS uid)) AND fc_tenant_visible(_profile_tenant_id(bookmarked_profile_id))) |
| public | profile_bookmarks | profile_bookmarks_select | PERMISSIVE | {authenticated} | SELECT | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'metadata'::text)) |  |
| public | profile_bookmarks | profile_bookmarks_update | PERMISSIVE | {authenticated} | UPDATE | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) | ((profile_id = ( SELECT uid() AS uid)) AND fc_tenant_visible(_profile_tenant_id(bookmarked_profile_id))) |
| public | profile_degrees | profile_degrees_select | PERMISSIVE | {authenticated} | SELECT | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(profile_id)))) |  |
| public | profile_degrees | profile_degrees_write | PERMISSIVE | {authenticated} | ALL | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) |
| public | profile_field_templates | profile_field_templates_select_tenant | PERMISSIVE | {authenticated} | SELECT | fc_tenant_visible(tenant_id) |  |
| public | profile_field_templates | profile_field_templates_write_admin | PERMISSIVE | {authenticated} | ALL | is_tenant_admin(tenant_id) | is_tenant_admin(tenant_id) |
| public | profile_views | profile_views_delete | PERMISSIVE | {authenticated} | DELETE | ((viewer_profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(viewer_profile_id)) OR fc_has_active_support_access(_profile_tenant_id(viewer_profile_id), 'sensitive'::text)) |  |
| public | profile_views | profile_views_insert | PERMISSIVE | {authenticated} | INSERT |  | ((viewer_profile_id = ( SELECT uid() AS uid)) AND fc_tenant_visible(_profile_tenant_id(viewed_profile_id))) |
| public | profile_views | profile_views_select | PERMISSIVE | {authenticated} | SELECT | ((viewer_profile_id = ( SELECT uid() AS uid)) OR (viewed_profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(viewer_profile_id)) OR fc_has_active_support_access(_profile_tenant_id(viewer_profile_id), 'metadata'::text)) |  |
| public | profiles | profiles_baseline_restrictive | RESTRICTIVE | {authenticated} | ALL | (fc_tenant_visible(tenant_id) OR is_tenant_admin(tenant_id)) | (fc_tenant_visible(tenant_id) OR is_tenant_admin(tenant_id)) |
| public | profiles | profiles_delete_tenant_admin | PERMISSIVE | {authenticated} | DELETE | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |  |
| public | profiles | profiles_insert_tenant_admin | PERMISSIVE | {authenticated} | INSERT |  | (is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |
| public | profiles | profiles_select_own_or_admin | PERMISSIVE | {authenticated} | SELECT | ((id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text)) |  |
| public | profiles | profiles_update_own_or_admin | PERMISSIVE | {authenticated} | UPDATE | ((id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) | (fc_tenant_visible(tenant_id) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'sensitive'::text)) |
| public | programs | programs_delete | PERMISSIVE | {authenticated} | DELETE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |  |
| public | programs | programs_insert | PERMISSIVE | {authenticated} | INSERT |  | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | programs | programs_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND fc_tenant_visible(tenant_id) AND ((status = 'active'::text) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | programs | programs_update | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) | (fc_tenant_module_enabled(tenant_id, 'mentorship'::text) AND (tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) |
| public | push_tokens | push_tokens_insert_own | PERMISSIVE | {authenticated} | INSERT |  | ((user_id = ( SELECT uid() AS uid)) AND (tenant_id = current_tenant_id())) |
| public | push_tokens | push_tokens_select_own | PERMISSIVE | {authenticated} | SELECT | (user_id = ( SELECT uid() AS uid)) |  |
| public | push_tokens | push_tokens_update_own | PERMISSIVE | {authenticated} | UPDATE | (user_id = ( SELECT uid() AS uid)) | ((user_id = ( SELECT uid() AS uid)) AND (tenant_id = current_tenant_id())) |
| public | resume_profiles | resume_profiles_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(user_id)))) |  |
| public | resume_profiles | resume_profiles_write | PERMISSIVE | {authenticated} | ALL | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR fc_has_active_support_access(_profile_tenant_id(user_id), 'sensitive'::text)) | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR fc_has_active_support_access(_profile_tenant_id(user_id), 'sensitive'::text)) |
| public | social_links | social_links_select | PERMISSIVE | {authenticated} | SELECT | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(profile_id)))) |  |
| public | social_links | social_links_write | PERMISSIVE | {authenticated} | ALL | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) | ((profile_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(profile_id)) OR fc_has_active_support_access(_profile_tenant_id(profile_id), 'sensitive'::text)) |
| public | student_placement_profiles | student_placement_profiles_delete | PERMISSIVE | {authenticated} | DELETE | ((tenant_id = current_tenant_id()) AND fc_is_placement_staff(tenant_id)) |  |
| public | student_placement_profiles | student_placement_profiles_insert | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(tenant_id))) |
| public | student_placement_profiles | student_placement_profiles_select | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_visible(tenant_id) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |  |
| public | student_placement_profiles | student_placement_profiles_update | PERMISSIVE | {authenticated} | UPDATE | ((tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(tenant_id))) | ((tenant_id = current_tenant_id()) AND ((user_id = ( SELECT uid() AS uid)) OR fc_is_placement_staff(tenant_id))) |
| public | sub_processors | sub_processors_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | sub_processors | sub_processors_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | support_access_sessions | support_access_sessions_delete_platform | PERMISSIVE | {authenticated} | DELETE | is_platform_owner() |  |
| public | support_access_sessions | support_access_sessions_insert_platform | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id IS NOT NULL) AND (requested_by = ( SELECT uid() AS uid)) AND is_platform_admin()) |
| public | support_access_sessions | support_access_sessions_insert_requester | PERMISSIVE | {authenticated} | INSERT |  | (((requested_by = ( SELECT uid() AS uid)) AND fc_tenant_visible(tenant_id)) OR is_platform_admin()) |
| public | support_access_sessions | support_access_sessions_select_requester_or_admin | PERMISSIVE | {authenticated} | SELECT | ((requested_by = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id) OR is_platform_admin()) |  |
| public | support_access_sessions | support_access_sessions_select_visible | PERMISSIVE | {authenticated} | SELECT | ((requested_by = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR ((tenant_id IS NOT NULL) AND is_platform_admin())) |  |
| public | support_access_sessions | support_access_sessions_update_approval | PERMISSIVE | {authenticated} | UPDATE | (((requested_by = ( SELECT uid() AS uid)) AND (status = 'requested'::support_session_status_enum)) OR is_platform_admin() OR ((sensitivity_level = 'metadata'::text) AND (status = ANY (ARRAY['requested'::support_session_status_enum, 'approved'::support_session_status_enum])) AND is_tenant_admin(tenant_id))) | (((requested_by = ( SELECT uid() AS uid)) AND (status = ANY (ARRAY['requested'::support_session_status_enum, 'revoked'::support_session_status_enum]))) OR is_platform_admin() OR ((sensitivity_level = 'metadata'::text) AND (status = ANY (ARRAY['requested'::support_session_status_enum, 'approved'::support_session_status_enum, 'denied'::support_session_status_enum])) AND is_tenant_admin(tenant_id))) |
| public | support_access_sessions | support_access_sessions_update_platform | PERMISSIVE | {authenticated} | UPDATE | ((tenant_id IS NOT NULL) AND is_platform_admin()) | ((tenant_id IS NOT NULL) AND is_platform_admin()) |
| public | support_ticket_messages | support_ticket_messages_insert_internal_note | PERMISSIVE | {authenticated} | INSERT |  | ((is_internal = true) AND (author_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM support_tickets t |  |  |  |  |  |  |  |
| WHERE ((t.id = support_ticket_messages.support_ticket_id) AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND (((t.tenant_id = current_tenant_id()) AND is_tenant_admin(t.tenant_id)) OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text)) OR (t.assignee_id = ( SELECT uid() AS uid))))))) |  |  |  |  |  |  |  |
| public | support_ticket_messages | support_ticket_messages_insert_public_reply | PERMISSIVE | {authenticated} | INSERT |  | ((is_internal = false) AND (author_id = ( SELECT uid() AS uid)) AND (EXISTS ( SELECT 1 |
| FROM support_tickets t |  |  |  |  |  |  |  |
| WHERE ((t.id = support_ticket_messages.support_ticket_id) AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.requester_id = ( SELECT uid() AS uid)) OR (t.assignee_id = ( SELECT uid() AS uid)) OR ((t.tenant_id = current_tenant_id()) AND is_tenant_admin(t.tenant_id)) OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text))))))) |  |  |  |  |  |  |  |
| public | support_ticket_messages | support_ticket_messages_select_join | PERMISSIVE | {authenticated} | SELECT | ((EXISTS ( SELECT 1 |  |
| FROM support_tickets t |  |  |  |  |  |  |  |
| WHERE ((t.id = support_ticket_messages.support_ticket_id) AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.requester_id = ( SELECT uid() AS uid)) OR (t.assignee_id = ( SELECT uid() AS uid)) OR ((t.tenant_id = current_tenant_id()) AND is_tenant_admin(t.tenant_id)) OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text)))))) AND ((is_internal = false) OR (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM support_tickets t |  |  |  |  |  |  |  |
| WHERE ((t.id = support_ticket_messages.support_ticket_id) AND fc_tenant_module_enabled(t.tenant_id, 'audit_support'::text) AND ((t.assignee_id = ( SELECT uid() AS uid)) OR ((t.tenant_id = current_tenant_id()) AND is_tenant_admin(t.tenant_id)) OR ((t.tenant_id IS NOT NULL) AND fc_has_active_support_access(t.tenant_id, 'metadata'::text)))))))) |  |  |  |  |  |  |  |
| public | support_tickets | support_tickets_insert_own_or_admin | PERMISSIVE | {authenticated} | INSERT |  | ((tenant_id IS NOT NULL) AND fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((requester_id = ( SELECT uid() AS uid)) AND (tenant_id = current_tenant_id())) OR is_tenant_admin(tenant_id) OR fc_has_active_support_access(tenant_id, 'metadata'::text))) |
| public | support_tickets | support_tickets_select_visible | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND ((requester_id = ( SELECT uid() AS uid)) OR (assignee_id = ( SELECT uid() AS uid)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR ((tenant_id IS NOT NULL) AND fc_has_active_support_access(tenant_id, 'metadata'::text)))) |  |
| public | support_tickets | support_tickets_update_tenant_admin_or_platform | PERMISSIVE | {authenticated} | UPDATE | (fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR ((tenant_id IS NOT NULL) AND fc_has_active_support_access(tenant_id, 'metadata'::text)) OR ((requester_id = ( SELECT uid() AS uid)) AND (status = 'open'::support_ticket_status_enum)))) | ((tenant_id IS NOT NULL) AND fc_tenant_module_enabled(tenant_id, 'audit_support'::text) AND (((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR fc_has_active_support_access(tenant_id, 'metadata'::text) OR ((requester_id = ( SELECT uid() AS uid)) AND (status = 'open'::support_ticket_status_enum)))) |
| public | template_approvals | template_approvals_select_active | PERMISSIVE | {authenticated} | SELECT | (EXISTS ( SELECT 1 |  |
| FROM template_packs tp |  |  |  |  |  |  |  |
| WHERE (tp.id = template_approvals.template_pack_id))) |  |  |  |  |  |  |  |
| public | template_approvals | template_approvals_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | template_pack_items | template_pack_items_select_active | PERMISSIVE | {authenticated} | SELECT | ((is_active = true) AND (EXISTS ( SELECT 1 |  |
| FROM template_packs tp |  |  |  |  |  |  |  |
| WHERE ((tp.id = template_pack_items.template_pack_id) AND (tp.is_active = true)))) AND (EXISTS ( SELECT 1 |  |  |  |  |  |  |  |
| FROM module_templates mt |  |  |  |  |  |  |  |
| WHERE ((mt.id = template_pack_items.module_template_id) AND (mt.is_active = true))))) |  |  |  |  |  |  |  |
| public | template_pack_items | template_pack_items_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | template_packs | template_packs_select_active | PERMISSIVE | {authenticated} | SELECT | (is_active = true) |  |
| public | template_packs | template_packs_write_platform_admin | PERMISSIVE | {authenticated} | ALL | is_platform_admin() | is_platform_admin() |
| public | tenant_customizations | tenant_customizations_select_tenant_admin | PERMISSIVE | {authenticated} | SELECT | (((tenant_id IS NOT NULL) AND fc_has_active_support_access(tenant_id, 'metadata'::text)) OR ((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id))) |  |
| public | tenant_customizations | tenant_customizations_write_tenant_admin | PERMISSIVE | {authenticated} | ALL | ((tenant_id IS NOT NULL) AND (fc_has_active_support_access(tenant_id, 'metadata'::text) OR is_tenant_admin(tenant_id))) | ((tenant_id IS NOT NULL) AND (fc_has_active_support_access(tenant_id, 'metadata'::text) OR is_tenant_admin(tenant_id))) |
| public | tenant_memberships | tenant_memberships_delete_tenant_admin | PERMISSIVE | {authenticated} | DELETE | (is_tenant_admin(tenant_id) OR is_platform_owner()) |  |
| public | tenant_memberships | tenant_memberships_insert_tenant_admin | PERMISSIVE | {authenticated} | INSERT |  | (is_tenant_admin(tenant_id) OR is_platform_owner()) |
| public | tenant_memberships | tenant_memberships_select_self_tenant_admin | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(tenant_id) OR is_platform_admin()) |  |
| public | tenant_memberships | tenant_memberships_update_tenant_admin | PERMISSIVE | {authenticated} | UPDATE | (is_tenant_admin(tenant_id) OR is_platform_owner()) | (is_tenant_admin(tenant_id) OR is_platform_owner()) |
| public | tenant_module_entitlements | tenant_module_entitlements_admin_select | PERMISSIVE | {authenticated} | SELECT | (((tenant_id = current_tenant_id()) AND is_tenant_admin(tenant_id)) OR is_platform_admin()) |  |
| public | tenants | tenants_delete_owner | PERMISSIVE | {authenticated} | DELETE | is_platform_owner() |  |
| public | tenants | tenants_insert_owner | PERMISSIVE | {authenticated} | INSERT |  | is_platform_owner() |
| public | tenants | tenants_select_visible | PERMISSIVE | {authenticated} | SELECT | (fc_tenant_visible(id) OR is_tenant_admin(id) OR is_platform_admin()) |  |
| public | tenants | tenants_update_owner | PERMISSIVE | {authenticated} | UPDATE | is_platform_owner() | is_platform_owner() |
| public | user_resumes | user_resumes_select | PERMISSIVE | {authenticated} | SELECT | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR ((visibility = ANY (ARRAY['tenant'::text, 'public'::text])) AND fc_tenant_visible(_profile_tenant_id(user_id)))) |  |
| public | user_resumes | user_resumes_write | PERMISSIVE | {authenticated} | ALL | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR fc_has_active_support_access(_profile_tenant_id(user_id), 'sensitive'::text)) | ((user_id = ( SELECT uid() AS uid)) OR is_tenant_admin(_profile_tenant_id(user_id)) OR fc_has_active_support_access(_profile_tenant_id(user_id), 'sensitive'::text)) |

## Columns by Table
- `alumni_profiles` (11 columns): id (uuid), tenant_id (uuid), profile_id (uuid), graduation_year (integer), degree (text), current_company (text), current_job_title (text), location (text), is_public (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `api_versions` (8 columns): id (uuid), version (text), status (text), release_notes (text), is_active (boolean), sunset_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `audit_events` (16 columns): id (uuid), scope_type (USER-DEFINED), tenant_id (uuid), actor_id (uuid), actor_platform_role (USER-DEFINED), actor_tenant_role (USER-DEFINED), action_code (text), entity_type (text), entity_id (uuid), before_data (jsonb), after_data (jsonb), metadata (jsonb), request_id (text), ip_hash (text), user_agent_hash (text), created_at (timestamp with time zone)
- `companies` (11 columns): id (uuid), tenant_id (uuid), name (text), website (text), description (text), logo_url (text), status (text), is_featured (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `company_team_members` (9 columns): id (uuid), company_id (uuid), user_id (uuid), role (text), is_active (boolean), is_primary_contact (boolean), tenant_membership_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `consent_versions` (10 columns): id (uuid), consent_key (text), version (text), title (text), content (text), is_active (boolean), effective_from (timestamp with time zone), effective_until (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `conversation_members` (7 columns): id (uuid), conversation_id (uuid), user_id (uuid), role (text), joined_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `conversation_participants` (7 columns): id (uuid), conversation_id (uuid), user_id (uuid), last_read_at (timestamp with time zone), is_muted (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `conversations` (9 columns): id (uuid), tenant_id (uuid), type (text), title (text), description (text), is_public (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `csv_import_history` (10 columns): id (uuid), user_id (uuid), tenant_id (uuid), file_name (text), file_size_bytes (integer), row_count (integer), status (USER-DEFINED), import_batch_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `degree_programs` (9 columns): id (uuid), degree_id (uuid), code (text), name (text), duration_months (integer), description (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `degrees` (8 columns): id (uuid), code (text), name (text), level (text), description (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `departments` (8 columns): id (uuid), tenant_id (uuid), name (text), code (text), parent_department_id (uuid), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `dm_messages` (6 columns): id (uuid), dm_thread_id (uuid), sender_id (uuid), content (text), sent_at (timestamp with time zone), created_at (timestamp with time zone)
- `dm_participants` (4 columns): id (uuid), dm_thread_id (uuid), user_id (uuid), created_at (timestamp with time zone)
- `dm_threads` (5 columns): id (uuid), tenant_id (uuid), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `education_history` (13 columns): id (uuid), profile_id (uuid), institution_name (text), degree_earned (text), field_of_study (text), start_year (integer), end_year (integer), is_current (boolean), grade (text), description (text), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `email_template_versions` (11 columns): id (uuid), email_template_id (uuid), version_number (integer), subject (text), body_html (text), body_text (text), is_active (boolean), effective_from (timestamp with time zone), effective_until (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `email_templates` (11 columns): id (uuid), template_key (text), name (text), category (text), subject (text), body_html (text), body_text (text), variables (jsonb), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `employer_pipeline_stages` (9 columns): id (uuid), tenant_id (uuid), name (text), sort_order (integer), color (text), is_default (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_attendees` (8 columns): id (uuid), event_id (uuid), user_id (uuid), status (text), attended_at (timestamp with time zone), checked_in_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_feedback` (8 columns): id (uuid), event_id (uuid), user_id (uuid), rating (integer), comments (text), is_public (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_groups` (6 columns): id (uuid), tenant_id (uuid), event_id (uuid), group_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_payment_records` (10 columns): id (uuid), event_id (uuid), user_id (uuid), amount (numeric), currency (text), status (text), transaction_ref (text), paid_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_payment_settings` (8 columns): id (uuid), tenant_id (uuid), event_id (uuid), payment_provider (text), settings (jsonb), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `event_rsvps` (6 columns): id (uuid), event_id (uuid), user_id (uuid), status (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `events` (10 columns): id (uuid), tenant_id (uuid), title (text), description (text), starts_at (timestamp with time zone), ends_at (timestamp with time zone), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone), visibility (text)
- `feature_catalog` (8 columns): id (uuid), feature_key (text), name (text), description (text), category (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `feature_dependencies` (6 columns): id (uuid), parent_feature_id (uuid), child_feature_id (uuid), is_required (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `feature_role_permissions` (6 columns): id (uuid), feature_id (uuid), role (USER-DEFINED), is_allowed (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_comments` (7 columns): id (uuid), post_id (uuid), parent_comment_id (uuid), author_id (uuid), content (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_documents` (9 columns): id (uuid), group_id (uuid), file_name (text), file_url (text), file_type (text), file_size (bigint), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_invitations` (8 columns): id (uuid), group_id (uuid), email (text), invited_by (uuid), role (text), status (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_members` (6 columns): id (uuid), group_id (uuid), user_id (uuid), role (text), joined_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_memberships` (9 columns): id (uuid), group_id (uuid), user_id (uuid), role (text), status (text), requested_at (timestamp with time zone), approved_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_poll_options` (6 columns): id (uuid), poll_id (uuid), option_text (text), sort_order (integer), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_poll_votes` (5 columns): id (uuid), option_id (uuid), user_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_polls` (9 columns): id (uuid), group_id (uuid), author_id (uuid), question (text), description (text), ends_at (timestamp with time zone), status (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_post_reactions` (6 columns): id (uuid), post_id (uuid), user_id (uuid), reaction_type (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_posts` (10 columns): id (uuid), group_id (uuid), author_id (uuid), title (text), content (text), visibility (text), is_pinned (boolean), status (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `group_resources` (10 columns): id (uuid), group_id (uuid), title (text), description (text), resource_url (text), file_url (text), created_by (uuid), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `groups` (8 columns): id (uuid), tenant_id (uuid), name (text), description (text), visibility (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `import_batch_rows` (9 columns): id (uuid), import_batch_id (uuid), row_number (integer), raw_data (jsonb), normalized_data (jsonb), status (USER-DEFINED), error_messages (ARRAY), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `import_batches` (17 columns): id (uuid), tenant_id (uuid), module_key (text), source (text), original_filename (text), file_url (text), status (USER-DEFINED), row_count (integer), processed_count (integer), success_count (integer), error_count (integer), metadata (jsonb), initiated_by (uuid), started_at (timestamp with time zone), completed_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `job_alert_matches` (5 columns): id (uuid), job_alert_id (uuid), job_id (uuid), notified_at (timestamp with time zone), created_at (timestamp with time zone)
- `job_alerts` (8 columns): id (uuid), student_placement_profile_id (uuid), name (text), criteria (jsonb), frequency (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `job_applications` (11 columns): id (uuid), job_id (uuid), user_id (uuid), status (text), current_stage_id (uuid), resume_url (text), cover_letter (text), source (text), applied_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `job_bookmarks` (4 columns): id (uuid), job_id (uuid), user_id (uuid), created_at (timestamp with time zone)
- `job_offer_responses` (8 columns): id (uuid), offer_letter_id (uuid), response (text), notes (text), responded_by (uuid), responded_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `jobs` (18 columns): id (uuid), tenant_id (uuid), company_id (uuid), title (text), status (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone), description (text), location (text), job_type (text), salary_min (numeric), salary_max (numeric), currency (text), placement_drive_id (uuid), opens_at (timestamp with time zone), closes_at (timestamp with time zone), published_at (timestamp with time zone)
- `mentee_profiles` (8 columns): id (uuid), tenant_id (uuid), user_id (uuid), bio (text), goals (jsonb), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentor_availability` (9 columns): id (uuid), mentor_profile_id (uuid), day_of_week (integer), start_time (time without time zone), end_time (time without time zone), timezone (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentor_calendar_auth` (11 columns): id (uuid), mentor_profile_id (uuid), provider (text), provider_account_id (text), access_token_encrypted (text), refresh_token_encrypted (text), token_expires_at (timestamp with time zone), scopes (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentor_profiles` (11 columns): id (uuid), tenant_id (uuid), user_id (uuid), bio (text), expertise (jsonb), max_mentees (integer), is_active (boolean), rating (numeric), total_sessions (integer), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_appointments` (9 columns): id (uuid), relationship_id (uuid), scheduled_at (timestamp with time zone), duration_minutes (integer), status (text), location (text), notes (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_feedback` (7 columns): id (uuid), relationship_id (uuid), from_user_id (uuid), to_user_id (uuid), rating (integer), comment (text), created_at (timestamp with time zone)
- `mentorship_goals` (9 columns): id (uuid), relationship_id (uuid), title (text), description (text), status (text), target_date (date), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_messages` (6 columns): id (uuid), relationship_id (uuid), sender_id (uuid), content (text), sent_at (timestamp with time zone), created_at (timestamp with time zone)
- `mentorship_plans` (10 columns): id (uuid), relationship_id (uuid), title (text), description (text), starts_at (date), ends_at (date), status (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_programs` (12 columns): id (uuid), tenant_id (uuid), program_id (uuid), name (text), description (text), settings (jsonb), max_mentees_per_mentor (integer), status (text), is_active (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_progress` (8 columns): id (uuid), goal_id (uuid), milestone (text), status (text), notes (text), achieved_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_relationships` (7 columns): id (uuid), mentorship_id (uuid), status (text), relationship_type (text), notes (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_requests` (11 columns): id (uuid), mentorship_program_id (uuid), requester_id (uuid), requested_user_id (uuid), requester_role (text), status (text), message (text), responded_by (uuid), responded_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorship_session_feedback` (6 columns): id (uuid), session_id (uuid), from_user_id (uuid), rating (integer), comment (text), created_at (timestamp with time zone)
- `mentorship_sessions` (10 columns): id (uuid), relationship_id (uuid), scheduled_at (timestamp with time zone), duration_minutes (integer), status (text), location (text), notes (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `mentorships` (9 columns): id (uuid), mentorship_program_id (uuid), mentor_id (uuid), mentee_id (uuid), status (text), start_date (date), end_date (date), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `messages` (6 columns): id (uuid), conversation_id (uuid), sender_id (uuid), content (text), sent_at (timestamp with time zone), created_at (timestamp with time zone)
- `module_catalog` (6 columns): id (uuid), module_key (text), display_name (text), description (text), is_active (boolean), created_at (timestamp with time zone)
- `module_templates` (10 columns): id (uuid), module_key (text), template_key (text), name (text), description (text), config_schema (jsonb), default_config (jsonb), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `networking_group_members` (7 columns): id (uuid), networking_group_id (uuid), user_id (uuid), role (text), status (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `networking_groups` (8 columns): id (uuid), tenant_id (uuid), name (text), description (text), visibility (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_delivery_log` (12 columns): id (uuid), notification_id (uuid), channel (USER-DEFINED), provider (text), status (USER-DEFINED), provider_response (jsonb), sent_at (timestamp with time zone), delivered_at (timestamp with time zone), failed_at (timestamp with time zone), error_message (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_digest_queue` (10 columns): id (uuid), tenant_id (uuid), user_id (uuid), digest_type (text), scheduled_for (timestamp with time zone), processed_at (timestamp with time zone), status (text), result (jsonb), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_digests` (10 columns): id (uuid), tenant_id (uuid), user_id (uuid), digest_type (text), frequency (USER-DEFINED), last_digest_at (timestamp with time zone), next_digest_at (timestamp with time zone), is_enabled (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_events` (9 columns): id (uuid), tenant_id (uuid), event_type (text), severity (USER-DEFINED), payload (jsonb), triggered_by (uuid), processed_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_preferences` (10 columns): id (uuid), user_id (uuid), tenant_id (uuid), channel (USER-DEFINED), notification_type (text), is_enabled (boolean), quiet_hours_start (time without time zone), quiet_hours_end (time without time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notification_provider_configs` (9 columns): id (uuid), tenant_id (uuid), channel (USER-DEFINED), provider (text), config (jsonb), is_active (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `notifications` (15 columns): id (uuid), tenant_id (uuid), user_id (uuid), channel (USER-DEFINED), notification_type (text), title (text), body (text), payload (jsonb), status (USER-DEFINED), is_read (boolean), read_at (timestamp with time zone), scheduled_at (timestamp with time zone), sent_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `offer_letters` (11 columns): id (uuid), job_application_id (uuid), status (text), offer_amount (numeric), currency (text), joining_date (date), expires_at (timestamp with time zone), sent_by (uuid), sent_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `package_features` (9 columns): id (uuid), package_id (uuid), feature_id (uuid), is_included (boolean), quota (integer), notes (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `packages` (8 columns): id (uuid), code (text), name (text), description (text), is_active (boolean), is_public (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `placement_drives` (10 columns): id (uuid), tenant_id (uuid), name (text), description (text), starts_at (timestamp with time zone), ends_at (timestamp with time zone), status (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `placement_eligibility_overrides` (8 columns): id (uuid), placement_eligibility_rule_id (uuid), student_placement_profile_id (uuid), is_eligible (boolean), reason (text), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `placement_eligibility_rules` (9 columns): id (uuid), tenant_id (uuid), name (text), description (text), criteria (jsonb), is_active (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `platform_memberships` (9 columns): id (uuid), user_id (uuid), role (USER-DEFINED), is_active (boolean), granted_by (uuid), granted_at (timestamp with time zone), revoked_by (uuid), revoked_at (timestamp with time zone), reason (text)
- `profile_achievements` (10 columns): id (uuid), profile_id (uuid), title (text), description (text), issuer (text), date_achieved (date), url (text), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profile_approval_workflow` (10 columns): id (uuid), tenant_id (uuid), profile_id (uuid), requested_by (uuid), reviewed_by (uuid), status (text), change_summary (jsonb), reviewed_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profile_bookmarks` (5 columns): id (uuid), profile_id (uuid), bookmarked_profile_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profile_degrees` (11 columns): id (uuid), profile_id (uuid), degree_name (text), field_of_study (text), institution_name (text), start_year (integer), end_year (integer), is_verified (boolean), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profile_field_templates` (11 columns): id (uuid), tenant_id (uuid), field_key (text), label (text), field_type (text), is_required (boolean), options (jsonb), sort_order (integer), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profile_views` (5 columns): id (uuid), viewer_profile_id (uuid), viewed_profile_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `profiles` (10 columns): id (uuid), tenant_id (uuid), email (text), full_name (text), avatar_url (text), lifecycle_status (text), is_deleted (boolean), default_tenant_id (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `programs` (11 columns): id (uuid), tenant_id (uuid), name (text), description (text), program_type (text), status (text), starts_at (timestamp with time zone), ends_at (timestamp with time zone), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `push_tokens` (10 columns): id (uuid), user_id (uuid), tenant_id (uuid), token (text), device_type (text), device_id (text), is_active (boolean), last_used_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `resume_profiles` (10 columns): id (uuid), user_id (uuid), resume_id (uuid), profile_summary (text), skills (jsonb), experience (jsonb), education (jsonb), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `social_links` (7 columns): id (uuid), profile_id (uuid), platform (text), url (text), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `student_placement_profiles` (11 columns): id (uuid), tenant_id (uuid), user_id (uuid), resume_url (text), cgpa (numeric), graduation_year (integer), course (text), branch (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `sub_processors` (8 columns): id (uuid), name (text), purpose (text), location (text), privacy_url (text), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `support_access_sessions` (10 columns): id (uuid), tenant_id (uuid), requested_by (uuid), approved_by (uuid), status (USER-DEFINED), access_reason (text), sensitivity_level (text), starts_at (timestamp with time zone), expires_at (timestamp with time zone), created_at (timestamp with time zone)
- `support_ticket_messages` (7 columns): id (uuid), support_ticket_id (uuid), author_id (uuid), is_internal (boolean), body (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `support_tickets` (14 columns): id (uuid), tenant_id (uuid), requester_id (uuid), assignee_id (uuid), status (USER-DEFINED), priority (USER-DEFINED), subject (text), description (text), category (text), source (text), resolved_at (timestamp with time zone), closed_at (timestamp with time zone), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `template_approvals` (8 columns): id (uuid), template_pack_id (uuid), requested_by (uuid), approved_by (uuid), status (text), notes (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `template_pack_items` (7 columns): id (uuid), template_pack_id (uuid), module_template_id (uuid), sort_order (integer), is_active (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `template_packs` (8 columns): id (uuid), code (text), name (text), description (text), is_active (boolean), is_public (boolean), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `tenant_customizations` (9 columns): id (uuid), tenant_id (uuid), catalog_table (text), catalog_record_id (uuid), override_data (jsonb), is_active (boolean), created_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone)
- `tenant_memberships` (10 columns): id (uuid), tenant_id (uuid), user_id (uuid), role (USER-DEFINED), is_active (boolean), is_default (boolean), granted_by (uuid), granted_at (timestamp with time zone), revoked_by (uuid), revoked_at (timestamp with time zone)
- `tenant_module_entitlements` (7 columns): id (uuid), tenant_id (uuid), module_key (text), is_enabled (boolean), source (text), configured_by (uuid), configured_at (timestamp with time zone)
- `tenants` (17 columns): id (uuid), slug (text), legal_name (text), display_name (text), status (USER-DEFINED), primary_domain (text), country_code (text), timezone (text), onboarding_owner_id (uuid), created_by (uuid), approved_by (uuid), retirement_requested_by (uuid), retirement_approved_by (uuid), created_at (timestamp with time zone), updated_at (timestamp with time zone), activated_at (timestamp with time zone), retired_at (timestamp with time zone)
- `user_resumes` (9 columns): id (uuid), user_id (uuid), file_name (text), file_url (text), parsed_text (text), is_default (boolean), visibility (text), created_at (timestamp with time zone), updated_at (timestamp with time zone)
