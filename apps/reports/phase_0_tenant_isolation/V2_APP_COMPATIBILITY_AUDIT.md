# Stage 10 App Compatibility Audit: ForgeCircle V2 Tenant Reconstruction
**Report date:** auto-generated
**Scope:** Frontend (`apps/web/src`) and Edge Functions (`supabase/functions`) against the V2 `public` schema on `postgres@127.0.0.1:54322`.
**Status:** Open / pre-cutover
> This report is split into three files for readability:
> - `V2_APP_COMPATIBILITY_AUDIT.md` (this file): summary, methodology, top files, compatibility views, rollback notes.
> - `V2_APP_COMPATIBILITY_AUDIT_FINDINGS.md`: detailed per-file findings table.
> - `V2_APP_COMPATIBILITY_AUDIT_SCHEMA.md`: full V2 schema inventory (tables, columns, enums, policies, functions).

## Executive Summary
- **Total findings:** 1029
- **P0 (migration/cutover blocker):** 853
- **P1 (deprecated but may still work):** 169
- **P2 (cleanup):** 7
- **Source files with findings:** 248 of 638 scanned
- **V2 public tables:** 109
- **V2 public columns:** 988 (see schema appendix)
- **V2 public functions:** 30
- **V2 RLS policies:** 1040 (see schema appendix)

### Top 10 Files to Fix
| Rank | File | Findings | P0 | P1 | P2 |
|------|------|----------|----|----|----|
| 1 | `apps/web/src/api/placementApi.js` | 53 | 46 | 6 | 1 |
| 2 | `apps/web/src/utils/supabase.js` | 48 | 41 | 7 | 0 |
| 3 | `apps/web/src/api/groups.js` | 39 | 36 | 2 | 1 |
| 4 | `apps/web/src/api/alumniGiving.js` | 23 | 22 | 0 | 1 |
| 5 | `apps/web/src/pages/AdminWorklistPage.jsx` | 18 | 13 | 5 | 0 |
| 6 | `supabase/functions/admin-narrative/index.ts` | 18 | 15 | 3 | 0 |
| 7 | `apps/web/src/api/dm.js` | 16 | 11 | 5 | 0 |
| 8 | `apps/web/src/api/admin.js` | 14 | 14 | 0 | 0 |
| 9 | `supabase/functions/send-external-notification/index.ts` | 14 | 10 | 4 | 0 |
| 10 | `apps/web/src/api/news.js` | 13 | 11 | 2 | 0 |

### Key Risks
- Large surface of legacy role checks (`profiles.role`, `role === 'admin'`) will fail because V2 stores roles in `tenant_memberships` and `platform_memberships` and uses `tenant_role_enum` / `platform_role_enum`.
- Many frontend queries select/update columns that were removed during V2 normalization (e.g. `groups.is_private`, `groups.tags`, `profiles.role`, `jobs.min_salary`). These calls will return 400/422 errors after cutover.
- Dozens of RPCs called from the app (`create_group_and_add_admin`, `notify_user`, `get_directory_profiles_secure`, etc.) are not present in the V2 `public` function catalog.
- References to legacy/missing tables (`connections`, `mentors`, `alumni_directory_public`, `news_comments`, `resumes`, etc.) require either code rewrites or compatibility views.
- Direct `auth.uid()` usage and missing explicit `tenant_id` filters will bypass tenant-aware helpers and may leak data across tenants if RLS is not perfectly aligned.

## Methodology
1. Connected to the V2 Postgres instance (`127.0.0.1:54322`, `postgres`, `supabase_admin`) and exported:
   - `information_schema.tables` (public base tables + views)
   - `information_schema.columns` (public columns)
   - `pg_type`/`pg_enum` (public enums)
   - `pg_policies` (RLS policies)
   - `pg_proc` (public functions)
2. Scanned all `apps/web/src/**/*.{js,jsx,ts,tsx}` and `supabase/functions/**/*.{ts,js}` files.
3. Pattern-matched for:
   - `supabase.from('table')` references against the V2 table list.
   - Column usage in `.select()`, `.insert()`, `.update()`, `.eq()`, `.order()`, and other filter methods against V2 column lists.
   - `.rpc('name')` calls against the V2 function list.
   - Legacy role string literals (`'admin'`, `'super_admin'`) in role context.
   - Direct `auth.uid()` calls and missing `tenant_id` filters in query chains.
4. Findings were aggregated by file/issue and categorized as P0/P1/P2. Detailed results are in `V2_APP_COMPATIBILITY_AUDIT_FINDINGS.md`.

## V2 Schema Inventory Summary
- **Tables:** 109
- **Columns:** 988 across all tables
- **Enums:** 18 types, 103 values
- **Functions:** 30
- **RLS policies:** 1040
- Full inventory (tables, columns, enums, functions, RLS policies) is in `V2_APP_COMPATIBILITY_AUDIT_SCHEMA.md`.

### V2 Role Enums
The V2 role model is defined by `tenant_role_enum` and `platform_role_enum`.

**`tenant_role_enum`:**

| Value |
|-------|
| `tenant_owner` |
| `tenant_admin` |
| `placement_admin` |
| `placement_officer` |
| `alumni_admin` |
| `content_moderator` |
| `employer` |
| `mentor` |
| `alumni` |
| `student` |
| `member` |

**`platform_role_enum`:**

| Value |
|-------|
| `platform_owner` |
| `platform_admin` |
| `implementation_admin` |
| `support_admin` |
| `billing_admin` |
| `auditor` |

## Compatibility Views Needed
The following tables/views are referenced by the frontend/edge code but are **not present** in V2 `public` (or are deprecated). They will need either a compatibility view (read-only bridge), a rewrite to the V2 table, or a data migration.

| Missing/deprecated table/view | Suggested V2 replacement / view | Notes |
|-------------------------------|--------------------------------|-------|
| `account_deletion_requests` | Review V2 schema and rewrite query. | Missing / deprecated |
| `activity_events` | Review V2 schema and rewrite query. | Missing / deprecated |
| `activity_logs` | Review V2 schema and rewrite query. | Missing / deprecated |
| `admin_actions` | Use `audit_events` | Missing / deprecated |
| `admin_analytics_audit_log` | Review V2 schema and rewrite query. | Missing / deprecated |
| `admin_bell_notifications` | Review V2 schema and rewrite query. | Missing / deprecated |
| `admin_impersonation_sessions` | Create or use `support_access_sessions` | Missing / deprecated |
| `admin_worklist` | Review V2 schema and rewrite query. | Missing / deprecated |
| `ai_usage_logs` | Review V2 schema and rewrite query. | Missing / deprecated |
| `alert_transition_suggestions` | Review V2 schema and rewrite query. | Missing / deprecated |
| `alumni_directory_public` | Use `alumni_profiles` + `profiles` | Missing / deprecated |
| `alumni_giving_item_links` | Review V2 schema and rewrite query. | Missing / deprecated |
| `alumni_referrals` | Review V2 schema and rewrite query. | Missing / deprecated |
| `app_settings` | Use `tenant_customizations` | Missing / deprecated |
| `avatars` | Review V2 schema and rewrite query. | Missing / deprecated |
| `campaign_contributions` | Review V2 schema and rewrite query. | Missing / deprecated |
| `connections` | New V2 table or view over `profiles` + `tenant_memberships` networking graph | Missing / deprecated |
| `contact_submissions` | Review V2 schema and rewrite query. | Missing / deprecated |
| `content_approvals` | Use `template_approvals` | Missing / deprecated |
| `csv_files` | Review V2 schema and rewrite query. | Missing / deprecated |
| `directory_profiles_public` | Review V2 schema and rewrite query. | Missing / deprecated |
| `dm_messages` | Use `messages` | Missing / deprecated |
| `dm_participants` | Use `conversation_participants` | Missing / deprecated |
| `dm_threads` | Use `conversations` (or keep as V2 DM table, but migrate code) | Missing / deprecated |
| `email_consent_audit` | Review V2 schema and rewrite query. | Missing / deprecated |
| `email_logs` | Use `notification_delivery_log` | Missing / deprecated |
| `email_preferences` | Use `notification_preferences` | Missing / deprecated |
| `email_queue` | Use `notification_digest_queue` or `notification_events` | Missing / deprecated |
| `email_rate_limits` | Review V2 schema and rewrite query. | Missing / deprecated |
| `email_suppression` | Review V2 schema and rewrite query. | Missing / deprecated |
| `email_webhook_events` | Review V2 schema and rewrite query. | Missing / deprecated |
| `feature_flags` | Use `feature_catalog`/`tenant_customizations` | Missing / deprecated |
| `group_audit_log` | Review V2 schema and rewrite query. | Missing / deprecated |
| `group_avatars` | Use `groups`/`tenant_customizations` or storage | Missing / deprecated |
| `group_campaigns` | No V2 campaigns table; remove or create view | Missing / deprecated |
| `group_post_reports` | Review V2 schema and rewrite query. | Missing / deprecated |
| `group_rate_limits` | Review V2 schema and rewrite query. | Missing / deprecated |
| `logos` | Use `companies.logo_url` or storage | Missing / deprecated |
| `mentors` | Use `mentor_profiles` joined to `profiles` | Missing / deprecated |
| `message_attachments` | Review V2 schema and rewrite query. | Missing / deprecated |
| `news_comments` | No V2 news/comments table; remove or create view | Missing / deprecated |
| `privacy_incidents` | Review V2 schema and rewrite query. | Missing / deprecated |
| `profile_social_links` | Review V2 schema and rewrite query. | Missing / deprecated |
| `push_mock_outbox` | Review V2 schema and rewrite query. | Missing / deprecated |
| `reports` | Review V2 schema and rewrite query. | Missing / deprecated |
| `resumes` | Use `resume_profiles` or `user_resumes` | Missing / deprecated |
| `retention_policies` | Review V2 schema and rewrite query. | Missing / deprecated |
| `sessions_history` | Review V2 schema and rewrite query. | Missing / deprecated |
| `smtp_settings` | Review V2 schema and rewrite query. | Missing / deprecated |
| `tenant_entitlements` | Review V2 schema and rewrite query. | Missing / deprecated |
| `tenant_invitations` | Review V2 schema and rewrite query. | Missing / deprecated |
| `user_2fa_settings` | Review V2 schema and rewrite query. | Missing / deprecated |
| `user_activity_logs` | Review V2 schema and rewrite query. | Missing / deprecated |
| `user_data_exports` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_degree_department_groups` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_degrees` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_directory_connection_states` | Compatibility view over `profiles`/`company_team_members` or remove | Missing / deprecated |
| `v_event_organizer` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_events_with_end_at` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_jobs_feed_inr` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_my_dm_threads` | View over `conversations`/`conversation_participants` | Missing / deprecated |
| `v_my_event_rsvp` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_my_mentorship_dashboard` | Review V2 schema and rewrite query. | Missing / deprecated |
| `v_my_mentorship_relationships` | View over `mentorship_relationships`/`mentorships` | Missing / deprecated |
| `v_my_mentorship_requests` | View over `mentorship_requests` | Missing / deprecated |
| `v_profile_degrees_education` | Review V2 schema and rewrite query. | Missing / deprecated |
| `whatsapp_mock_outbox` | Review V2 schema and rewrite query. | Missing / deprecated |
| `whatsapp_webhook_log` | Review V2 schema and rewrite query. | Missing / deprecated |

## Rollback Notes
- The V2 migration pack runs inside a single transaction (`BEGIN; ... COMMIT;`) in `00_master.sql`. If post-load validation fails, the transaction can be rolled back before commit, leaving `live` schema untouched.
- `migration_failed_rows` captures rows that cannot be mapped cleanly; inspect before commit.
- Source-of-truth `live` schema remains until the final cutover is confirmed. Keep the tagged backups (`backup/pre-monorepo-2026-07-08` and `backup/legacy-ui-complete-2026-07-08`) per `AGENTS.md`.
- Do not re-apply migration files to the production Supabase project without re-archiving; follow the locked migration workflow (`create → push via MCP → verify via execute_sql → archive → commit`).
- All code fixes should be applied on a feature branch and validated with `pnpm lint` and `pnpm build` in `apps/web` before merging.

## Handoff
- **P0 count:** 853
- **Top 5 files to fix:**
  1. `apps/web/src/api/placementApi.js` (53 findings)
  2. `apps/web/src/utils/supabase.js` (48 findings)
  3. `apps/web/src/api/groups.js` (39 findings)
  4. `apps/web/src/api/alumniGiving.js` (23 findings)
  5. `apps/web/src/pages/AdminWorklistPage.jsx` (18 findings)
- Next step: open `V2_APP_COMPATIBILITY_AUDIT_FINDINGS.md` and start with the P0 entries in the top files.
