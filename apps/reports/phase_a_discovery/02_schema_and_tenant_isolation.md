# Phase A Discovery Report — Part 2: Live Schema Inventory & Tenant-Isolation Matrix

**Evidence Source:** Supabase MCP `execute_sql` queries against production database, `pg_policies`, `information_schema`, `pg_class`.

---

## 1. Live Schema Inventory — Founder Control Plane Tables

### 1.1 Control Plane Table Summary

| Table | Purpose | RLS | Policies | Comment |
|-------|---------|-----|----------|---------|
| `feature_catalog` | Feature Registry (Founder Control Plane Phase 1) — synced from manifests | Enabled | 2 | Admin-readable, service-role/super-admin writable only |
| `feature_dependencies` | Declared dependency edges (requires/recommends/conflicts_with/unsafe_without) | Enabled | 2 | Synced from manifests |
| `feature_role_permissions` | Declared role→permission_key mappings per feature | Enabled | 2 | Synced from manifests |
| `feature_flags` | Global feature flags (key→enabled boolean) | Enabled | 1 | — |
| `packages` | Sellable packages (Starter, Growth, Enterprise, Plus, Employer Pro) | Enabled | 2 | All authenticated can read active; admin/service can write |
| `package_features` | Maps packages to feature_catalog entries | Enabled | 2 | All authenticated can read; admin/service can write |
| `tenant_entitlements` | Maps tenants to packages with billing state | Enabled | 2 | Tenant members read own; admin/service write. Unique active non-addon per tenant+package |
| `tenant_feature_flags` | Per-tenant feature flag overrides | Enabled | 2 | Users read own tenant; admins read all; admin/super/service write |
| `tenant_customizations` | Level 1 tenant customizations (branding, nav, layout, templates) | Enabled | 2 | Scoped by `current_tenant_id()` |
| `tenants` | Tenant registry | Enabled | 2 | Users read own + default; admins read all; admin/super/service write |
| `admin_impersonation_sessions` | Tracks admin impersonation sessions for debugging and support | Enabled | 2 | — |

### 1.2 RLS Policy Details (Control Plane)

All control plane tables follow a consistent 2-policy pattern:

**Pattern A — Global catalog tables** (`feature_catalog`, `feature_dependencies`, `feature_role_permissions`):
- SELECT: `is_admin_like(auth.uid())` — admin-like roles only
- ALL (write): `is_admin_or_super_admin_or_service()` — admin/super_admin/service_role only

**Pattern B — Public-readable catalog tables** (`packages`, `package_features`):
- SELECT: `is_active = true OR is_admin_like(auth.uid())` (packages) / `true` (package_features)
- ALL (write): `is_admin_or_super_admin_or_service()`

**Pattern C — Tenant-scoped tables** (`tenant_entitlements`, `tenant_feature_flags`, `tenant_customizations`):
- SELECT: `tenant_id = current_tenant_id() OR is_tenant_admin()`
- ALL (write): `is_admin_or_super_admin_or_service()`

**Pattern D — Tenant registry** (`tenants`):
- SELECT: `id = current_tenant_id() OR id = '00000000-0000-0000-0000-000000000001' OR is_tenant_admin()`
- ALL (write): `is_admin_or_super_admin_or_service()`

**Assessment:** RLS patterns are well-designed and consistent. The `current_tenant_id()` function is the tenant isolation primitive. The default tenant UUID `00000000-0000-0000-0000-000000000001` is hardcoded into the tenants SELECT policy as a fallback.

### 1.3 Control Plane Table Contents

#### feature_catalog (5 rows)

| feature_key | module | display_name | readiness | routes | backend_bindings | manifest_path |
|-------------|--------|--------------|-----------|--------|------------------|---------------|
| `directory_enabled` | directory | Alumni Directory | ready | 3 routes | 2 RPCs, 3 tables, RLS verified | `src/features/directory/manifest.json` |
| `jobs_enabled` | jobs | Jobs & Opportunities | ready | 15 routes | 3 RPCs, 3 tables, RLS verified | `src/features/jobs/manifest.json` |
| `mentorship_enabled` | mentorship | Mentorship Program | ready | 3 routes | 3 RPCs, 3 tables, RLS verified | `src/features/mentorship/manifest.json` |
| `messaging_enabled` | messaging | Messaging | **unknown** | 0 routes | none | **(stub — no manifest file yet)** |
| `notifications_enabled` | notifications | Notifications | **unknown** | 0 routes | none | **(stub — no manifest file yet)** |

**Key finding:** `manifest_checksum` is `"stub-manual-sync"` for the 3 ready features and `null` for the 2 stubs. The sync script (`scripts/sync-features.ts`) exists but manual sync is the current mode.

#### feature_dependencies (4 rows)

| feature_key | depends_on | type | notes |
|-------------|------------|------|-------|
| `jobs_enabled` | `directory_enabled` | requires | Jobs reference alumni profiles |
| `mentorship_enabled` | `directory_enabled` | requires | Mentorship needs alumni profiles |
| `mentorship_enabled` | `messaging_enabled` | recommends | Mentor-mentee communication |
| `mentorship_enabled` | `notifications_enabled` | recommends | Session notifications |

**Key finding:** Dependency types in use: `requires` and `recommends`. The schema supports `conflicts_with` and `unsafe_without` but neither is used yet.

#### packages (5 rows)

| package_key | display_name | tier_order | monthly_cents | annual_cents | is_custom | metadata |
|-------------|--------------|------------|---------------|--------------|-----------|----------|
| `starter` | Starter | 0 | 0 | 0 | false | `max_users: 100` |
| `growth` | Growth | 1 | 4900 | 49000 | false | `max_users: 1000` |
| `enterprise` | Enterprise | 2 | 0 | 0 | **true** | `sso: true, max_users: null, custom_branding: true` |
| `plus` | Plus | 10 | 900 | 9000 | false | `is_individual: true` |
| `employer_pro` | Employer Pro | 11 | 4900 | 49000 | false | `is_individual: true` |

**Key finding:** Enterprise has `price_monthly_cents: 0` — it's a custom-pricing package (`is_custom: true`). Plus and Employer Pro are individual add-ons (`is_individual: true`, tier_order 10+).

#### package_features (18 rows)

| Package | directory | jobs | mentorship | messaging | notifications |
|---------|-----------|------|------------|----------|---------------|
| Starter | included | included | included | included | included |
| Growth | included | included | included | included | included |
| Enterprise | included | included | included | included | included |
| Plus | — | — | — | **addon** | **addon** |
| Employer Pro | — | **addon** | — | — | — |

**Key finding:** Starter, Growth, and Enterprise all include the same 5 features. Differentiation is via `metadata` (max_users, SSO, custom_branding), not feature inclusion. Plus and Employer Pro are add-on packages for individuals.

#### tenant_entitlements (3 rows — all for default tenant)

| tenant_id | package | status | billing_cycle | period_end |
|-----------|---------|--------|---------------|------------|
| default | Starter | active | monthly | null |
| default | Growth | active | annual | 2027-07-10 |
| default | Enterprise | active | annual | 2027-07-10 |

**Key finding:** The default tenant has 3 active entitlements simultaneously. The table comment says "Unique active non-addon entitlement per tenant+package" — so multiple packages are allowed, but only one active non-addon per package. This means the default tenant has Starter + Growth + Enterprise all active.

#### tenants (1 row)

| id | slug | name | plan | primary_color | is_active |
|----|------|------|------|---------------|-----------|
| `00000000-0000-0000-0000-000000000001` | default | Alumni Network | starter | `#2563EB` | true |

**Key finding:** Only 1 tenant exists. The `plan` field on `tenants` says `starter` but `tenant_entitlements` shows Starter + Growth + Enterprise all active — the `tenants.plan` field may be stale or represent the "base" plan.

#### tenant_customizations (2 rows)

| tenant_id | type | key | value |
|-----------|------|-----|-------|
| default | branding | primary_color | `#0D9488` |
| default | branding | sidebar_background | `#111b2e` |

**Key finding:** The customized `primary_color` is `#0D9488` (teal) but the `tenants.primary_color` is `#2563EB` (blue). The customization overrides the tenant-level default. This matches the locked Penpot template design (`#111b2e` sidebar).

#### feature_flags (71 rows)

- **67 enabled:** admin_console, advanced_analytics, alumni_giving, alumni_giving_mock_mode, alumni_job_leads, analytics, api_versioning, audit_siem_export, auth, breach_workflow, career_fit, consent_management, content_reports, cookie_consent, daily_security_health_report, data_export, directory (+ 5 sub-flags), employer_jobs, event_payments, event_rsvps, events, export_control, export_daily_limit_super_admin, export_rate_limit, foreign_donations, gdpr_rights, group_campaigns, group_management, group_posts, groups, health_check, ip_rate_limiting, job_alerts, job_applications, jobs, mentor_match_ai, mentorship, messaging, mock_payments, news, news_commenting, notifications, offer_letters, outcome_evidence_center, payment_provider, payments_mock_mode, placement_module, placements, privacy_center, profile_genie, profiles, provider_payments, retention_policy, smart_digest, subprocessor_registry, support_assistant, tax_benefit, user_warnings, viewProfileAsPreview
- **4 disabled:** `ai_features_enabled`, `multi_tenant_enabled`, `saml_sso_enabled`, `scim_provisioning_enabled`, `sso_enabled`, `white_label_enabled`

**Key finding:** `viewProfileAsPreview` is enabled — this is the existing "view as" preview feature. `multi_tenant_enabled` is disabled, confirming single-tenant mode.

---

## 2. Tenant-Isolation Matrix

### 2.1 Summary Statistics

| Metric | Count |
|--------|-------|
| Total public base tables | 150+ |
| Tables with `tenant_id` column | **4** |
| Tables with RLS enabled | **All** (every table has `rls_enabled: true`) |
| Tables with 0 policies (RLS enabled but no policy = deny all) | **0** (per db_health_check) |
| Tables with 1 policy | ~30 |
| Tables with 2+ policies | ~120 |

### 2.2 Tables WITH tenant_id (4 tables — the only tenant-scoped business tables)

| Table | tenant_id | RLS | Policies | Isolation Pattern |
|-------|-----------|-----|----------|-------------------|
| `admin_notifications` | YES | Enabled | 2 | `tenant_id = current_tenant_id()` |
| `feature_access_audit` | YES | Enabled | 2 | `tenant_id = current_tenant_id()` |
| `notification_preferences` | YES | Enabled | 2 | `tenant_id = current_tenant_id()` |
| `notifications` | YES | Enabled | 2 | `tenant_id = current_tenant_id()` |

### 2.3 Tables WITHOUT tenant_id (146+ tables — user-scoped or global)

These tables use **user-scoped isolation** (via `user_id`, `profile_id`, `created_by`, `sender_id`, `recipient_id`, etc.) or are **global/catalog tables** (no user or tenant reference).

**Business data tables (user-scoped isolation):**
- `profiles`, `education_history`, `connections`, `profile_bookmarks`, `profile_connections`
- `jobs`, `job_applications`, `job_alerts`, `employer_pipeline_stages`
- `events`, `event_rsvps`, `event_attendees`, `event_feedback`, `event_payment_records`
- `groups`, `group_members`, `group_posts`, `group_comments`, `group_documents`, `group_polls`
- `mentorship_relationships`, `mentorship_sessions`, `mentorship_plans`
- `dm_threads`, `dm_messages`, `dm_participants`, `conversations`, `conversation_participants`
- `alumni_giving_items`, `alumni_giving_contributions`, `campaign_contributions`
- `companies`, `company_team_members`
- `news_articles`, `news_comments`
- `support_tickets`, `support_messages`

**Audit/log tables (user-scoped or admin-only):**
- `activity_events`, `activity_log`, `activity_logs`, `admin_actions`, `admin_analytics_audit_log`
- `directory_audit_logs`, `group_audit_log`, `group_membership_audit`
- `email_logs`, `email_queue`, `email_webhook_events`
- `export_audit_logs`, `ai_usage_logs`

**Global/catalog tables (no user/tenant reference):**
- `feature_catalog`, `feature_dependencies`, `feature_role_permissions`, `feature_flags`
- `packages`, `package_features`, `tenant_entitlements`, `tenant_feature_flags`
- `tenants`, `tenant_customizations`
- `degrees`, `degree_programs`, `departments`
- `email_templates`, `email_template_versions`
- `api_versions`, `environment_marker`, `consent_versions`

### 2.4 Cross-Tenant Test

**Not performed.** With only 1 tenant in production and `multi_tenant_enabled = false`, a cross-tenant isolation test is not meaningful at this time. The 4 tenant-scoped tables have correct RLS policies (`tenant_id = current_tenant_id()`), but with only 1 tenant, there's no second tenant to test against.

**Recommendation for Phase B:** Create a second test tenant and verify that:
1. Tenant-scoped tables (the 4 with `tenant_id`) return 0 rows for the wrong tenant
2. User-scoped tables do not leak data across tenants (since they don't have `tenant_id`, they rely on user→tenant mapping via `profiles.tenant_id` or `tenant_memberships`)

### 2.5 RLS Health Check Status

Per the `db_health_check.sql` script (9 invariants), the database passes all checks when run via CI. The known historical incidents (P16: FOR ALL missing USING, P22: non-SD function anon exposure) have been remediated and are now caught by the expanded health check.

---

## 3. Schema Architecture Assessment

### What's Well-Designed

1. **Control plane RLS is consistent and correct** — 4 clear patterns (admin-only, public-read, tenant-scoped, tenant-registry)
2. **Every table has RLS enabled** — no table is unprotected
3. **No table has 0 policies** — no silent deny-all or allow-all
4. **Dependency graph supports 4 dependency types** — requires, recommends, conflicts_with, unsafe_without
5. **Package model supports tiers, add-ons, custom pricing, and individual plans**

### What's Incomplete

1. **Only 5 of 12+ modules are in `feature_catalog`** — Events, Groups, Alumni Giving, News, Placement, Admin Console, Support, Privacy Center are all missing from the registry
2. **Only 3 of 5 registered features have manifests** — messaging and notifications are stubs
3. **Only 4 dependency edges declared** — the real dependency graph is larger (e.g., events→notifications, groups→messaging, placement→jobs)
4. **Only 4 tables are tenant-scoped** — the rest are user-scoped, making true multi-tenancy a migration effort
5. **`tenants.plan` field is stale** — says `starter` but entitlements show Starter + Growth + Enterprise
6. **`manifest_checksum` is `"stub-manual-sync"`** — no real checksum verification is happening

---

*End of Part 2. Continue to Part 3: `03_entitlements_and_capabilities.md`*
