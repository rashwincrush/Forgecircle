# ForgeCircle V2 — Complete Blueprint Pack

**Date:** 2026-07-19  
**Project:** PROJ-FORGECIRCLE  
**Mode:** Design/blueprint only. No live database changes.  
**Source context:** current repo, `supabase/main_schema.sql`, Phase 0 tenant matrix, Phase 1A-1H implementation record, Step 2 nine-table audit, and Ashwin’s tenant architecture vision.

## Founder verdict

ForgeCircle should move toward a clean V2 target schema, but not by replacing the live database immediately.

The safest path is:

1. Stabilize the current live DB by fixing Step 2 P0/P1 tenant-boundary issues.
2. Build V2 in an isolated Supabase branch/project.
3. Map existing 222 public tables into V2 dispositions.
4. Rehearse migration with sample/anonymized data.
5. Run two-tenant tests.
6. Cut over only after evidence, not confidence.

## What V2 means

V2 is a brand-new clean schema target. It does not mean throwing away the product. It means redesigning the database foundation so the same ForgeCircle product concepts sit on a cleaner tenant architecture.

| Current live DB | V2 target |
|---|---|
| 222 public tables with legacy history | smaller, cleaner, domain-grouped schema |
| global `admin` / `super_admin` ambiguity | separated platform and tenant memberships |
| RLS added over time | RLS designed into table ownership from day one |
| duplicate audit/activity tables | canonical audit event model |
| mixed module/pricing/data concerns | modules and entitlements separate from tenant isolation |
| tenant boundary still being proven | tenant boundary tested with two-tenant scenarios before rollout |

---

# Blueprint 1 — Core Tenant Architecture

## Purpose

Define the permanent foundation for multi-tenant ForgeCircle.

## Core principle

One institution/college = one tenant.

Tenant isolation must not depend on pricing, package size, alumni count, or module choices. Pricing and packaging are commercial layers; tenant isolation is a security/data ownership layer.

## Core tables

| Area | Tables |
|---|---|
| Tenants | `tenants` |
| Identity | `profiles` |
| Platform authority | `platform_memberships` |
| Tenant authority | `tenant_memberships` |
| Modules | `module_catalog`, `tenant_module_entitlements` |
| Audit | `audit_events` |
| Support access | `support_access_sessions` |

## Tenant lifecycle

| Status | Meaning |
|---|---|
| `discovery` | Institute data/forms/modules are being collected |
| `implementation` | Implementation admin configures setup |
| `active` | Tenant is live |
| `suspended` | Temporarily blocked |
| `retirement_pending` | Retirement requested, awaiting platform owner approval |
| `retired` | Tenant retired after approval |

## Platform roles

| Role | Scope |
|---|---|
| `platform_owner` | Ashwin/founder-level authority; final approval for destructive institute actions |
| `platform_admin` | Operates platform; cannot retire/delete tenant without platform owner approval |
| `implementation_admin` | Configures onboarding/discovery; cannot create/delete tenants independently |
| `support_admin` | Time-bound support access only |
| `billing_admin` | Billing/package operations |
| `auditor` | Read-only audit/compliance view |

## Tenant roles

| Role | Scope |
|---|---|
| `tenant_owner` | Top college stakeholder; owns the institute tenant |
| `tenant_admin` | College-side admin |
| `placement_admin` | Placement module lead |
| `placement_officer` | Placement operations |
| `alumni_admin` | Alumni/community operations |
| `content_moderator` | Content moderation inside tenant |
| `employer` | Employer/recruiter access |
| `mentor` | Mentorship access |
| `alumni` | Alumni user |
| `student` | Student user |
| `member` | Basic tenant member |

## Hard rule

Do not use `profiles.role` as the source of truth for platform or tenant authority in V2.

Use:

- `platform_memberships` for platform-side power;
- `tenant_memberships` for college/institute-side power.

---

# Blueprint 2 — Module and Data Domain Blueprint

## Purpose

Define how the product modules map into a cleaner schema.

## Domains

| Domain | Purpose | Tenant model |
|---|---|---|
| Identity/Admin | profiles, memberships, institute users | tenant + platform |
| Alumni Directory | alumni/student searchable profiles | profile/tenant scoped |
| Groups/Community | groups, posts, members, polls, resources | Tier 1 group roots + Tier 2 children |
| Events | events, RSVPs, attendees, feedback, payments | Tier 1 events + Tier 2 children |
| Jobs/Placements | jobs, companies, drives, applications, offers | Tier 1 roots + parent-join children |
| Mentorship | programs, relationships, sessions, goals, feedback | tenant roots + relationship children |
| Messaging | conversations, participants, messages, DMs | tenant root + participant checks |
| Notifications | notifications, delivery logs, digests | tenant/user scoped |
| Imports | import batches and rows | tenant batch root + child rows |
| Audit/Support | audit events, support sessions, impersonation | tenant/platform scoped |
| Global Catalogs | degrees, templates, module catalog | global unless tenant override exists |

## Table tier rules

| Tier | Rule | Example |
|---|---|---|
| Tier 1 | Tenant-owned root has direct `tenant_id` | `jobs`, `events`, `groups`, `companies` |
| Tier 2 | Child inherits tenant from parent FK | `event_rsvps -> events`, `group_posts -> groups` |
| Tier 3 | User-owned record derives tenant from `profiles` | `resume_profiles`, `profile_bookmarks` |
| Tier 4 | Global/platform catalog; no tenant_id by default | `module_catalog`, `degrees`, `template_packs` |

## Module/package separation

Modules should not change the tenant data model.

Use:

- `module_catalog` for available modules;
- `tenant_module_entitlements` for tenant-specific enabled/disabled state;
- feature checks for access;
- no tenant data leaks when a module is disabled.

## Recommended V2 module order

1. Identity/Admin
2. Audit/Support
3. Groups/Community
4. Events
5. Jobs/Placements
6. Alumni Directory
7. Messaging
8. Mentorship
9. Notifications
10. Imports
11. Global Catalogs and tenant overrides

---

# Blueprint 3 — RLS and Security Blueprint

## Purpose

Prevent cross-tenant data leakage by making RLS predictable and testable.

## RLS helper functions

| Function | Purpose |
|---|---|
| `current_tenant_id()` | Returns caller’s selected active tenant |
| `is_platform_admin()` | Platform owner/admin authority |
| `is_platform_owner()` | Founder/final authority |
| `is_tenant_admin(tenant_id)` | Tenant owner/admin authority for a specific tenant |
| `fc_tenant_visible(tenant_id)` | Tenant visible if current tenant or platform admin |

## RLS design rules

1. Every exposed public table must have RLS enabled.
2. Tier 1 roots use direct `tenant_id`.
3. Tier 2 children use `EXISTS` parent join.
4. Tier 3 user tables derive through `profiles.tenant_id`.
5. Global Tier 4 tables must be explicitly read-only/global.
6. INSERT/UPDATE policies must include `WITH CHECK`.
7. Do not use broad global admin helpers without tenant predicates.
8. Do not use permissive tenant-scope policy as the only tenant boundary.
9. SECURITY DEFINER functions must revoke `PUBLIC` and `anon` execute unless explicitly safe.
10. Every policy change must run the DB health check.

## Known current risks to avoid in V2

| Risk | V2 prevention |
|---|---|
| global admin write on tenant tables | tenant admin scoped policy + platform owner/admin override |
| profile `tenant_id` tampering | restrictive tenant baseline + own-profile update check |
| child table trusts denormalized tenant_id | parent-join RLS |
| audit visible to all tenant users | tenant-admin/platform-admin audit SELECT |
| orphan tenant IDs | FK to `tenants(id)` after cleanup |
| stale health-check expectations | source-of-truth `supabase/scripts/db_health_check.sql` |

## Two-tenant test categories

| Category | Required proof |
|---|---|
| Positive access | Tenant A can access Tenant A data |
| Negative access | Tenant A cannot access Tenant B data |
| Write isolation | Tenant A cannot insert/update rows into Tenant B |
| Role isolation | Tenant admin cannot act as platform admin |
| Platform access | Platform admin can access only approved support/admin surfaces |
| Audit | Tenant audit and platform audit are separated |
| Support session | Support access is approved, time-boxed, and logged |

## Gate

Do not enable `multi_tenant_enabled` until two-tenant authenticated tests pass.

---

# Blueprint 4 — Migration and Cutover Blueprint

## Purpose

Move from current live database toward V2 safely.

## Current reality

The live DB is not empty. It has:

- 222 public base tables;
- 658 RLS policies at last schema backup;
- 979 public functions at last schema backup;
- active migration history;
- legacy/duplicate tables;
- existing tenant hardening work already applied.

So the correct strategy is not direct replacement.

## Migration phases

| Phase | Goal | Status |
|---|---|---|
| A | Stabilize live DB P0/P1 tenant risks | Next immediate work |
| B | Create isolated V2 branch/project | Future |
| C | Map 222 current tables to V2 destinations | Needed |
| D | Rehearse data migration | Needed |
| E | Production cutover decision | Future, only after tests |

## Phase A — live stabilization

Fix Step 2 P0/P1 issues:

- `tenant_memberships`
- `tenant_customizations`
- `tenant_entitlements`
- `tenant_feature_flags`
- `profiles`
- `import_batch_rows`

Then:

1. Re-run nine-table audit.
2. Run DB health check.
3. Run Gate 2 two-tenant tests.

## Phase B — isolated V2 environment

1. Create Supabase branch or separate project.
2. Apply V2 core schema.
3. Add modules in waves.
4. Seed Tenant A and Tenant B.
5. Run two-tenant tests.

## Phase C — table disposition map

Every current table needs one disposition:

| Disposition | Meaning |
|---|---|
| migrate | move data into V2 table |
| merge | combine with another table |
| archive | keep historical data, not active app path |
| drop | remove only if proven unused and backed up |
| compatibility view | keep old app read path during transition |

## Phase D — rehearsal

1. Use anonymized/sample data.
2. Validate row counts.
3. Validate FK/orphan checks.
4. Validate tenant IDs.
5. Validate RLS.
6. Validate app flows.

## Phase E — cutover

Only after rehearsal:

1. final backup;
2. write freeze;
3. migration;
4. health check;
5. two-tenant tests;
6. app switch;
7. rollback window.

## Cutover rule

No production cutover without Ashwin approval.

---

# Blueprint 5 — Admin/Ops Workflow Blueprint

## Purpose

Represent Ashwin’s operating vision in the data model and permissions.

## Platform-side workflows

| Workflow | Owner | Rule |
|---|---|---|
| Create institute/tenant | platform owner/admin | allowed |
| Retire/delete institute | platform owner final approval | platform admin cannot do alone |
| Discovery setup | implementation admin | can configure fields/templates, cannot create/delete institute |
| Support access | support admin | approved/time-boxed/audited |
| Billing/package management | billing/platform admin | separate from data isolation |
| Platform reporting | platform owner/admin | aggregate/reporting only unless support rules allow detail |

## Tenant-side workflows

| Workflow | Owner |
|---|---|
| Tenant branding/logo/settings | tenant owner/admin |
| Tenant admins | tenant owner |
| Placement officers | tenant owner/admin |
| Alumni/student management | tenant admin |
| Module usage | tenant owner/admin within enabled entitlements |
| Content moderation | tenant moderator/admin |

## Support access model

| Access type | Approval |
|---|---|
| metadata-only support | platform admin approval + tenant notification |
| content/profile/application access | tenant owner approval |
| break-glass access | platform owner approval + audit event |

## Audit model

Every privileged action should create an audit event:

- actor;
- actor role;
- tenant;
- action;
- entity;
- before/after where applicable;
- support session if any;
- timestamp.

## Institute lifecycle

1. Discovery
2. Implementation
3. Tenant owner verification
4. Active
5. Suspended if needed
6. Retirement requested
7. Platform owner approval
8. Retired/archive

## Forbidden ops shortcuts

- platform admin cannot silently delete/retire institute;
- implementation admin cannot create tenants unless also platform admin;
- support admin cannot browse tenant content without approved session;
- tenant admin cannot see another tenant;
- pricing package cannot override tenant isolation.

---

# Recommended next steps

## Immediate work on current live DB

1. Prepare Step 2 P0/P1 fix proposal.
2. Review SQL.
3. Apply only after Ashwin approval.
4. Re-audit six affected tables.
5. Run DB health check.
6. Run Gate 2 two-tenant tests.

## V2 blueprint work

1. Expand `000_bootstrap_core.sql` into module-specific SQL files.
2. Create table disposition map for all 222 live public tables.
3. Create V2 seed data plan.
4. Create V2 two-tenant test suite.
5. Create isolated Supabase branch/project only after current P0/P1 fixes are resolved.

## Do not do yet

- do not apply V2 blueprint to production;
- do not rebuild live DB;
- do not enable `multi_tenant_enabled`;
- do not start Tier 2/3 rollout before P0/P1 fixes are re-audited;
- do not claim full tenant isolation is proven.

---

# File references

| Artifact | Location |
|---|---|
| V2 core SQL blueprint | `supabase/schema_blueprints/forgecircle_v2/000_bootstrap_core.sql` |
| V2 migration strategy | `supabase/schema_blueprints/forgecircle_v2/MIGRATION_STRATEGY.md` |
| This complete blueprint pack | `supabase/schema_blueprints/forgecircle_v2/ALL_BLUEPRINTS.md` |
| Current main schema snapshot | `supabase/main_schema.sql` |
| Timestamped schema backup | `supabase/schema_backups/2026-07-19_forgecircle/full_linked_schema.sql` |
