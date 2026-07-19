# ForgeCircle V2 Greenfield Database Schema Blueprint

**Date:** 2026-07-19  
**Project:** PROJ-FORGECIRCLE  
**Mode:** Design / blueprint only. No live database changes.

## Purpose

This folder defines the recommended clean-slate database direction for ForgeCircle, based on the current repo, live schema backup, tenant-isolation matrix, Phase 1A-1H implementation record, and Step 2 nine-table audit.

It is not a migration to apply directly to the current production database. It is the target architecture for a future isolated Supabase branch or new project.

## Current safety position

Do not rebuild the live ForgeCircle database from scratch.

The live DB has active history, migrations, RLS policies, functions, and data assumptions. A full rebuild must happen only in an isolated branch/project, then be compared and tested before any production cutover.

## Target architecture

ForgeCircle V2 uses:

- one shared Supabase database for normal tenants;
- one institution/college = one tenant;
- direct `tenant_id` on tenant-owned root tables;
- parent-join RLS for child tables;
- `profiles.tenant_id` only as identity/default-tenant anchor, not as a global admin escape hatch;
- separate platform roles (`platform_memberships`) and tenant roles (`tenant_memberships`);
- canonical `audit_events` for every tenant/platform/support action;
- explicit `support_access_sessions` for break-glass support access — platform staff can read or write tenant data only with an approved, active, non-expired support session;
- module/package entitlement tables (`module_catalog`, `tenant_module_entitlements`) enforced at RLS boundaries so a disabled module blocks tenant data access;
- global catalogs separated from tenant overrides.

## Files

### Schema (apply in order)

| File | Purpose |
|---|---|
| `000_bootstrap_core.sql` | Greenfield core schema: tenants, profiles, memberships, audit, support, modules, RLS helpers, example Tier 1 roots (groups, events, jobs) |
| `001_module_identity_admin.sql` | Identity/admin domain: admin actions, moderation, consents, invitations, rate limits |
| `002_module_alumni_directory.sql` | Alumni directory domain: education, resumes, achievements, social links, bookmarks, views, alumni profiles |
| `003_module_groups_community.sql` | Groups/community domain: groups, memberships, posts, comments, reactions, networking |
| `004_module_events.sql` | Events domain: events, RSVPs, sessions, feedback, surveys |
| `005_module_jobs_placements.sql` | Jobs/placements domain: companies, drives, applications, offers, eligibility, job alerts |
| `006_module_mentorship.sql` | Mentorship domain: programs, mentors, mentees, relationships, sessions, goals, feedback |
| `007_module_messaging.sql` | Messaging domain: conversations, participants, messages, DM threads |
| `008_module_notifications.sql` | Notifications domain: notification records, templates, preferences, digests |
| `009_module_imports.sql` | Imports domain: import batches and rows |
| `010_module_global_catalogs.sql` | Global catalogs: industries, skills, locations, degrees, companies, institutions |
| `011_module_audit_support.sql` | Audit/support domain: support tickets, notes, external references |
| `012_v2_indexes.sql` | Backfill non-partial B-tree indexes for unindexed foreign keys (run after all module files) |

### Planning / test fixtures

| File | Purpose |
|---|---|
| `seed_data.sql` | Deterministic two-tenant seed fixture for isolated V2 environments only |
| `two_tenant_tests.sql` | `BEGIN ... ROLLBACK` RLS test suite for the two-tenant fixture |
| `TWO_TENANT_TEST_SUITE.md` | Description of the test suite, UUIDs, counts, and known findings |
| `SEED_DATA_PLAN.md` | Seed data plan and fixed UUID legend |
| `TABLE_DISPOSITION_MAP.md` | Index and summary of the live public table disposition map |
| `TABLE_DISPOSITION_MAP_part1.md` | Identity/admin, alumni directory, groups/community dispositions |
| `TABLE_DISPOSITION_MAP_part2.md` | Events, jobs/placements, mentorship, messaging dispositions |
| `TABLE_DISPOSITION_MAP_part3.md` | Notifications, imports, audit/support, global catalogs dispositions |
| `MIGRATION_STRATEGY.md` | Safe path from current live DB to the V2 target |

## Apply order for an isolated V2 environment

1. Create the isolated Supabase branch/project.
2. Apply `000_bootstrap_core.sql`.
3. Apply module files `001` through `011` in order.
4. Apply `012_v2_indexes.sql`.
5. Apply `seed_data.sql`.
6. Run `two_tenant_tests.sql` with `psql -v ON_ERROR_STOP=1`.
7. Run `supabase/scripts/db_health_check.sql`.
8. Verify no cross-tenant reads/writes under authenticated context.

### Local Docker/Postgres validation caveats

Supabase-managed roles and the `auth` schema differ from a stock Postgres container. If you validate the blueprint in a local Docker instance, run these environment-specific grants once after applying the schema:

```sql
ALTER ROLE service_role WITH BYPASSRLS;
GRANT SELECT, INSERT, UPDATE, DELETE ON ALL TABLES IN SCHEMA public, auth, extensions TO authenticated, service_role;
GRANT USAGE ON SCHEMA public, auth, extensions TO authenticated, service_role;
```

A stock `auth.users` table may also be missing columns that Supabase manages (`encrypted_password`, `email_confirmed_at`, `raw_user_meta_data`, `updated_at`). For local validation only, add them before running `seed_data.sql`:

```sql
ALTER TABLE auth.users
  ADD COLUMN IF NOT EXISTS encrypted_password text,
  ADD COLUMN IF NOT EXISTS email_confirmed_at timestamptz,
  ADD COLUMN IF NOT EXISTS raw_user_meta_data jsonb,
  ADD COLUMN IF NOT EXISTS updated_at timestamptz;
```

These are Supabase defaults in the hosted platform and are not included in the blueprint SQL.

## Non-negotiable gates before applying anywhere

1. Create isolated Supabase branch/project.
2. Apply blueprint only to isolated environment.
3. Load seed data for two tenants.
4. Run two-tenant positive and negative RLS tests.
5. Run `supabase/scripts/db_health_check.sql`.
6. Verify no cross-tenant reads/writes under authenticated context.
7. Review rollback/cutover plan.
8. Ashwin approval before any production migration/cutover.

## Immediate recommendation

Use this blueprint as the target while continuing current live DB hardening:

1. Fix Step 2 P0/P1 issues.
2. Re-audit the six affected tables.
3. Run Gate 2 two-tenant authenticated tests.
4. Continue Phase 2 RLS rollout in controlled waves.
5. Use V2 blueprint for a future clean rebuild branch, not for immediate production replacement.
