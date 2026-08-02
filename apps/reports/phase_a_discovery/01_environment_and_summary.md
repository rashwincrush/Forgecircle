# Phase A Discovery Report — Part 1: Environment Identity & Executive Summary

**Audit Mode:** ForgeRouter V4 Discovery Mode (read-only, no modifications)
**Authorized Scope:** Phase A only — environment identity, schema inventory, tenant-isolation matrix, entitlement-system map, capability candidate map, workflow/dependency map, Edge Function audit, test evidence map, proposal-to-reality delta.
**Report Generated:** 2026-07-13
**Auditor:** Devin (GLM-5.2 High) operating under ForgeRouter V4 rules

---

## 1. Environment Identity

| Field | Value | Evidence Source |
|-------|-------|-----------------|
| Project | PROJ-FORGECIRCLE | `AGENTS.md` |
| Git Origin | `https://github.com/forgeashtechnologies-wq/Forgecircle.git` | `git remote -v` |
| Branch | `main` | `git branch --show-current` |
| Commit SHA | `f70399a6910042c84a2200d87f5c80f0a6c97dbb` | `git log -1` |
| Commit Author | rashwincrush | `git log -1` |
| Commit Date | Mon Jul 13 19:16:59 2026 +0530 | `git log -1` |
| Commit Message | `fix(ci): Remove explicit pnpm version from E2E workflows` | `git log -1` |
| Working Tree | Dirty (multiple modified/deleted files — pre-existing, not from this audit) | `git status --short` |
| Supabase Project | ForgeCircle (MCP server `ForgeCircle`) | MCP `get_project_url` |
| Database | Postgres (Supabase-hosted) | MCP `execute_sql` |
| Monorepo | pnpm + Turborepo (`apps/web`, `apps/landing`, `apps/reports`) | `AGENTS.md` |
| Web App Stack | Vite + React | `apps/web/package.json` |

**Phase A Modification Log:** None. This audit was strictly read-only. No migrations applied, no files edited, no edge functions deployed, no data inserted/updated/deleted.

---

## 2. Executive Summary

### The Single Most Important Finding

**The "Founder Control Plane" already exists in production.** All 7 tables that were previously assumed to be missing or proposed-as-new are **confirmed present, populated, RLS-enabled, and actively used**:

| Assumed Table | Status | Row Count | RLS |
|---------------|--------|-----------|-----|
| `feature_catalog` | EXISTS, populated | 5 features | Enabled (2 policies) |
| `feature_dependencies` | EXISTS, populated | 4 dependency edges | Enabled (2 policies) |
| `feature_role_permissions` | EXISTS, populated | 22 role-permission mappings | Enabled (2 policies) |
| `packages` | EXISTS, populated | 5 packages (Starter, Growth, Enterprise, Plus, Employer Pro) | Enabled (2 policies) |
| `package_features` | EXISTS, populated | 18 package→feature mappings | Enabled (2 policies) |
| `tenant_entitlements` | EXISTS, populated | 3 entitlements (all for default tenant) | Enabled (2 policies) |
| `tenant_feature_flags` | EXISTS, RLS-enabled | (table exists, scoped by tenant_id) | Enabled (2 policies) |

**Implication:** The user's original request — "drag and drop interface for packaging features, consistency in logic flows for selected features, view-as-role functionality" — is NOT a greenfield build. It is an **enhancement layer on top of an existing, working entitlement system**. Any Phase B plan must treat the existing system as the canonical source of truth, not as something to replace.

### What Already Works

1. **Feature Registry:** 5 features registered (`directory_enabled`, `jobs_enabled`, `mentorship_enabled`, `messaging_enabled`, `notifications_enabled`) with manifests, routes, backend bindings, and RLS verification flags.
2. **Dependency Graph:** 4 declared dependencies (jobs→directory requires, mentorship→directory requires, mentorship→messaging recommends, mentorship→notifications recommends).
3. **Role-Permission Matrix:** 22 role→permission mappings across 4 features and 7 roles (admin, alumni, student, super_admin, employer, placement_officer, mentor).
4. **Package Catalog:** 5 sellable packages with tier ordering, pricing (monthly/annual in cents), currency, active flags, and metadata (max_users, SSO, custom_branding, is_individual).
5. **Package→Feature Mapping:** 18 mappings showing which features are included vs add-on per package.
6. **Tenant Entitlements:** Default tenant (`00000000-0000-0000-0000-000000000001`, slug `default`, name `Alumni Network`) has 3 active entitlements (Starter monthly, Growth annual, Enterprise annual).
7. **Tenant Customizations:** 2 branding customizations for default tenant (primary_color `#0D9488`, sidebar_background `#111b2e`).
8. **Global Feature Flags:** 71 feature flags in `feature_flags` table, of which 67 are enabled and 4 are disabled (`ai_features_enabled`, `multi_tenant_enabled`, `saml_sso_enabled`, `scim_provisioning_enabled`, `sso_enabled`, `white_label_enabled`).
9. **Admin Impersonation Sessions:** Table exists with 2 RLS policies, tracking admin impersonation sessions for debugging and support.
10. **Frontend Components:** `PackageManagementConsole.jsx`, `PackageBuilder.jsx`, `TenantManagementPanel.jsx`, `useFeatureFlag.js`, `useFeatureAccess.js`, `usePayments.js` (entitlements), `FeatureGate.jsx` — all actively used.

### What's Missing or Stub (for Phase B)

1. **Manifests for 2 of 5 registered features:** `messaging_enabled` and `notifications_enabled` are stub entries in `feature_catalog` with `readiness_status: "unknown"`, no manifest file, no routes, no backend bindings.
2. **Manifests for unregistered modules:** Events, Groups, Alumni Giving, News, Placement, Admin Console — all have routes and feature flags but NO entry in `feature_catalog` and NO manifest file.
3. **Drag-and-drop package builder UI:** `PackageBuilder.jsx` exists at `/admin/package-builder` but is a form-based builder, not drag-and-drop.
4. **View-as-role (impersonation) UI:** `admin_impersonation_sessions` table exists and `founder-roleplay-swap` edge function exists, but there is no admin UI for "view as role" — the edge function mints sessions for test personas only, gated by `ALLOWED_PERSONA_EMAILS` (currently empty).
5. **Tier gates:** `TIER_GATES` in `useFeatureFlag.js` is an empty object — tier-based pricing enforcement is not active.
6. **Multi-tenant isolation:** Only 4 of 150+ business tables have a `tenant_id` column (`admin_notifications`, `feature_access_audit`, `notification_preferences`, `notifications`). The vast majority of tables are user-scoped, not tenant-scoped. `multi_tenant_enabled` flag is `false`.
7. **Edge function tenant derivation:** Zero edge functions derive or validate `tenant_id`. All operate in single-tenant mode.

### Critical Architecture Reality

The system is currently a **single-tenant application with a multi-tenant control plane scaffolded but not enforced**. The control plane tables (`tenants`, `tenant_entitlements`, `tenant_feature_flags`, `tenant_customizations`) exist and have RLS policies referencing `current_tenant_id()`, but:

- Only 1 tenant exists in production (`default`)
- Only 4 business tables have `tenant_id` columns
- `multi_tenant_enabled` global flag is `false`
- No edge function derives tenant context

**This means:** The "feature packaging" and "view-as-role" enhancements can be built on the existing control plane WITHOUT needing to solve full multi-tenant isolation first. The control plane is tenant-aware; the business data is not yet. This is a phased migration path, not a blocker.

---

## 3. Report Structure

This Phase A report is split into 4 parts per the large-file rule:

| Part | File | Contents |
|------|------|----------|
| Part 1 | `01_environment_and_summary.md` | Environment identity, executive summary, report index (this file) |
| Part 2 | `02_schema_and_tenant_isolation.md` | Live schema inventory, tenant-isolation matrix, RLS policy audit |
| Part 3 | `03_entitlements_and_capabilities.md` | Entitlement system map, capability candidate map, workflow/dependency map |
| Part 4 | `04_edge_functions_tests_and_delta.md` | Edge Function audit, test evidence map, proposal-to-reality delta, Phase B recommendations |

---

## 4. Phase A Authorization Compliance

| Requirement | Status |
|-------------|--------|
| Read-only (no modifications) | COMPLIANT — zero writes |
| Environment identity captured | COMPLIANT — Section 1 |
| Schema inventory | COMPLIANT — Part 2 |
| Tenant-isolation matrix | COMPLIANT — Part 2 |
| Entitlement system map | COMPLIANT — Part 3 |
| Capability candidate map | COMPLIANT — Part 3 |
| Workflow/dependency map | COMPLIANT — Part 3 |
| Edge Function audit | COMPLIANT — Part 4 |
| Test evidence map | COMPLIANT — Part 4 |
| Proposal-to-reality delta | COMPLIANT — Part 4 |
| No secrets/PII touched | COMPLIANT — no credentials read, no raw PII exported |
| Evidence before confidence | COMPLIANT — all claims backed by SQL queries or file reads |

---

*End of Part 1. Continue to Part 2: `02_schema_and_tenant_isolation.md`*
