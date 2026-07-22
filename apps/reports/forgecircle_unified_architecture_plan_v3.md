# ForgeCircle — Unified Architecture & Migration Plan (V3)

**Status:** Proposal / triage synthesis — no files edited, no DB changes, no production mutations.
**Date:** 2026-07-22
**Sources synthesized:**
1. V2 Grounded Proposal (16 manifests, 222 tables, 978 functions, 665 RLS policies, package seed reality)
2. Corrected Plan (live-DB-verified findings: `create_institution()` P0, unenforced caps, unenforced `feature_dependencies`, draft template packs, `getProfileFieldTemplates()` discipline-param bug)
3. Founder review (8/10) with 11 specific corrections and 7 resolved decisions

**Personas applied (parallel):** SaaSArchitect, FounderCTO, DatabaseRLS, MultiTenantNoiseComplainer, PricingArchitect, ProductManager, APIArchitect, BackendEngineer, ModuleWalkerOS
**Councils applied:** TechnicalAuditCouncil, SecurityComplianceCouncil, BackendAPICouncil, ProductDecisionCouncil

---

## 0. The one rule that orders everything else

> **Tenant isolation and authorization are enforced BEFORE package entitlement is consulted.**
> A user may be authenticated and hold a legitimate role, yet must never read or write another institution's records. Package checks then decide whether *that tenant* may use a feature. "Entitled" never means "accessible across tenants."

Every decision below inherits this ordering. Any phase, RPC, or RLS policy that lets an entitlement grant shortcut isolation is rejected by design.

---

## 1. Resolved founder decisions (locked inputs)

| # | Decision | Resolution |
|---|---|---|
| D1 | Four-layer role separation | **Approved** — product personas/capabilities decoupled from authority |
| D2 | Platform roles | **Approved** — 3 core only (owner, admin, implementation_officer); support/billing/auditor are time-bound permission bundles, not permanent broad roles |
| D3 | Institution trust levels | **Approved** — 3 levels (institute_owner, super_admin, admin) + module-scoped administration |
| D4 | Employer identity | **Confirmed** — cross-tenant identity via `employer_tenant_links` |
| D5 | Mentor | **Approved** — capability flag, not a role |
| D6 | Migration start | **P-1 → P0 → P1**, never P1 directly |
| D7 | Shared-package refactor & individual paid add-ons | **Deferred** — not prerequisites for safe tenancy |

---

## 2. Corrected role architecture (4 layers, decoupled)

This is the founder's corrected taxonomy, not the original proposal's single-enum-per-membership model.

```
Layer 1 — Identity / persona           (lives on profile / capability model)
  alumni | student | faculty | employer | guest
  + capabilities: mentor, recruiter, placement_officer

Layer 2 — Platform membership          (platform_memberships, new)
  platform_owner | platform_admin | implementation_officer
  + temporary permission bundles: support, billing, auditor  (time-bound, expiring)

Layer 3 — Institution membership       (tenant_memberships, extended)
  institute_owner | super_admin | admin
  + module_scope jsonb array  (e.g. ["placement","alumni","giving"])
  + granular permissions

Layer 4 — Context membership           (existing group/company/event tables)
  group_moderator | company_recruiter | event_organizer
```

**Why this exact shape (vs. the original proposal):**

- **Product persona is NOT a `tenant_memberships` field.** An employer has one identity across many institutions; storing `product_role` as a single tenant-membership column would force a duplicate profile per tenant. Persona lives on the profile/capability model; institution membership carries authority only. This is the single most important correction to the V2 proposal.
- **`platform_owner` is the only role that can retire/delete a tenant or destroy tenant-owned reports/data.** `platform_admin` runs day-to-day operations but cannot perform destructive lifecycle actions. This matches the founder's explicit requirement.
- **`implementation_officer` is assignable to a tenant for discovery → configuration → template selection → data import → UAT → handover, then access expires.** It is not a permanent broad role.
- **`support`, `billing`, `auditor` are time-bound permission bundles**, not enum values. A user gets a bundle with `valid_until`; the bundle lapses automatically. This prevents the role-explosion problem WorkOS/Cerbos warn about and avoids permanent broad access.
- **`module_scope` jsonb on `tenant_memberships`** scales to N modules without a new enum value per department. This is the corrected-plan recommendation, retained over V2's per-module enum values (`placement_admin`, `alumni_admin`, ...) which don't scale.
- **`mentor` is a capability flag** (`is_available_for_mentorship` on profiles), matching how it already works live (`is_mentor`/`is_mentee` are profile flags, not roles — verified by direct audit).

**`profiles.role` becomes a read-only compatibility view** derived from membership + persona. `app_role_enum` stops growing; new authority never lands there.

---

## 3. Tenant model & isolation tiers

**Schema additions (additive, reversible):**

- `tenants.status` enum: `discovery → implementation → active → suspended → retirement_pending → retired`. **Lifecycle status moves into P1/P2, not P7** — a self-serve platform needs lifecycle from the moment a tenant is provisioned, not after tenancy is migrated.
- `platform_memberships` table (from V2 blueprint `000_bootstrap_core.sql`, adapted).
- `tenant_memberships` extended: `tenant_role` (enum), `module_scope` (jsonb), keep existing `is_default`/`is_active`.
- `employer_tenant_links` (new) — cross-tenant employer identity → institution links.
- `support_access_sessions` (from V2) — time-boxed, approved break-glass access.
- `platform_permission_bundles` (new) — time-bound support/billing/auditor grants with `valid_until`.

**`current_tenant_id()` contract is preserved** — it already branches on `multi_tenant_enabled`. The flag flip is a deliberate, gated milestone (P7d), not an early toggle.

**RLS tiers (incremental, from V2 blueprint):**

| Tier | Tables | Rule |
|---|---|---|
| Tier 1 roots | `events`, `groups`, `jobs`, `placement_drives`, `alumni_giving_items`, `support_tickets` | direct `tenant_id` equality |
| Tier 2 children | `event_rsvps`, `group_members`, `group_posts`, `job_applications`, `offer_letters` | `EXISTS` join to parent root |
| Tier 3 user tables | `profiles`, `notifications`, `activity_logs` | derive tenant from `profiles.tenant_id` |
| Tier 4 global catalogs | `packages`, `feature_catalog`, `degrees`, `template_packs` | read-only or platform-only write |

**Isolation is explicit in the data model, not just in auth helpers** (AWS/Cerbos recommendation). No `tenant_id` rollout begins before the P-1 table-disposition mapping classifies every table into one of these tiers.

---

## 4. Authorization — one canonical resolver, with separate policy paths

Replace `is_admin_like()`, `is_tenant_admin()`, `is_platform_admin()`, `can_access_feature()` with one function — **but with separated policy paths**, not a single entitlement-gated path:

```sql
CREATE OR REPLACE FUNCTION authorize(
  p_permission_key text,
  p_resource_tenant_id uuid DEFAULT NULL,
  p_module text DEFAULT NULL
) RETURNS boolean
```

**Resolution order (enforced):**

1. Actor identity (`auth.uid()`) — fail closed if missing.
2. **Tenant isolation check FIRST** — if `p_resource_tenant_id` is provided, actor must belong to that tenant (or hold a platform role). **Default-deny when `p_resource_tenant_id` is missing** (founder requirement).
3. Platform role (`platform_memberships`) — platform operations bypass tenant scope by design.
4. Tenant role + `module_scope` (`tenant_memberships`) — institution authority.
5. Permission grant (`role_permissions` / `feature_role_permissions`).
6. **Only after isolation + authority pass** → tenant entitlement (`tenant_entitlements` → `package_features`) decides whether the *tenant* may use the feature.
7. Returns `true` only if all applicable checks pass.

**Critical correction vs. original proposal:** Platform operations, identity, support approval, and tenant administration have **separate policy paths** that do NOT require a purchased feature entitlement. A `platform_owner` retiring a tenant, or a `tenant_admin` inviting a member, must not be blocked by package gating. Entitlement is consulted only for feature-use actions, never for trust/lifecycle actions.

**Frontend:**
- `derivePermissions()` queries an RPC (`get_my_permissions()`) instead of hardcoded `BASE_PERMISSIONS`. Keep `BASE_PERMISSIONS` as a fallback during P4.
- `getRoleHomePath()` driven by persona, not `tenant_role`.

**Permission catalog (P4):** `permission_catalog`, `role_catalog`, `role_permissions` — seeded from `BASE_PERMISSIONS` + `feature_role_permissions`. `PermissionMatrixViewer` becomes editable for `platform_owner`.

---

## 5. Package / entitlement model — make the "closed circle" real, defer commercial pricing

**Keep the stack:** `packages` → `package_features` → `tenant_entitlements` → `tenant_feature_flags`. **Complete it. Do NOT adopt the legacy ₹/$ seed values as the commercial model yet.**

**Founder boundary:** Institution packages first; individual alumni/employer add-ons deferred (D7). The tenant's package and caps are authoritative. Individual upgrades arrive only after tenant entitlement + billing semantics are proven.

### 5.1 What's broken today (verified)

- `feature_dependencies` (`requires`/`recommends`/`conflicts_with`/`unsafe_without`) is **pure declarative data with zero runtime enforcement**. Confirmed: `get_entitled_features()` never references it, `assign_tenant_entitlement()` never references it, `PackageBuilder.jsx` only shows advisory warnings.
- Only 5 of 16 features mapped to packages.
- `max_users` caps are an **unread key inside a JSONB metadata blob** — nothing enforces them (full-repo grep: zero hits for cap/seat enforcement).
- `require_plan_tier()` reads `profiles.plan`, not `tenant_entitlements`.
- `PricingPage.js` is disconnected from the `packages` table.

### 5.2 What P5 does (in priority order)

1. **Map every `feature_key` to packages** — complete the 16-feature catalog.
2. **Server-side dependency closure** — when an Implementation Officer builds/assigns a package, resolve the full `requires` closure transitively server-side and store the resolved feature set on `tenant_entitlements`, not the hand-picked list. Reject `conflicts_with` violations at assignment time. This logic lives in `assign_tenant_entitlement()` (or a new `assign_tenant_package()` wrapper), **not in the frontend only**.
3. **Replace `profiles.plan` gating** with `tenant_entitlements` + `tenant_feature_flags`. `profiles.plan` becomes a cached display label.
4. **Make the catalog complete, dependency-resolved, and auditable** — but do NOT lock commercial pricing. Legacy seed values are placeholders only; pricing is a separate, later commercial decision.
5. **Wire `PricingPage.js` to `packages`** only after the catalog is complete and dependency-resolved.

### 5.3 Seat/user caps — net new (P4)

Neither live schema nor V2 blueprint has a working cap concept. Add:

- A **real (non-JSONB) `tenant_seat_pools` table** (or structured columns on `tenant_entitlements`), keyed by category. Per founder: **alumni and student share one pool**; staff is a separate pool.
- Enforce at the RPC that creates/approves a new tenant member — reject over cap.
- Caps are authoritative on the tenant's package, not on individual add-ons (D7).

### 5.4 Per-module user restriction (P5) — not just platform-wide bans

Live system only supports all-or-nothing bans (`admin_block_user()` → `profiles.is_active = false`, gating dozens of unrelated RLS policies at once). Founder wants to restrict, e.g., messaging/groups without blocking everything.

- Add `user_module_restrictions` table (`user_id`, `tenant_id`, `module_key`, `restricted_at`, `restricted_by`, `reason`).
- Checked alongside `is_user_blocked()` in the specific modules' RLS policies — **additive**, not a replacement for the platform-wide block.

---

## 6. Template / discipline packs — complete what's half-built (P6)

- 6 discipline packs exist (generic, engineering, medical, law, management, marine) but **only `generic` is `status='published'`**; the other 5 return zero module templates today.
- **Real bug:** `getProfileFieldTemplates()` in `templateService.js` ignores the `discipline` argument it's called with.
- Both need fixing for the "different templates for different colleges based on industry" vision to actually work. Today this is UI-visible as "no meaningful difference between discipline choices" even though the data model supports it.

---

## 7. Product organization (reference, not a refactor trigger)

3 pillars + 1 platform layer, mirroring the existing manifest structure. **No monorepo extraction in this plan (D7 — deferred).**

```
ForgeCircle
├── Alumni Pillar        — directory, profile, mentorship, messaging, groups, events, news, notifications
├── Placement Pillar     — jobs, companies, placement drives, outcome evidence, offer letters
├── Giving Pillar        — alumni giving, campaigns, recurring contributions, NAC/NIRF reports
└── Platform Layer       — tenant & auth, packages & entitlements, admin console, privacy/DPDP, support, audit
```

**Squads:** Alumni Engagement · Career & Placement · Advancement & Giving · Platform & Trust.

**Cross-pillar opportunities (surfaced, not committed):** NAC/NIRF accreditation reports (cross-pillar premium, requires ≥2 pillars), cross-tenant employer network, alumni referral viral loop, AI placement outcome prediction, tenant health dashboard, per-tenant email template customization.

---

## 8. Immediate action — `create_institution()` lockdown (ships BEFORE the phased plan)

**Verified live-DB finding:** `create_institution()` only checks `auth.uid() IS NOT NULL` and that the caller has a `profiles` row. **Any authenticated user (student/alumni/employer) can call it right now and instantly become admin of a brand-new tenant** — no approval, no package assignment, no platform oversight. This skips the entire Platform Owner → Implementation Officer → package → Institute Owner funnel.

**Fix (small, reversible, single-RPC, ships ahead of the architecture work):**

- Option (b) per corrected plan: require platform-role authorization (`platform_admin`/`implementation_officer`) to call `create_institution()`. Self-serve signup instead creates a **pending institution request** for platform review, not an active tenant.
- Matches founder intent: Platform Owner/Implementation Officer control onboarding (package selection, seat caps, discipline template) before an Institute Owner exists.

**Regression test (ships with the fix):** attempt tenant creation as a plain alumni/student role → confirm rejected or routed to pending-review, not succeeding.

---

## 9. Migration path — phased, reversible, gated

**Founder-essential corrections to ordering:**
- Add **P-1: Table disposition & ownership graph** before any `tenant_id` rollout.
- Split P7 into P7a/P7b/P7c/P7d — isolated rehearsal → current-schema rollout → two-tenant proof → only then enable `multi_tenant_enabled`.
- **"Rollback" after backfills is not inherently safe** — each phase has an explicit rollback rehearsal, not just a rollback file.
- Move lifecycle status + owner invitation into P1/P2, not P7.

| Phase | Goal | Reversibility | Verification gate |
|---|---|---|---|
| **P-1 — Table disposition** | Classify all 222 tables: tenant root, tenant child, profile-derived, global catalog, cross-tenant network, audit, archive, duplicate. Produce ownership graph. **No `tenant_id` rollout before this mapping.** | Document only — no schema change | Disposition doc reviewed; every table classified |
| **P0 — `create_institution()` lockdown** | Lock down tenant creation to platform roles; self-serve → pending review. Ships standalone, ahead of P1. | Single-RPC rollback | Regression test: alumni/student cannot create active tenant |
| **P1 — Platform domain + lifecycle** | Create `platform_memberships`, platform-role RPCs, `platform_permission_bundles` (time-bound), `tenants.status` lifecycle enum, migrate `super_admin` users → `platform_owner`/`platform_admin`, RLS-isolate platform tables, **owner invitation flow** | Drop table + restore `profiles.role` | `db_health_check.sql` PASS; two-tenant platform-access tests |
| **P2 — Institution authority split** | Add `tenant_role` + `module_scope` to `tenant_memberships`; backfill `admin`/`super_admin` → `institute_owner`/`super_admin`/`admin`; **tenant lifecycle status active here**; keep old `role` column until P5 | Keep old `role` column | Manifest validation; RLS tests |
| **P3 — Constituent personas** | Migrate `alumni`/`student`/`employer`/`placement_officer` to profile/capability model; `mentor` → `is_available_for_mentorship` flag; add `faculty`; `employer_tenant_links` for cross-tenant identity | `derive_legacy_role()` compatibility view | UI role tests; cross-tenant employer test |
| **P4 — Permission catalog + seat caps** | `permission_catalog`, `role_catalog`, `role_permissions`; seed from `BASE_PERMISSIONS`; update `derivePermissions()` → RPC; **`tenant_seat_pools` table + cap enforcement** at member-creation RPC | Keep `BASE_PERMISSIONS` as fallback | Permission matrix audit; cap-enforcement test |
| **P5 — Package completion + per-module restrictions** | Map all 16 features to packages; server-side `requires` closure in `assign_tenant_package()`; reject `conflicts_with`; replace `profiles.plan` gating; `user_module_restrictions` table; wire `PricingPage.js` (catalog only, not commercial pricing) | Update entitlements + rollback | Pricing/entitlement E2E; per-module restriction test |
| **P6 — Template & self-serve** | Publish 5 draft discipline packs; fix `getProfileFieldTemplates()` discipline-param bug; wire template selection into platform onboarding; branding preview; NAC/NIRF config to template packs | Toggle feature flags | Onboarding smoke; discipline-differentiation test |
| **P7a — Isolated V2 rehearsal** | Stand up isolated V2 branch/project; representative migration rehearsal on a copy | Branch is disposable | Rehearsal report; no production touch |
| **P7b — Current-schema tenant ownership/RLS rollout** | Add `tenant_id` to remaining business tables by domain (events→groups→mentorship→messaging→jobs→giving→support→activity/notification); backfill; add RLS per tier | Per-domain rollback | `db_health_check.sql` per domain |
| **P7c — Two-tenant proof + perf + rollback rehearsal** | **Build current-schema two-tenant tests FIRST** (V2 blueprint tests don't prove the live product is safe); positive + negative isolation tests; performance checks; **rollback rehearsal** (backfill rollback is not inherently safe) | Rehearsed, not assumed | Two-tenant test suite PASS; rollback rehearsed |
| **P7d — Enable multi-tenancy** | Flip `multi_tenant_enabled`; build tenant-switcher UI | Disable flag + restore default tenant | Full two-tenant E2E |
| **P8 — Onboarding pipeline** | Idempotent onboarding orchestrator; auto-provision starter package; trial-to-paid conversion (institution packages only; individual add-ons still deferred) | Feature flags | E2E institution signup |

**Priority order for `tenant_id` rollout in P7b** (highest cross-tenant surface first):
1. `events` / `event_attendees` / `event_rsvps` / `event_feedback`
2. `groups` / `group_members` / `group_posts` / `group_comments`
3. `mentorship_requests` / `mentorship_relationships` / `mentorship_goals`
4. `conversations` / `dm_messages` / `dm_threads`
5. `job_applications` / `job_alerts` / `offer_letters`
6. `alumni_giving_contributions` / `campaign_contributions`
7. `support_tickets` / `support_ticket_messages`
8. `activity_logs` / `notifications` / `notification_preferences`

---

## 10. Testing & verification (founder-corrected)

- **Build current-schema two-tenant tests FIRST.** The V2 blueprint's `two_tenant_tests.sql` does not prove the live product is safe — it tests a blueprint that isn't applied. Adapt it to the live schema; do not adopt it verbatim.
- Every schema change validated against `supabase/scripts/db_health_check.sql` (repo's designated source of truth, **not `get_advisors()`** — see AGENTS.md: advisor reads stale cache, has false positives).
- Each phase has an **explicit rollback rehearsal**, not just a rollback file. "Rollback after backfill" is not assumed safe.
- `create_institution()` lockdown ships with a targeted regression test (alumni/student cannot create active tenant).

---

## 11. What this plan deliberately does NOT do (scope locks)

- **No monorepo / shared-package extraction** (D7 — refactor, not a prerequisite for safe tenancy).
- **No individual alumni/employer paid add-ons** in this plan (D7 — institution packages first; tenant package + caps authoritative).
- **No commercial pricing lock** — legacy ₹/$ seed values are placeholders; pricing is a later commercial decision after the catalog is complete and dependency-resolved.
- **No Penpot template edits** (locked per AGENTS.md).
- **No live DB mutations in this document** — this is a proposal/triage synthesis. P0 lockdown is the first executable step and requires explicit approval.
- **No cross-project work** (project scope lock — ForgeCircle only).

---

## 12. Open items for Ashwin (none blocking P-1/P0)

1. Adopt V2 blueprint's `implementation_officer` enum value as-is with "Implementation Officer" as UI display label only? (Defaulting to **yes** — renaming the enum has no functional benefit.)
2. Confirm `tenant_seat_pools` category split: `alumni_and_student` (shared) + `staff`? Or additional categories (e.g. `employer_seats`)?
3. Confirm pending-institution-review flow notifies `platform_owner` + `implementation_officer` (not just `platform_admin`)?

---

## 13. First executable step (awaiting approval)

**P-1 (table disposition) + P0 (`create_institution()` lockdown) are the first two executable steps.** P-1 is read-only analysis (no schema change). P0 is a single reversible RPC change with a regression test. Both are small, reversible, and gated. No further phase begins until P-1's disposition doc is reviewed and P0's regression test passes.

**This is a proposal and triage synthesis, not an implemented or verified migration.** No files were edited. No DB changes were made.
