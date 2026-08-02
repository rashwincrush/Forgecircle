# HANDOFF PACKET: ForgeCircle Multi-Tenant Security Hardening Campaign

**Date:** 2026-07-22  
**Branch:** `agent/PROJ-FORGECIRCLE/WO-FORGECIRCLE-001-self-serve-template`  
**Last commit:** `629dfe2a` — Fix 4 NULL with_check policies from Chunk 13A (P16 pattern)  
**Jira project:** CIRCLE (cloudId: `063efb93-c1b5-4b1f-b7f1-8b69be52ca2f`)  
**Supabase project:** ForgeCircle (MCP server name: `ForgeCircle`)

---

## 1. CAMPAIGN OVERVIEW

The campaign is tenant-scoping every table in the ForgeCircle Supabase database for multi-tenant isolation. The approach: add `tenant_id` column, backfill from parent FKs, apply RESTRICTIVE `tenant_scope` RLS policies, and make `SECURITY DEFINER` functions tenant-aware.

### Key infrastructure (already in place)
- `current_tenant_id()` function — reads tenant from JWT claim `tenant_id` or falls back to `tenant_memberships` table
- `is_platform_admin()` function — returns true for super_admin role
- `tenant_memberships` table — maps users to tenants (user_id, tenant_id, is_active, is_default)
- `profiles.tenant_id` — the primary tenant anchor for most backfills

---

## 2. COMPLETED CHUNKS (Chunks 1-18)

### Chunks 1-8 (Earlier sessions — SECURITY DEFINER function hardening)
These chunks focused on making existing SECURITY DEFINER functions tenant-aware via `current_tenant_id()` filters in their SQL bodies. No new columns or RLS policies — just function-level tenant guards.

| Chunk | Commit | Description |
|-------|--------|-------------|
| 1 | (early) | Initial tenant infrastructure setup |
| 2 | `e7dec9a7` | Tenant-scope directory views and public job feed RPCs |
| 3 | `d48408e7` | Harden alerts, alumni giving, placement summary RPCs |
| 4 | `7499fd43` | Harden messaging, profile analytics, news, directory, applications |
| 5 | `ad0bbf9d` | Harden remaining high-risk SECURITY DEFINER RPCs and helpers |
| 6 | `42b83951` | Tenant-scope job application lifecycle mutators |
| 7 | `c533d3b6` | Tenant-scope events, group invites, notifications, audit helpers |
| 8 | `fc2e6954` | Tenant-scope reports, campaigns, payments, moderation mutators |

### Chunks 9-12 (Table-level tenant_id + PERMISSIVE per-command RLS)
These chunks added `tenant_id` to core tables and applied PERMISSIVE per-command RLS policies (e.g., `jobs_tenant_select`, `jobs_tenant_insert`). This is a weaker pattern than RESTRICTIVE — it can be bypassed if another PERMISSIVE policy grants broader access.

| Chunk | Commit | Jira | Tables | RLS Pattern |
|-------|--------|------|--------|------------|
| 9 | `27b71d39` | CIRCLE-311 | jobs, job_applications, export_requests, export_audit_logs | PERMISSIVE per-command |
| 9b | `76a42387` | (reports) | (report artifacts) | N/A |
| 10 | `24dc0542` | CIRCLE-312 | SQL VIEWs: v_jobs_feed_inr, placement_funnel_mv, directory_profiles_public | View-level tenant filter |
| 11 | `12c41345` | CIRCLE-313 | companies, support_tickets | PERMISSIVE per-command |
| 12 | `8c683556` | CIRCLE-314 | mentorship_requests, mentorship_relationships, mentorship_sessions, connections | PERMISSIVE per-command |

### Chunks 13A-18 (Table-level tenant_id + RESTRICTIVE tenant_scope RLS)
These chunks used the stronger RESTRICTIVE `tenant_scope` FOR ALL pattern with both USING and WITH CHECK.

| Chunk | Commit | Jira | Tables | RLS Pattern |
|-------|--------|------|--------|------------|
| 13A | `e5bcdfb4` | CIRCLE-301 to CIRCLE-310 | groups, group_members, group_posts, group_comments | RESTRICTIVE tenant_scope |
| 14 | `c9f86f81` | CIRCLE-315 | group_invitations, group_polls, group_poll_options, group_poll_votes, group_documents, group_resources, group_membership_audit, group_document_pins, group_post_reactions, group_post_reports_archived, group_rate_limits (11 tables) | RESTRICTIVE tenant_scope |
| 15 | `365b13e0` | CIRCLE-316 | user_activity_logs, profile_approval_log, profile_bookmarks, profile_approval_audit, user_roles, security_questions, revoked_sessions, telegram_verification_tokens, dashboard_preferences, profile_views, user_resumes, achievements, account_deletion_requests, blocked_user_actions_log, clarification_requests, avatar_upload_log, education_history (17 tables) | RESTRICTIVE tenant_scope |
| 16 | `bb0ce6f2` | CIRCLE-317 | conversation_participants, dm_participants, dm_messages, support_ticket_messages, support_ticket_status_history (5 tables) | RESTRICTIVE tenant_scope |
| 17 | `356703c8` | CIRCLE-318 | job_bookmarks, mentor_profiles, mentors, company_team_members, application_insights, alert_transition_suggestions, user_2fa_settings, placement_eligibility_rules, placement_eligibility_overrides, group_campaigns (10 tables) | RESTRICTIVE tenant_scope |
| 18 | `a968fb9b` | CIRCLE-319 | email_rate_limits, notification_digest_queue, email_templates, email_suppression, email_consent_audit, notification_delivery_log, notification_provider_configs, smtp_settings, email_action_tokens, email_template_versions, email_preferences (11 tables) | RESTRICTIVE tenant_scope |

### Validation fix (this session)
| Fix | Commit | Description |
|-----|--------|-------------|
| 13A with_check | `629dfe2a` | Fixed 4 NULL with_check policies (groups, group_members, group_posts, group_comments) — P16 pattern where FOR ALL had USING but no WITH CHECK |

---

## 3. CURRENT DB STATE (verified 2026-07-22)

| Metric | Count |
|--------|-------|
| Tables with `tenant_id` column | 120 |
| RESTRICTIVE `tenant_scope` RLS policies | 58 |
| Tenant-aware SECURITY DEFINER functions | 137 |
| db_health_check.sql | 10/10 PASS |
| Tables still lacking `tenant_id` | ~90 (excluding system tables) |

### db_health_check.sql (10 invariants — all PASS)
1. `auth_rls_initplan` — 0 (no direct auth.uid() in policy quals)
2. `multiple_permissive` — 50 (≤73 threshold)
3. `no_primary_key` — 0
4. `unindexed_fk` — 0
5. `duplicate_index` — 0
6. `anon_executable_sd` — 0 (no anon-callable SECURITY DEFINER functions)
7. `anon_executable_non_sd` — 0 (no anon-callable non-SD functions)
8. `rls_enabled_no_policy` — 0
9. `for_all_missing_using` — 0
10. `placement_officer_in_is_admin_like` — 1 (present)

---

## 4. JIRA TRACKING (CIRCLE project)

All 19 `devin-chain` labeled issues (CIRCLE-301 to CIRCLE-319), all status Done.

| Key | Chunk | Summary | Description Accuracy |
|-----|-------|---------|---------------------|
| CIRCLE-301 | 13A | P7b — Groups tenant ownership and RLS | Accurate + comment added about with_check fix |
| CIRCLE-302 to CIRCLE-310 | 13A sub-tasks | Groups domain sub-tasks (add tenant_id, backfill, RLS, tests, health check) | Accurate |
| CIRCLE-311 | 9 | Jobs + exports/deletion tenant scope | Corrected (was inaccurate about RESTRICTIVE) |
| CIRCLE-312 | 10 | View tenant scope | Corrected (was inaccurate — SQL VIEWs not tables) |
| CIRCLE-313 | 11 | Company/support tenant scope | Corrected (was inaccurate about RESTRICTIVE) |
| CIRCLE-314 | 12 | Mentorship/connections tenant scope | Corrected (was inaccurate about RESTRICTIVE) |
| CIRCLE-315 | 14 | Groups sub-tables tenant scope | Corrected (was inaccurate — removed non-existent tables) |
| CIRCLE-316 | 15 | User profile and activity tables tenant scope | Accurate |
| CIRCLE-317 | 16 | Messaging/DM and support ticket sub-tables tenant scope | Accurate |
| CIRCLE-318 | 17 | Job/mentorship/placement extended tables tenant scope | Accurate |
| CIRCLE-319 | 18 | Email/notification system tables tenant scope | Accurate |

---

## 5. WHERE TO START NEXT

### Remaining tables without tenant_id (~90 tables, grouped by domain)

| Domain | Tables | Priority | Notes |
|--------|--------|----------|-------|
| **RBAC/Feature system** | roles, permissions, role_permissions, feature_catalog, feature_dependencies, feature_flags, feature_role_permissions, packages, package_features | HIGH | Core security infrastructure. These may be platform-level (shared across tenants) or need per-tenant overrides. `tenant_feature_flags` and `tenant_entitlements` already have tenant_id — these may be the tenant-scoped versions. |
| **Mentorship extended** | mentee_profiles, mentees, mentor_availability, mentor_calendar_auth, mentorship_appointments, mentorship_feedback, mentorship_goals, mentorship_messages, mentorship_plans, mentorship_progress, mentorship_session_feedback | HIGH | 11 tables. Backfill from user_id → profiles.tenant_id or mentorship_relationships.tenant_id. |
| **Events** | event_attendees, event_feedback, event_groups, event_payment_records, event_payment_settings, event_rsvps | HIGH | 6 tables. Backfill from event_id → events.tenant_id or user_id → profiles.tenant_id. |
| **Jobs extended** | job_alerts, job_alert_matches, job_application_audit, job_offer_responses, offer_letters | MEDIUM | 5 tables. Backfill from job_id → jobs.tenant_id or user_id → profiles.tenant_id. |
| **News/Content** | news_categories, news_comments, news_views | MEDIUM | 3 tables. news_comments backfill from user_id → profiles.tenant_id. |
| **Notification extended** | email_webhook_events, notification_digests, notification_events, push_mock_outbox, push_tokens | MEDIUM | 5 tables. push_tokens backfill from user_id → profiles.tenant_id. |
| **Privacy/Consent** | consent_versions, cookie_consent_logs, data_subject_requests, privacy_consents, privacy_incidents, retention_policies, sub_processors | MEDIUM | 7 tables. Some may be platform-level (retention_policies, sub_processors). |
| **Rate limiting** | dashboard_rate_limits, ip_rate_limits, payment_rate_limits, rate_limit_buckets, registration_rate_limits, user_rate_limits | MEDIUM | 6 tables. Backfill from user_id → profiles.tenant_id or bucket_key. |
| **Profile extended** | profile_achievements, profile_degrees, profile_field_templates, resume_profiles, social_links | MEDIUM | 5 tables. Backfill from user_id/profile_id → profiles.tenant_id. |
| **Alumni giving** | alumni_giving_audit_events, alumni_giving_contributions, alumni_giving_item_links, alumni_giving_recurring_schedules, alumni_referrals, campaign_contributions | MEDIUM | 6 tables. `alumni_giving_items` already has tenant_id. |
| **Support extended** | support_article_feedback, support_articles, support_search_logs | LOW | 3 tables. May be platform-level. |
| **Templates** | template_approvals, template_pack_items, template_packs | LOW | 3 tables. May be platform-level. |
| **Auth/Security** | auth_config, auth_deletion_queue, password_reset_tokens, security_question_attempts, sessions_history, sso_provider_configs | LOW | 6 tables. Some are Supabase auth-adjacent. |
| **Deletion/Export** | deletion_queue, user_data_deletion_requests, user_data_exports | LOW | 3 tables. user_data_deletion_requests has user_id-based RLS but no tenant_id. |
| **Groups extended** | group_memberships, networking_group_members | LOW | 2 tables. May be legacy/unused. |
| **Import/Data** | data_validation_runs | LOW | 1 table. |
| **Tenant system** | tenants | N/A | The tenants table itself — by definition has no tenant_id (it IS the tenant). |
| **Other** | admin_invalid_degree_programs_audit, ai_rate_limit_windows, avatar_oauth_backup, calendar_consent_audit, contact_submissions, conversation_members, degree_programs, degrees, employer_pipeline_stages, module_templates, payment_settings, reported_messages_archived, student_placement_profiles, user_feedback_archived, user_invitations, user_warnings | LOW | 16 tables. Various — some may be platform-level, some legacy. |
| **Mock/Test** | whatsapp_mock_outbox, push_mock_outbox | SKIP | Test infrastructure — skip. |

### Recommended next chunk: Chunk 19 — Mentorship extended (11 tables)

**Why:** The mentorship domain has the most remaining tables (11), they all have clear user_id FKs for backfilling, and the mentorship core tables (mentorship_requests, mentorship_relationships, mentorship_sessions) are already tenant-scoped from Chunk 12. This is the highest-impact next chunk.

**Tables:** mentee_profiles, mentees, mentor_availability, mentor_calendar_auth, mentorship_appointments, mentorship_feedback, mentorship_goals, mentorship_messages, mentorship_plans, mentorship_progress, mentorship_session_feedback

**Backfill strategy:**
- `mentee_profiles`, `mentees`: user_id → profiles.tenant_id
- `mentor_availability`, `mentor_calendar_auth`: mentor_id → profiles.tenant_id (or mentors.tenant_id)
- `mentorship_appointments`, `mentorship_feedback`, `mentorship_goals`, `mentorship_messages`, `mentorship_plans`, `mentorship_progress`, `mentorship_session_feedback`: relationship_id → mentorship_relationships.tenant_id or user_id → profiles.tenant_id

### After Chunk 19, recommended order:
1. **Chunk 20: Events** (6 tables) — event_attendees, event_feedback, event_groups, event_payment_records, event_payment_settings, event_rsvps
2. **Chunk 21: Jobs extended** (5 tables) — job_alerts, job_alert_matches, job_application_audit, job_offer_responses, offer_letters
3. **Chunk 22: RBAC/Feature system** (9 tables) — needs careful analysis: which are platform-level vs tenant-scoped
4. **Chunk 23: News/Content** (3 tables)
5. **Chunk 24: Notification extended** (5 tables)
6. **Chunk 25: Privacy/Consent** (7 tables)
7. **Chunk 26: Rate limiting** (6 tables)
8. **Chunk 27: Profile extended** (5 tables)
9. **Chunk 28: Alumni giving** (6 tables)
10. **Chunk 29: Support/Templates/Auth/Deletion** (lower priority, ~15 tables)
11. **Chunk 30: Other/misc** (remaining tables, needs triage)

---

## 6. MIGRATION WORKFLOW (locked process)

Every chunk follows this exact sequence:

1. **Discover:** Query `information_schema.columns` for tables without `tenant_id`, check `pg_policies` for RLS gaps, find SECURITY DEFINER functions that INSERT into target tables
2. **Propose:** Plan tenant_id addition, backfill strategy (parent FK → tenant_id), index, RESTRICTIVE RLS, function modifications
3. **Review:** Run security personas (SecurityAudit, DatabaseRLS, GapHunter, MultiTenantNoiseComplainer) to identify P0/P1 issues
4. **Plan:** Execute 3-part migration via `apply_migration` MCP:
   - Part 1: Add tenant_id column + backfill + NOT NULL + DEFAULT + indexes
   - Part 2: RESTRICTIVE tenant_scope RLS policies (USING + WITH CHECK)
   - Part 3: Make SECURITY DEFINER functions tenant-aware
5. **Verify:** Run `db_health_check.sql` (10 invariants) + smoke test (cross-tenant write denial)
6. **Archive:** Move migration file to `supabase/migrations_legacy_archived/`, update `supabase/applied_migrations_log.sql`
7. **Jira:** Create CIRCLE issue with accurate description, transition to Done
8. **Commit + push**

### RLS policy pattern (RESTRICTIVE — use for all new chunks)
```sql
CREATE POLICY {table}_tenant_scope ON public.{table}
  AS RESTRICTIVE FOR ALL
  USING ((tenant_id = current_tenant_id()) OR is_platform_admin())
  WITH CHECK ((tenant_id = current_tenant_id()) OR is_platform_admin());
```

**IMPORTANT:** Always include BOTH `USING` and `WITH CHECK`. Missing `WITH CHECK` is the P16 pattern — it leaves INSERT/UPDATE unprotected on the write side.

### Backfill pattern
```sql
-- Add column (nullable first)
ALTER TABLE public.{table} ADD COLUMN IF NOT EXISTS tenant_id uuid;

-- Backfill from parent FK
UPDATE public.{table} t SET tenant_id = p.tenant_id
FROM public.profiles p WHERE t.user_id = p.id AND t.tenant_id IS NULL;

-- Fallback to default tenant for any remaining NULL
UPDATE public.{table} SET tenant_id = '00000000-0000-0000-0000-000000000001' WHERE tenant_id IS NULL;

-- Set NOT NULL + DEFAULT
ALTER TABLE public.{table} ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.{table} ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Index
CREATE INDEX IF NOT EXISTS idx_{table}_tenant_id ON public.{table} (tenant_id);
```

---

## 7. KEY TECHNICAL DECISIONS

1. **Default tenant UUID:** `00000000-0000-0000-0000-000000000001` — used for platform-level config tables and as fallback for rows that can't be backfilled from parent FKs.

2. **PERMISSIVE vs RESTRICTIVE RLS:** Chunks 9-12 used PERMISSIVE per-command policies (e.g., `jobs_tenant_select`). Chunks 13A-18 use RESTRICTIVE `tenant_scope` FOR ALL. RESTRICTIVE is stronger — it can't be bypassed by other PERMISSIVE policies. All future chunks should use RESTRICTIVE.

3. **Platform-level tables:** Some tables (smtp_settings, email_templates, notification_provider_configs, email_rate_limits) were backfilled to the default tenant because they're platform-level config. If per-tenant config is needed later, these can be split.

4. **SECURITY DEFINER functions:** Functions that INSERT into tenant-scoped tables must set `tenant_id = current_tenant_id()` on INSERT. Functions that SELECT from tenant-scoped tables must filter by `tenant_id = current_tenant_id()`.

5. **db_health_check.sql:** Always verify with this script (in `supabase/scripts/`), NOT `get_advisors()` MCP tool (stale cache, false positives).

---

## 8. IMPORTANT FILES

| File | Purpose |
|------|---------|
| `supabase/applied_migrations_log.sql` | Append-only log of all applied migrations with descriptions |
| `supabase/scripts/db_health_check.sql` | 10-invariant verification script (source of truth) |
| `supabase/migrations_legacy_archived/` | Archived migration files (after apply + verify) |
| `supabase/migrations/README_ACTIVE_CHAIN.md` | Active migration chain for fresh local resets |
| `AGENTS.md` | Project rules, CI/CD info, migration workflow |
| `.devin/rules/forgerouter-core.md` | Forge OS operating system rules |

---

## 9. HOW TO CONTINUE IN A NEW CHAT

### Starter prompt for the new chat:
```
I'm continuing the ForgeCircle multi-tenant security hardening campaign.

Context: We've completed Chunks 1-18, tenant-scoping 120 tables with tenant_id columns,
58 RESTRICTIVE tenant_scope RLS policies, and 137 tenant-aware SECURITY DEFINER functions.
db_health_check.sql passes 10/10. All work is tracked in Jira (CIRCLE-301 to CIRCLE-319, all Done).

The full handoff packet is at: /Users/ashwin/Desktop/AI Projects/ForgeCircle/supabase/migrations_legacy_archived/HANDOFF_PACKET_chunk18.md

Next step: Chunk 19 — Tenant-scope 11 mentorship extended tables:
mentee_profiles, mentees, mentor_availability, mentor_calendar_auth,
mentorship_appointments, mentorship_feedback, mentorship_goals,
mentorship_messages, mentorship_plans, mentorship_progress,
mentorship_session_feedback

Follow the locked migration workflow:
1. Discover (query DB for schema, RLS gaps, SECURITY DEFINER functions)
2. Propose (tenant_id + backfill + RESTRICTIVE RLS + function mods)
3. Review (security personas: SecurityAudit, DatabaseRLS, GapHunter)
4. Plan (3-part migration: schema+backfill, RLS, functions)
5. Verify (db_health_check.sql + smoke test)
6. Archive + update applied_migrations_log.sql
7. Create Jira issue (CIRCLE project, devin-chain label, transition to Done)
8. Commit + push

Use RESTRICTIVE tenant_scope FOR ALL with BOTH USING and WITH CHECK.
Use the ForgeCircle MCP server for apply_migration and execute_sql.
```

### MCP servers needed:
- `ForgeCircle` (Supabase) — for `apply_migration` and `execute_sql`
- `atlassian` — for Jira issue creation (use REST API for bulk, MCP for single)

### Credentials:
- Jira: `~/.atlassian_credentials` (email line 1, API token line 2)
- Supabase: via MCP server (already configured)

---

## 10. KNOWN ISSUES & RISKS

1. **Chunks 9-12 use PERMISSIVE RLS** — weaker than RESTRICTIVE. If a future PERMISSIVE policy grants broader access, it could bypass tenant isolation. Consider upgrading these to RESTRICTIVE in a future chunk.

2. **~90 tables still lack tenant_id** — see Section 5 for the full list grouped by domain.

3. **`user_data_deletion_requests`** has user_id-based RLS but no tenant_id — it's a gap from Chunk 9 that was noted but not fixed.

4. **Some tables may be platform-level** — RBAC tables (roles, permissions, feature_catalog) and privacy tables (retention_policies, sub_processors) may be intentionally shared across tenants. Need to analyze before adding tenant_id.

5. **Legacy tables** — `group_memberships`, `networking_group_members`, `conversation_members` may be unused legacy tables. Check if they have any rows before investing in tenant-scoping.

---

*Generated: 2026-07-22 | Handoff for Chunk 19+ continuation*
