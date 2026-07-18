# ForgeCircle Phase 0 Tenant Isolation Matrix

**Date:** 2026-07-18  
**Source:** `LIVE_TENANT_ISOLATION_DISCOVERY.md` populated from live production Supabase project `sjksibkuxvduuuvakwqx`  
**Mode:** Discovery/classification only. No database or application changes were made.

## Verdict

**CONDITIONAL PASS for architecture planning.** The discovery file is now populated and supports a complete first-pass classification of all **222 live public base tables**.

This is not yet a migration approval by itself because the raw JSON files referenced by the discovery document are not present in this folder. The matrix below is based on the inline live summaries, table inventory, tenant-column summary, row counts, and purpose notes.

## Tier Summary

| Tier | Meaning | Count | Phase 1 action |
|---|---:|---:|---|
| Tier 1 | Tenant-owned root/scope-bearing tables | 49 | Add/verify `tenant_id`, backfill, make policy source of truth |
| Tier 2 | Child tables isolated through parent FK | 66 | RLS via parent join; add FK/index hardening where missing |
| Tier 3 | User/profile-scoped tables | 57 | RLS via `profiles.tenant_id` and user ownership |
| Tier 4 | Global/platform catalogs and operational tables | 50 | Keep global; protect with platform/admin policy |
| Total | Every live public base table classified exactly once | 222 | No unclassified tables |

## Tier 1 - Tenant-Owned Roots / Scope-Bearing Tables

These tables either represent institution-owned business roots, tenant-scoped workflows, or cross-scope audit/support records that need explicit tenant/platform scope.

| Table | Isolation path | Phase 1 action |
|---|---|---|
| activity_events | Canonical audit scope | Keep/create explicit `tenant_id` nullable plus `scope_type`; make canonical audit target |
| activity_log | Legacy audit scope | Migrate/compatibility-map to canonical audit model |
| activity_logs | Legacy audit scope | Migrate/compatibility-map to canonical audit model |
| admin_actions | Admin audit scope | Replace with canonical `audit_events` or read-only compatibility view |
| admin_analytics_audit_log | Admin analytics audit scope | Add explicit tenant/platform scope |
| admin_deletion_audit_log | Admin deletion audit scope | Add explicit tenant/platform scope |
| admin_impersonation_sessions | Support/break-glass scope | Use tenant/module/duration approval model |
| admin_narratives | Legacy `college_id` scope | Rename/model as tenant-scoped narrative data |
| admin_notifications | Existing `tenant_id` | Verify tenant policy and default-tenant backfill |
| ai_usage_logs | Legacy `college_id` scope | Convert to tenant-scoped AI usage ledger |
| alumni_giving_items | Giving campaign root | Add/verify `tenant_id` |
| companies | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| content_approvals | Polymorphic content workflow | Add explicit scope and resource reference contract |
| conversations | Existing `tenant_id` | Verify conversation tenant membership and message inheritance |
| csv_import_history | Existing nullable `tenant_id` | Make import tenant explicit before processing |
| departments | Institution org catalog | Treat as tenant-owned org unit unless kept as global template |
| directory_audit_logs | Directory audit scope | Add explicit tenant/platform scope |
| dm_threads | Direct-message root | Add/verify `tenant_id`; children inherit |
| email_logs | Tenant/user delivery ledger | Add explicit tenant scope; avoid raw PII duplication |
| email_queue | Tenant/user delivery outbox | Add explicit tenant scope |
| events | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| export_audit_logs | Export audit scope | Add explicit tenant/platform scope |
| export_requests | Export request root | Add explicit tenant/platform scope and approval policy |
| feature_access_audit | Existing `tenant_id` | Keep as tenant-scoped entitlement audit |
| group_audit_log | Group audit scope | Add explicit tenant scope |
| groups | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| import_batches | Existing nullable `tenant_id` | Make tenant explicit before import rows |
| job_portal_audit_log | Job audit scope | Add explicit tenant scope |
| job_portal_config | Tenant job module config | Add/verify `tenant_id` |
| jobs | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| mentorship_audit_log | Mentorship audit scope | Add explicit tenant scope |
| mentorship_programs | Tenant mentorship program root | Add/verify `tenant_id` |
| mentorship_relationships | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| mentorship_schedule_audit | Mentorship schedule audit | Add explicit tenant scope |
| mentorships | Legacy mentorship root | Decide whether to merge into relationships or tenant-scope directly |
| networking_groups | Legacy group root | Tenant-scope or deprecate in favor of `groups` |
| news | News/content root | Add/verify `tenant_id` |
| news_audit_log | News audit scope | Add explicit tenant scope |
| news_comment_audit_log | News comment audit scope | Add explicit tenant scope |
| notifications | Existing `tenant_id` | Verify consistency with recipient profile tenant |
| notification_audit | Notification audit scope | Add explicit tenant scope |
| notification_audit_log | Notification audit scope | Add explicit tenant scope or deprecate duplicate |
| placement_drives | Existing `tenant_id` | Make `tenant_id` non-null after backfill |
| programs | Institution program catalog | Treat as tenant-owned academic program |
| reports | Existing `tenant_id` | Verify polymorphic reported content scope |
| resources | Resource library root | Add/verify tenant/group/event scope |
| support_tickets | Support ticket root | Add explicit tenant/platform/customer scope |
| system_alerts | Platform/tenant operational alert | Add `scope_type` and optional `tenant_id` |
| system_analytics | Platform/tenant metrics | Add `scope_type` and aggregate-only tenant access |

## Tier 2 - Child Tables Via Parent

These tables should normally inherit tenant isolation from a mandatory parent. Phase 1 must verify every parent FK is non-null, indexed, and used in RLS.

| Table | Parent isolation path | Phase 1 action |
|---|---|---|
| alumni_giving_audit_events | `alumni_giving_items` | RLS via giving item tenant |
| alumni_giving_contributions | `alumni_giving_items` plus contributor profile | RLS via giving item and user |
| alumni_giving_item_links | `alumni_giving_items` | RLS via giving item tenant |
| alumni_referrals | `jobs` plus referrer profile | RLS via job tenant and user |
| application_insights | `job_applications` / `jobs` | RLS via application/job parent |
| campaign_contributions | `group_campaigns` | RLS via campaign/group tenant |
| company_team_members | `companies` plus user | RLS via company tenant |
| conversation_members | `conversations` plus user | RLS via conversation tenant |
| conversation_participants | `conversations` plus user | RLS via conversation tenant |
| dm_messages | `dm_threads` | RLS via thread tenant and participant |
| dm_participants | `dm_threads` plus user | RLS via thread tenant |
| employer_pipeline_stages | `companies` | RLS via company tenant |
| event_attendees | `events` plus user | RLS via event tenant |
| event_feedback | `events` plus user | RLS via event tenant |
| event_groups | `events` and `groups` | RLS must require same-tenant event and group |
| event_payment_records | `events` | RLS via event tenant |
| event_payment_settings | `events` | RLS via event tenant |
| event_rsvps | `events` plus user | RLS via event tenant |
| group_campaigns | `groups` | RLS via group tenant |
| group_comments | `group_posts` / `groups` | RLS via post/group tenant |
| group_document_pins | `groups` and `group_documents` | RLS via group tenant |
| group_documents | `groups` | RLS via group tenant |
| group_invitations | `groups` plus invited user/email | RLS via group tenant |
| group_members | `groups` plus user | RLS via group tenant |
| group_membership_audit | `groups` / `group_members` | RLS via group tenant |
| group_memberships | `groups` plus user | Legacy duplicate; RLS via group tenant or deprecate |
| group_poll_options | `group_polls` | RLS via poll/group tenant |
| group_poll_votes | `group_polls` plus user | RLS via poll/group tenant |
| group_polls | `groups` | RLS via group tenant |
| group_post_reactions | `group_posts` plus user | RLS via post/group tenant |
| group_post_reports_archived | `group_posts` / reports | RLS via post/group tenant |
| group_posts | `groups` with existing `tenant_id` | Prefer group parent plus tenant consistency check |
| group_resources | `groups` | RLS via group tenant |
| import_batch_rows | `import_batches` | RLS via batch tenant |
| job_alert_matches | `job_alerts` and `jobs` | RLS via alert user and job tenant |
| job_application_audit | `job_applications` / `jobs` | RLS via application/job tenant |
| job_applications | `jobs` plus applicant profile | Existing `tenant_id`; verify consistency with job tenant |
| job_bookmarks | `jobs` plus user | RLS via job tenant and user |
| job_offer_responses | `offer_letters` / `job_applications` | RLS via offer/application/job tenant |
| mentorship_appointments | `mentorship_relationships` | RLS via relationship tenant |
| mentorship_feedback | `mentorship_relationships` / session | RLS via relationship tenant |
| mentorship_goals | `mentorship_relationships` | RLS via relationship tenant |
| mentorship_messages | `mentorship_relationships` | RLS via relationship tenant |
| mentorship_plans | `mentorship_relationships` | RLS via relationship tenant |
| mentorship_progress | `mentorship_relationships` | RLS via relationship tenant |
| mentorship_session_feedback | `mentorship_sessions` | RLS via session relationship tenant |
| mentorship_sessions | `mentorship_relationships` with existing `tenant_id` | Prefer parent plus tenant consistency check |
| messages | `conversations` with existing `tenant_id` | RLS via conversation tenant and participant |
| networking_group_members | `networking_groups` plus user | Legacy; RLS via networking group tenant |
| news_comments | `news` plus user | RLS via news tenant |
| news_views | `news` plus viewer | RLS via news tenant and viewer privacy |
| notification_delivery_log | `notifications` | RLS via notification tenant/recipient |
| notification_digest_queue | `notifications` / user | RLS via recipient profile tenant |
| notification_digests | User notification aggregation | RLS via recipient profile tenant |
| notification_events | `notifications` / source resource | RLS via notification tenant |
| offer_letters | `job_applications` / `jobs` | RLS via application/job tenant |
| placement_eligibility_overrides | `placement_drives` plus profile | RLS via drive tenant |
| placement_eligibility_rules | `placement_drives` and possibly `jobs` | RLS must require same-tenant drive/job |
| profile_approval_audit | `profiles` | RLS via profile tenant |
| profile_approval_log | `profiles` | RLS via profile tenant |
| support_article_feedback | `support_articles` plus user | RLS via article scope and user |
| support_search_logs | `support_articles` plus user/session | RLS via support scope; redact search text |
| support_ticket_messages | `support_tickets` | RLS via ticket tenant/scope |
| support_ticket_status_history | `support_tickets` | RLS via ticket tenant/scope |
| template_approvals | `email_templates` / requested_by | Platform workflow; RLS via template scope |
| template_pack_items | `template_packs` | RLS via pack scope |

## Tier 3 - User/Profile Scoped

These records belong primarily to a user/profile. Tenant isolation should be enforced through `profiles.tenant_id`, plus direct user ownership where applicable.

| Table | User/profile path | Phase 1 action |
|---|---|---|
| account_deletion_requests | User/account | RLS via requesting user and profile tenant |
| achievements | `profile_id` | RLS via profile tenant |
| alert_transition_suggestions | User/job alert | RLS via user profile tenant |
| auth_deletion_queue | `user_id` | RLS/service workflow via user profile tenant |
| avatar_oauth_backup | User/profile avatar | RLS via profile tenant; legacy backup review |
| avatar_upload_log | User/profile avatar | RLS via profile tenant |
| blocked_user_actions_log | User/admin target | RLS via actor/target profile tenant plus admin scope |
| calendar_consent_audit | User consent | RLS via profile tenant |
| clarification_requests | `user_id` | RLS via profile tenant |
| connections | Profile-to-profile | RLS must require both profiles tenant-compatible or approved cross-tenant rule |
| dashboard_preferences | `user_id` | RLS via profile tenant |
| dashboard_rate_limits | `user_id` | RLS via user; operational table may remain service-managed |
| data_subject_requests | User/privacy request | RLS via requesting user/profile tenant |
| deletion_queue | User/content deletion | RLS/service workflow via resource owner tenant |
| education_history | `profile_id`/`user_id` | RLS via profile tenant |
| email_action_tokens | User/email action | RLS/service-only; tenant derived from target user |
| email_consent_audit | User consent | RLS via profile tenant |
| email_preferences | `user_id` | RLS via profile tenant |
| job_alerts | `user_id` | RLS via profile tenant |
| mentee_profiles | `user_id` | RLS via profile tenant |
| mentees | `user_id` | RLS via profile tenant |
| mentor_availability | Mentor user/profile | RLS via mentor profile tenant |
| mentor_calendar_auth | Mentor user/profile | RLS via mentor profile tenant; secrets must not be exposed |
| mentor_profiles | `user_id` | RLS via profile tenant |
| mentors | `user_id` | RLS via profile tenant |
| mentorship_requests | Mentor and mentee profiles | RLS via both participants' profile tenants |
| notification_preferences | Existing `tenant_id` plus `user_id` | RLS via user and tenant consistency |
| password_reset_tokens | User/account | Service-only; tenant derived from user |
| privacy_consents | User consent | RLS via profile tenant |
| privacy_incidents | Affected user/profile | RLS via incident scope; platform owner access only for sensitive cases |
| profile_achievements | `profile_id` | RLS via profile tenant |
| profile_bookmarks | User and target profile | RLS via owner profile tenant; cross-tenant decision needed |
| profile_degrees | `profile_id` | RLS via profile tenant |
| profile_views | Viewer/target profile | RLS via target/actor tenant and privacy policy |
| profiles | Existing NOT NULL `tenant_id` | Core tenant boundary source |
| push_mock_outbox | User notification outbox | Service/dev-only; tenant via target user |
| push_tokens | User/device token | RLS via owning user; never expose token broadly |
| reported_messages_archived | Reporter/message participants | RLS via message tenant and reporter profile |
| resume_profiles | `profile_id`/user | RLS via profile tenant |
| revoked_sessions | User/session | Service-only; tenant via user profile |
| security_question_attempts | User/account | RLS via user; rate-limit sensitive |
| security_questions | User/account | RLS via user; consider auth-private handling |
| sessions_history | Mentor/mentee profiles | RLS via relationship participants' tenant |
| social_links | `profile_id` | RLS via profile tenant |
| student_placement_profiles | `profile_id` | RLS via profile tenant |
| telegram_verification_tokens | `user_id` | RLS via user; token secret handling |
| user_2fa_settings | User/account | RLS via user; auth-sensitive |
| user_activity_logs | `user_id` | RLS via profile tenant |
| user_data_deletion_requests | `user_id` | RLS via user/profile tenant |
| user_data_exports | `user_id` | RLS via user/profile tenant |
| user_feedback_archived | `user_id` | RLS via profile tenant |
| user_invitations | Invited/created user | RLS via tenant invitation decision |
| user_rate_limits | User | RLS/service-only via user |
| user_resumes | `user_id` | RLS via profile tenant |
| user_roles | User/profile role mapping | Deprecated path; migrate to tenant/platform memberships |
| user_warnings | Target user | RLS via target profile tenant and admin permission |
| whatsapp_mock_outbox | Target user | Service/dev-only; tenant via user |

## Tier 4 - Global / Platform Catalogs and Operational Tables

These should not receive tenant ownership by default. They need platform-only writes, limited reads, and clear separation from tenant data.

| Table | Global reason | Phase 1 action |
|---|---|---|
| _migration_staging | Migration/internal staging | Remove/archive or enable locked-down RLS before production hardening |
| admin_invalid_degree_programs_audit | Global catalog/data quality audit | Keep platform-only |
| ai_rate_limit_windows | Platform rate limiting | Keep global/service-managed |
| api_versions | Platform API catalog | Keep global |
| auth_config | Platform auth config | Keep global/platform-owner controlled |
| consent_versions | Published legal consent versions | Keep global |
| contact_submissions | Public sales/contact inbox | Keep platform-owned unless tenant-specific contact pages are added |
| cookie_consent_logs | Anonymous/public consent telemetry | Keep global with retention policy |
| cron_execution_log | Platform job execution | Keep global |
| data_validation_runs | Platform data validation | Keep global |
| degree_programs | Academic catalog template | Keep global template; tenant programs use `programs` |
| degrees | Academic catalog template | Keep global |
| email_rate_limits | Platform email throttle | Keep global/service-managed |
| email_suppression | Platform suppression list | Keep global; privacy-sensitive |
| email_template_versions | Platform template versioning | Keep global unless tenant-specific templates are later added |
| email_templates | Platform email templates | Keep global; tenant overrides should be separate |
| email_webhook_events | Provider webhook events | Keep global/service-managed |
| environment_marker | Environment metadata | Keep global |
| feature_catalog | Platform feature registry | Keep global |
| feature_dependencies | Platform feature graph | Keep global |
| feature_flags | Global flags | Keep global; tenant overrides already separate |
| feature_role_permissions | Platform feature permissions | Keep global |
| group_rate_limits | Platform/group throttle | Keep global/service-managed |
| ip_rate_limits | Platform throttle | Keep global |
| mentorship_rate_limits | Platform/user throttle | Keep global/service-managed |
| module_templates | Platform implementation templates | Keep global |
| news_categories | Platform category catalog | Keep global unless colleges need custom categories |
| notification_provider_configs | Provider config | Keep global/platform-controlled |
| package_features | Package-feature mapping | Keep global |
| packages | Billing package catalog | Keep global |
| payment_rate_limits | Platform payment throttle | Keep global |
| payment_settings | Payment gateway config | Keep global for now; tenant payment accounts require separate design |
| permissions | Permission catalog | Keep global |
| profile_field_templates | Platform profile field templates | Keep global; tenant applied fields belong in tenant config |
| rate_limit_buckets | Platform throttle | Keep global |
| registration_rate_limits | Platform registration throttle | Keep global |
| retention_policies | Platform/legal retention catalog | Keep global with tenant policy references later |
| role_permissions | Role-permission mapping | Keep global role catalog |
| roles | Role catalog | Keep global; do not use for platform membership directly |
| smtp_settings | Platform SMTP config | Keep global/platform-owner controlled |
| sso_provider_configs | SSO provider config | Keep global until tenant SSO is designed |
| sub_processors | Legal/compliance vendor list | Keep global |
| support_articles | Platform knowledge base | Keep global unless tenant KB is added |
| template_packs | Platform setup templates | Keep global |
| tenant_customizations | Tenant control plane | Keep as control-plane tenant table |
| tenant_entitlements | Tenant control plane | Keep as control-plane tenant table |
| tenant_feature_flags | Tenant control plane | Keep as control-plane tenant table |
| tenant_invitations | Tenant control plane | Keep as control-plane tenant table |
| tenant_memberships | Tenant control plane | Keep as control-plane tenant table |
| tenants | Tenant control plane root | Keep as control-plane root |

## Special Handling Gates Before Phase 1

1. **Audit model:** do not patch `admin_actions` table-by-table. Create canonical `audit_events` or make `activity_events` the explicit canonical contract, then migrate legacy audit tables intentionally.
2. **Tenant defaults:** nullable `tenant_id` with default tenant UUID is acceptable for single-tenant transition only. Phase 1 must backfill and then remove ambiguity table by table.
3. **Profiles are the root user boundary:** `profiles.tenant_id` is currently the only NOT NULL tenant column. Tier 3 policies must derive tenant through this table.
4. **Control plane stays separate:** `tenants`, `tenant_memberships`, entitlements, feature catalogs, packages, roles, and permissions are not ordinary tenant business data.
5. **Departments/programs decision:** I classified `departments` and `programs` as tenant-owned because colleges define their own organization and academic structures. Keep `degrees` and `degree_programs` global templates.
6. **Legacy duplicates need decisions:** `activity_log` vs `activity_logs`, `notification_audit` vs `notification_audit_log`, `group_members` vs `group_memberships`, `dm_threads` vs `conversations`, and `mentorships` vs `mentorship_relationships` should not all become permanent first-class models without cleanup decisions.

## Phase 1 Recommendation

Start with the highest-blast-radius roots:

1. `profiles`, `tenant_memberships`, `tenants`, and tenant resolver functions
2. Tier 1 roots with live rows: `jobs`, `placement_drives`, `groups`, `conversations`, `notifications`, `companies`, `events`
3. Tier 2 children attached to those roots
4. Tier 3 user/profile tables
5. Audit/support canonicalization
6. Legacy/zero-row cleanup decisions

Do not enable `multi_tenant_enabled` until the Tier 1 roots and their highest-volume Tier 2 children have tenant-safe RLS verified against at least two tenants.
