# Forge Schema Build Order

Apply in this exact sequence. Do not reorder; later files depend on earlier catalog, type, and core table definitions.

| # | File | Purpose |
|---|------|---------|
| 1 | `000_bootstrap_core.sql` | Schema creation, enums, core identity/auth/membership/permission/entitlement/audit tables, canonical authorization helpers |
| 2 | `000_catalog_seed.sql` | Seed canonical catalogs (tenants, roles, permissions, features, packages, entitlement defaults) |
| 3 | `000_rls_baseline.sql` | Row-level security policies for core tables |
| 4 | `000b_product_root_tables.sql` | Product-domain root tables (events, jobs, groups, etc.) |
| 5 | `001_module_identity_admin.sql` | Identity, admin, tenant invitation modules |
| 6 | `002_module_alumni_directory.sql` | Alumni directory tables and policies |
| 7 | `003_module_groups_community.sql` | Groups and community tables |
| 8 | `004_module_events.sql` | Events module |
| 9 | `005_module_jobs_placements.sql` | Jobs and placements module |
| 10 | `006_module_mentorship.sql` | Mentorship module |
| 11 | `007_module_messaging.sql` | Messaging module |
| 12 | `008_module_notifications.sql` | Notifications module |
| 13 | `009_module_imports.sql` | Import/export module |
| 14 | `010_module_global_catalogs.sql` | Global catalog tables |
| 15 | `011_module_audit_support.sql` | Audit and support session tables |
| 16 | `012_forge_indexes.sql` | Performance indexes |
| 17 | `013_module_feature_flags.sql` | Feature flag tables and seed |
| 18 | `014_module_service_logs.sql` | Service logging tables |
| 19 | `015_module_product_gaps.sql` | Product gap fill tables and seed |
| 20 | `015b_fix_news_children.sql` | News child table fixes |
| 21 | `016_module_rate_limiting.sql` | Rate limiting tables |
| 22 | `016b_rate_limit_user_id_text.sql` | Rate limit user_id text fix |
| 23 | `016c_profile_whatsapp_fields.sql` | Profile WhatsApp fields |
| 24 | `016d_oauth_tokens.sql` | OAuth token tables |
| 25 | `016e_set_own_role.sql` | Self-service role selection (updates `tenant_memberships.tenant_role`) |
| 26 | `017_module_smtp.sql` | SMTP module |
| 27 | `017b_smtp_policy_fix.sql` | SMTP policy fixes |
| 28 | `017c_is_admin_like.sql` | `is_admin_like()` canonical helper |
| 29 | `017d_revoke_anon_trigger.sql` | Revoke anon trigger grants |
| 30 | `017e_drop_duplicate_indexes.sql` | Drop duplicate indexes |
| 31 | `017f_unindexed_fk_indexes.sql` | Add unindexed FK indexes |
| 32 | `018_mentorship_requests_compat.sql` | Mentorship request compat |
| 33 | `019_module_news_rpc.sql` | News module RPCs |
| 34 | `019b_revoke_anon_mentorship_trigger.sql` | Mentorship trigger anon revoke |
| 35 | `019c_get_current_user_flags.sql` | Current user flags helper |
| 36 | `020_email_trigger_helpers.sql` | Email trigger helpers |
| 37 | `020b_email_triggers.sql` | Email triggers |
| 38 | `020c_email_service_role_policies.sql` | Email service role policies |
| 39 | `020d_email_preferences_rls.sql` | Email preferences RLS |
| 40 | `021_infrastructure_tables.sql` | Infrastructure tables |
| 41 | `021b_email_action_token_policy.sql` | Email action token policies |
| 42 | `021c_job_approval_rpc.sql` | Job approval RPCs |
| 43 | `021d_send_event_reminders.sql` | Event reminder RPCs |
| 44 | `021e_recommend_mentors_for_user.sql` | Mentor recommendation RPC |
| 45 | `021f_notification_security_rpcs.sql` | Notification security RPCs |
| 46 | `021g_recommend_mentors_for_user_v2.sql` | Mentor recommendation v2 |
| 47 | `021h_get_my_profile_full.sql` | Get full profile RPC |
| 48 | `021i_notification_user_rpc.sql` | Notification user RPC |
| 49 | `021j_news_comment_rate_limit.sql` | News comment rate limit |
| 50 | `021k_foundational_compat_functions.sql` | Foundational compatibility functions |
| 51 | `021l_lookup_profiles_by_email.sql` | Profile lookup by email |
| 52 | `021m_check_rate_limit.sql` | Rate limit check RPC |
| 53 | `021n_get_jobs_public_v5.sql` | Public jobs query v5 |
| 54 | `021o_get_job_details.sql` | Job details query |
| 55 | `021p_get_expired_jobs_admin.sql` | Expired jobs admin query |
| 56 | `021q_get_my_expired_jobs.sql` | My expired jobs query |
| 57 | `021r_job_apply.sql` | Job apply RPC |
| 58 | `021s_alumni_referrals_forge.sql` | Alumni referrals |
| 59 | `021u_fix_rls_initplan.sql` | RLS init plan fixes |
| 60 | `021v_groups_foundational_compat.sql` | Groups foundational compat |
| 61 | `021w_groups_core_lifecycle_forge.sql` | Groups core lifecycle |
| 62 | `021x_groups_invite_approve_moderation_forge.sql` | Groups invite/approve/moderation |
| 63 | `021y_groups_posts_comments_compat_forge.sql` | Groups posts/comments compat |
| 64 | `021z_groups_polls_resources_compat_forge.sql` | Groups polls/resources compat |
| 65 | `022a_groups_campaigns_forge.sql` | Groups campaigns |
| 66 | `022b_groups_admin_review_forge.sql` | Groups admin review |
| 67 | `023_domain_tables_missing.sql` | Auto-generated tables for public tables missing in forge |
| 68 | `024_domain_tables_missing_indexes.sql` | Indexes for domain tables |
| 69 | `025_tenant_id_backfill.sql` | Tenant_id backfill for copied tables |
| 70 | `026_retire_feature_role_permissions.sql` | Migrate feature_role_permissions to feature_permission_requirements |
| 71 | `027_service_role_schema_grant.sql` | Service role grants |
| 72 | `028_forge_grants.sql` | Final role grants and anon revokes |

**Post-build verification:**
- `SELECT * FROM v_ssot_invariant_status` (to be created after build)
- `supabase/scripts/db_health_check.sql` with `db_health.target_schema = 'forge'`
- `supabase/scripts/two_tenant_isolation_tests.sql`
