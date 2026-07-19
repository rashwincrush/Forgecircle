# Unresolved Mapping Decisions

**Generated:** 2026-07-19T10:36:43.528944+00:00Z

The following tables/columns cannot be safely derived from the live schema snapshot. Resolve each before generating final migration SQL.

- tenants: settings JSON dropped; logo_url and primary_color have no V2 tenants columns
- profiles: profiles.tenant_id / default_tenant_id currently mapped from source tenant_id; if all rows share the platform default tenant, multi-tenant assignment must come from tenant_memberships or a manual mapping
- platform_memberships: platform_memberships has no direct source; deriving platform role from profiles.is_admin/role is a guess. True platform role must come from a platform-role audit.
- tenant_memberships: tenant_memberships.role text values may not match tenant_role_enum labels exactly; verify before cast.
- tenant_customizations: tenant_customizations shape differs: live is key/value per tenant; V2 is catalog_record override. catalog_record_id is synthetic and must be reconciled with the real catalog tables.
- tenant_module_entitlements: tenant_module_entitlements has no live source; seed from module_catalog + live packages/package_features or create defaults after tenant migration.
- packages: packages currency/pricing columns removed in V2; pricing moved to package_features or billing tables
- package_features: package_features.feature_id mapped via feature_catalog.feature_key lookup; run after feature_catalog is loaded.
- module_catalog: module_catalog is a new V2 catalog; seed static module rows (identity, alumni_directory, groups_community, events, jobs, mentorship, messaging, notifications, imports).
- degrees: Source degrees table has only code/label and no UUID id. V2 id is synthetic; degree_programs.degree_id must be looked up by degrees.code.
- degree_programs: degree_programs.degree_id is guessed by matching source code to degrees.code; verify domain semantics.
- alumni_profiles: alumni_profiles is new; built from live profiles. The split between alumni_profiles, student_placement_profiles, and resume_profiles needs domain confirmation.
- student_placement_profiles: student_placement_profiles.tenant_id derived from profiles.tenant_id. branch/course/graduation_year/resume_url not in source and left NULL.
- resume_profiles: resume_profiles is a parsed-content table, but source user_resumes is a file table. profile_summary = parsed_text is a heuristic; skills/experience/education are defaulted to empty arrays. created_at/updated_at use uploaded_at.
- profile_achievements: profile_achievements.date_achieved maps year -> Jan 1 of that year; date precision is lost. category enum cast to text may need label mapping.
- group_posts: No live source directly maps to V2 group_posts. Candidates: group_polls, group_resources, group_documents, group_comments. Domain owner must decide content merge rules.
- events: No live events table found. activity_events is an audit log, not events. If events were stored elsewhere (e.g. groups, networking_groups metadata), provide source.
- event_attendees: event_attendees depends on events table being populated first; currently events has no source.
- event_rsvps: event_rsvps depends on events table being populated first; currently events has no source.
- companies: companies.status mapping from verification_status/is_deleted is a heuristic.
- jobs: No live jobs table. Job data may be inside placement_drives, job_portal_config, or job_bookmarks. Domain owner must identify source.
- job_applications: No live job_applications table. May be nested in job_offer_responses or other tables.
- placement_drives: placement_drives mapping uses title->name and open_at/close_at->starts_at/ends_at. company_id and academic_year/season are dropped; consider metadata or V2 extension.
- conversations: conversations source candidate is dm_threads. created_by=user_a is a guess; live conversations table has participant_1/participant_2 and mentorship_relationship_id. Decide authoritative source.
- conversation_participants: conversation_participants mapped from dm_participants. is_muted defaults to false. live conversation_participants has conversation_id; choose authoritative source.
- messages: messages mapped from dm_messages joined to dm_threads. live messages table has conversation_id/content/created_at; choose authoritative source.
- notifications: No live notifications table. notification_events is an event log (actor_profile_id/entity_table) and does not map to V2 user notifications (user_id/title/body). Domain owner must identify source.
- notification_preferences: notification_preferences needs a pivot: one row per channel (email/push/in_app/telegram/digest). Stub only maps email; remaining channels require additional INSERTs or JSON normalization.
- import_batches: import_batches mapping is lossy: live summary jsonb keys are unknown. module_key/source/filename/file_url/row_count are guessed from summary JSON.
- import_batch_rows: import_batch_rows.status needs cast to import_status_enum. normalized_data is synthetic from target_table/target_id.
- csv_import_history: csv_import_history.file_size_bytes missing in source; default null.
- audit_events: audit_events merge from admin_actions is lossy: actor_tenant_role unknown, before/after data missing.
- audit_events: audit_events merge from activity_events casts user-defined enums to text; verify enum label compatibility.
- audit_events: activity_log has no entity FK; entity_id falls back to user_id and entity_type is 'unknown'.
- support_tickets: support_tickets status/priority need cast to V2 enums; values must be verified. ticket_number, legacy_feedback_id, diagnostics, admin_notes, resolution_reason are dropped or could move to metadata.
- support_access_sessions: support_access_sessions has no live source. Seed after migration with approved support sessions as needed.
