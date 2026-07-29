# B2F-Driven Bottom-Up Fix Plan for ForgeCircle v5

**Date:** 30 July 2026  
**Source:** Confluence audit (17 pages), ModuleWalker report, B2F Traceability Playbook, Jira `CIRCLE` backlog  
**Approach:** Discovery → B2F plan → bottom-up fix → autopilot  
**Method:** Every fix must carry a DB → API → UI trace with evidence (test, log, static link, or verification record).

---

## 1. Scope freeze

| Field | Value |
| --- | --- |
| User request | “Complete Discovery with ModuleWalker, use the B2F Traceability Playbook for the plan, then fix from the bottom up, then autopilot.” |
| Interpreted task | Produce a B2F-traceable, bottom-up fix plan and then execute the Jira backlog sequentially. |
| In scope | DB/RPC/RLS fixes, Supabase migration reconciliation, backend API/RPC layer, frontend components, evidence packaging. |
| Out of scope | New external integrations (Resend, Google, Groq), pricing, sales/GTM, management tools, AI/ML. |
| Allowed actions | read / inspect / modify / create-new / apply_migration / run tests. |
| Forbidden actions | No cross-project work, no secret exposure, no production deploy without evidence gate. |
| Touches secrets | false (uses Supabase MCP, local dev, Jira). |
| Touches production | false (local + MCP migration dev workflow, no deploy until evidence gate). |
| Risk level | 3 (high — DB schema, RLS, auth flow changes). |

---

## 2. Why B2F traceability matters for ForgeCircle

The B2F Traceability Playbook defines 9 phases + 2 release gates. The bottom line for this plan:

1. **No trace, no ship.** Every fix must be traceable from requirement (Confluence/Jira) → code → test → verification.
2. **Contract versioning.** Breaking schema/RPC changes need a new contract version and a backward-compat link.
3. **Evidence citation.** Every claim must cite a verifiable source (test, log, `db_health_check.sql`, static analysis).
4. **Taint traceability.** Untrusted input must be traced through API → RLS → DB to prove multi-tenant isolation holds.
5. **Claim-safety labeling.** All findings get `Proven` / `Assumed` / `Unknown` labels.

---

## 3. Bottom-up fix sequence

The ModuleWalker report shows the foundation is cracked at the DB/API boundary. Fixing from the bottom up means:

```
Layer 1 — Database (schema, RLS, migrations, functions)
    ↓
Layer 2 — Backend API / RPC contract (wrapper functions, permission gates)
    ↓
Layer 3 — Frontend API layer (centralized client, hooks)
    ↓
Layer 4 — UI components (routes, pages, wizards)
    ↓
Layer 5 — Evidence / release (tests, db_health_check, release evidence pack)
```

This is the same sequence as the Jira dependency links: `FOR-018 (schema)` → `FOR-019 (template engine)` → `FOR-010/012 (platform ops)` → UI.

---

## 4. Approved v5 tenant role naming (locked 2026-07-30)

| Key | Final label | Notes |
| --- | --- | --- |
| `institute_owner` | **Institute Owner** | Billing owner, 1 per tenant. |
| `tenant_admin` | **Institute Admin** | Cross-module institute administration (replaces "Tenant Admin"). |
| `admin` | **Program Admin** | Module/program-scoped admin via `module_scope` (replaces "Admin"). |
| `placement_officer` | **Placement Officer** | Scoped placement operations via `module_scope`. |
| `student` | **Student** | Billable per seat when approved. |
| `alumni` | **Alumni** | Billable per seat when approved. |
| `employer` | **Employer** | Free, unlimited. |

Role keys remain unchanged; only display labels were updated. This change is already reflected in `roleLabels.js`, `seed.sql`, the live `role_catalog`, Confluence page 6094873, and Jira CIRCLE-968 / CIRCLE-998.

---

## 5. Execution waves

### Wave 0 — Foundation (DB drift, RPC boundary, API contract)
**Goal:** Make `db_health_check.sql` 24/24 PASS on a fresh, reproducible schema. Close the 4 P0 bugs from the Jira backlog.

| Jira | What | B2F trace |
| --- | --- | --- |
| CIRCLE-1034 / FOR-018 | Fix `create_institution`/`create_tenant` role columns | DB table → RPC → UI signup flow |
| CIRCLE-1035 / FOR-018 | Fix `getProfileFieldTemplates` `display_order` + discipline filter | DB table → RPC → profile form |
| CIRCLE-1036 / FOR-019 | Seed `tenant_entitlements` on creation | DB table → `can_access_feature` → package gating |
| CIRCLE-1037 / FOR-010 | Replace 20-step platform admin flow | DB schema → provision RPC → 4-step wizard |
| CIRCLE-1038 | Run `db_health_check.sql` after every migration | Evidence for every DB change |

**Evidence required:**
- `db_health_check.sql` PASS (24/24 checks).
- Supabase `gen types typescript` regenerates without drift.
- New RPC contract file in `apps/web/src/rpc/` listing allowed calls.

### Wave 1 — Structure v5 (packages, roles, RBAC)
**Goal:** Implement the approved 3 packages, 5 platform roles, 7 tenant roles, and 16-feature matrix.

| Jira | What | B2F trace |
| --- | --- | --- |
| FOR-001–FOR-006 | Packages, roles, group roles, feature matrix | `packages`, `feature_catalog`, `tenant_entitlements` → `can_access_feature` → roleLabels.js + permission hooks |
| FOR-008 | 6-phase rollout | Migration order → RLS updates → UI gating |
| FOR-007 | Billing rules | `tenant_memberships` → seat count logic → billing UI (deferred pricing) |

**Evidence required:**
- Unit tests for `can_access_feature` per package.
- E2E test for role-based navigation.
- `db_health_check.sql` PASS after role/enum migrations.

### Wave 2 — Platform Operations Rebuild
**Goal:** Make the platform admin experience a 4-step wizard + dashboard + role-aware hub.

| Jira | What | B2F trace |
| --- | --- | --- |
| FOR-010 | Foundation fixes | `roleLabels.js` + sidebar + `provision_tenant_with_package` RPC |
| FOR-011 | Platform dashboard | `get_platform_dashboard_summary` RPC → dashboard component |
| FOR-012 | Tenant setup wizard | Wizard UI → `provisionTenantWithPackage` API → `create_institution` RPC |
| FOR-013–FOR-017 | Tenant list, package mgmt, users, role views, cleanup | Each UI → backend RPC → DB table |

**Evidence required:**
- E2E test for tenant creation (4 steps).
- E2E test for package upgrade/downgrade validation.
- Visual regression on dashboard.

### Wave 3 — Industry Templates Engine
**Goal:** Build the schema/engine before the UI; make onboarding discipline-aware.

| Jira | What | B2F trace |
| --- | --- | --- |
| FOR-019 | `apply_template_pack()` engine | `template_packs` → `tenant_template_packs`/`tenant_profile_fields` → `create_institution` |
| FOR-020 | Onboarding to discipline | `DynamicProfileForm` → discipline-specific fields → profile edit |
| FOR-021–FOR-024 | Template Studio, bundles, taxonomy, claim safety | Packs → modules → sidebar gating → competitive evidence |

**Evidence required:**
- Test for `apply_template_pack` idempotency.
- Contract tests for `getProfileFieldTemplates`.
- Claim-safety citations for competitive differentiators.

### Wave 4 — Deferred operational backlog
**Goal:** Close P0–P1 deferred items and start pricing as a separate track.

| Jira | What | B2F trace |
| --- | --- | --- |
| FOR-025 | Platform-admin tooling | Cross-tenant dashboard, bulk ops, rate limits |
| FOR-026 | Process & documentation | Onboarding playbook, handoff docs |
| FOR-027 | Operational UX fixes | `module_scope` picker, approval delegation, viewer/auditor role |
| FOR-028 | Pricing definition | TCO calculator, per-seat/bundle prices (separate track) |

---

## 5. Traceability mapping per Jira backlog

| Jira epic | DB tables | RPCs / functions | UI components |
| --- | --- | --- | --- |
| Structure v5 | `packages`, `package_features`, `feature_catalog`, `role_catalog`, `permission_catalog`, `tenant_memberships`, `tenant_entitlements` | `can_access_feature`, `get_role_for_tenant`, `get_my_permissions` | `PackageSelector`, `RoleManager`, `FeatureGate`, `roleLabels.js` |
| Platform Operations | `tenants`, `institutions`, `tenant_entitlements`, `admin_analytics_audit_log` | `provision_tenant_with_package`, `get_platform_dashboard_summary`, `change_tenant_package` | `TenantSetupWizard`, `PlatformDashboard`, `TenantListPage`, `TenantDetailPage` |
| Industry Templates | `template_packs`, `template_pack_items`, `disciplines`, `industries`, `tenant_template_packs`, `tenant_profile_fields`, `tenant_module_overrides` | `apply_template_pack`, `getProfileFieldTemplates`, `create_institution` | `DynamicProfileForm`, `OnboardingWizard`, `TemplateStudio` |
| Deferred | `rate_limit_*`, `consent_audit`, `data_subject_requests` | Bulk-ops RPCs, per-tenant feature flag RPCs | Platform-admin dashboard, approval widgets |

---

## 6. P0 blockers and execution order

**P0 fixes (do first, in this order):**

1. **CIRCLE-1034 / FOR-018:** Fix live DB role-column drift (`profiles.role`, `tenant_memberships.role`). Blocks signup + templates.
2. **CIRCLE-1035 / FOR-018:** Fix `getProfileFieldTemplates` column mismatch. Blocks discipline onboarding.
3. **CIRCLE-1036 / FOR-019:** Seed `tenant_entitlements` in `create_institution` / `create_tenant`. Blocks package gating.
4. **CIRCLE-1037 / FOR-010:** Platform admin 20-step flow → 4-step wizard. Blocks self-serve operations.
5. **CIRCLE-1038 / TASK:** Run `db_health_check.sql` after every migration. Verifies every DB change.

Then continue with `FOR-001`–`FOR-006` (role/package model), then platform ops, then templates, then deferred.

---

## 7. ModuleWalker findings integrated

The ModuleWalker report gave 5 P0 findings. They are addressed as follows:

| ModuleWalker P0 | How the plan fixes it |
| --- | --- |
| Migration chain fragmentation | Wave 0 consolidates `public` schema into the canonical baseline migration; all future migrations are archived after `apply_migration` per the AGENTS migration workflow. |
| 76 direct RPC calls | Wave 0/Wave 2 create a centralized API/RPC contract layer; UI calls only the wrapper functions. |
| AuthContext monolith | Wave 1 extracts `AuthSession`, `ProfileManager`, `RoleResolver`, `ApprovalManager` as separate modules. |
| Multi-tenant flag false | Wave 0/Wave 1 activate `multi_tenant_enabled` and ensure `tenant_memberships` is always created on signup. |
| GitHub Actions rate limit | Wave 0+ uses local commands (`pnpm lint/build/test`, `supabase start`, `db_health_check.sql`) and Oracle VM CI migration is deferred to Wave 4. |

---

## 8. Evidence packaging (B2F Phase 9)

For each wave, the release evidence pack must include:

1. **Static trace links:** `DB table → RPC/function → UI hook/component` in a `WAVE-X-traceability.md` file.
2. **Test evidence:** Unit, integration, and E2E test outputs.
3. **DB health check:** `db_health_check.sql` PASS result.
4. **Migration log:** `supabase/applied_migrations_log.sql` with all applied migrations.
5. **Claim-safety labels:** Every significant claim tagged `Proven`, `Assumed`, or `Unknown`.
6. **Rollback notes:** Exact commands/files to revert if needed.

---

## 9. Claim-safety checkpoint

- ✅ **Proven:** Jira backlog exists, ModuleWalker report exists, B2F playbook exists, db_health_check PASS on local.
- ⚠️ **Assumed:** Production schema matches canonical baseline (FALSE — drift exists and is the P0 target).
- ⚠️ **Assumed:** All 76 RPC calls are benign (FALSE — boundary leak is the target).
- ❓ **Unknown:** Exact runtime behavior of the 20-step platform admin flow under the new role model.
- ❌ **Missing:** Centralized API layer, operational dashboards, billing, management tools.

---

## 10. Autopilot execution rules

Once you approve this plan, I will run in autopilot mode:

1. **Start at Wave 0, issue CIRCLE-1034** and proceed through the ordered list.
2. **Stop conditions:**
   - `db_health_check.sql` fails.
   - `pnpm lint` or `pnpm build` fails and cannot be resolved within one iteration.
   - A migration `apply_migration` fails.
   - A required scope change appears (pause and ask).
3. **Per-fix evidence:** Each fix ends with test/lint/build/health-check verification and a handoff note.
4. **Communication cadence:** Report at the end of each Jira issue and each wave.
5. **No cross-project work.** Everything stays inside `PROJ-FORGECIRCLE`.

---

## 11. Next action

Approve this plan, and I will immediately start **Wave 0, Jira CIRCLE-1034 / FOR-018**: fix `create_institution` and `create_tenant` role-column references. This is the bottom-most blocker for self-serve institution signup and the industry templates engine.
