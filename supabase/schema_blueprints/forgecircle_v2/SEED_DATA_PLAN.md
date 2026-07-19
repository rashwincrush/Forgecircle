# ForgeCircle V2 Seed Data Plan

**Date:** 2026-07-19
**Project:** PROJ-FORGECIRCLE
**Mode:** Blueprint / fixture for an isolated V2 Supabase branch or project only.
**Companion SQL:** `supabase/schema_blueprints/forgecircle_v2/seed_data.sql`

## Purpose

Provide a deterministic, idempotent seed fixture for a greenfield ForgeCircle V2 environment. The fixture is intended to be loaded **after** `000_bootstrap_core.sql` (and any future module DDL) in an isolated Supabase branch/project. It must **never** be applied to the live production database.

The seed is designed so the two-tenant test suite can reference stable primary keys, exercise cross-tenant boundaries, and validate module entitlements without touching production data.

## Fixed UUID scheme

All primary keys are deterministic. The scheme uses the nil-UUID prefix `00000000-0000-0000-0000-` followed by a sequential 12-character hex suffix.

Example: `00000000-0000-0000-0000-000000000001` is tenant-a.

The full mapping lives inside `seed_data.sql` as a comment legend. The plan below lists the major entities.

## Tenants

| Slug      | Legal name     | Timezone     | Status |
|-----------|----------------|--------------|--------|
| tenant-a  | Acme College   | Asia/Kolkata | active |
| tenant-b  | Beta Institute | Asia/Kolkata | active |

## Users and roles

Two platform-side users and 14 tenant-side users are created. Some users are intentionally present in both tenants with different default tenants.

| User                         | Default tenant | Platform role  | Tenant A role | Tenant B role |
|------------------------------|----------------|----------------|---------------|---------------|
| Ashwin (platform owner)      | tenant-a       | platform_owner | —             | —             |
| Priya (platform admin)       | tenant-a       | platform_admin | —             | —             |
| Ravi (acme owner)            | tenant-a       | —              | tenant_owner  | member        |
| Sneha (acme admin)           | tenant-a       | —              | tenant_admin  | —             |
| Arun (acme placement)        | tenant-a       | —              | placement_admin | —           |
| Meera (acme alumni)          | tenant-a       | —              | alumni        | —             |
| Kiran (acme student)         | tenant-a       | —              | student       | —             |
| Latha (acme member)          | tenant-a       | —              | member        | —             |
| Vijay (beta owner)           | tenant-b       | —              | —             | tenant_owner  |
| Anita (beta admin)           | tenant-b       | —              | alumni        | tenant_admin  |
| Suresh (beta placement)      | tenant-b       | —              | —             | placement_admin |
| Divya (beta alumni)          | tenant-b       | —              | —             | alumni        |
| Nikhil (beta student)        | tenant-b       | —              | —             | student       |
| Pooja (beta member)          | tenant-b       | —              | —             | member        |

Cross-tenant design:
- Ravi (default tenant-a) is also a member of tenant-b.
- Anita (default tenant-b) is also an alumni of tenant-a.

## Module catalog

The following modules are seeded in `module_catalog`:

`alumni_directory`, `groups`, `events`, `jobs`, `mentorship`, `messaging`, `notifications`, `imports`, `audit_support`.

## Tenant module entitlements

- **Acme College (tenant-a):** all nine modules are enabled.
- **Beta Institute (tenant-b):** subset enabled — `alumni_directory`, `groups`, `events`, `jobs`, `notifications`, `audit_support`. `mentorship`, `messaging`, and `imports` are explicitly disabled.

## Domain sample data

The seed creates the following sample records:

- **Groups:** one per tenant, each with an admin member and a regular member.
- **Events:** one per tenant, each with one `going` RSVP.
- **Jobs:** one per tenant.
- **Alumni profiles:** one for each tenant plus a cross-tenant alumni profile.
- **Mentorship program:** one active program in tenant-a.
- **Messages:** one group conversation per tenant, each with two participants and one message.
- **Notifications:** one notification per tenant.
- **Imports:** one batch per tenant with sample rows.
- **Audit events:** five audit events covering tenant creation, user addition, group creation, job posting, and support session approval.
- **Support access session:** one active, approved support session for tenant-a.

## Idempotency and safety

- All inserts use `INSERT ... ON CONFLICT DO NOTHING`.
- The fixture assumes `000_bootstrap_core.sql` and module files `001` through `011` have already been applied in an isolated V2 branch/project.
- Because `tenants` references `profiles` (owner/created_by/approved_by) and `profiles` references `tenants` (tenant_id/default_tenant_id), the seed inserts tenants with null ownership FKs, then inserts profiles, then backfills the tenant FKs.
- Header and footer comments repeat the isolation warning: this file is for V2 test/branch environments only and must not be applied to the live ForgeCircle database.
- Timestamps use `now()` and relative intervals, so each isolated run produces current timestamps while primary keys stay fixed.

## Reference — key fixed UUIDs

| Suffix | Entity |
|--------|--------|
| 000000000001 | tenant-a (Acme College) |
| 000000000002 | tenant-b (Beta Institute) |
| 000000000003 | Ashwin — platform owner |
| 000000000004 | Priya — platform admin |
| 000000000005 | Ravi — Acme owner / Beta member |
| 000000000006 | Sneha — Acme admin |
| 000000000007 | Arun — Acme placement admin |
| 000000000008 | Meera — Acme alumni |
| 000000000009 | Kiran — Acme student |
| 00000000000a | Latha — Acme member |
| 00000000000b | Vijay — Beta owner |
| 00000000000c | Anita — Beta admin / Acme alumni |
| 00000000000d | Suresh — Beta placement admin |
| 00000000000e | Divya — Beta alumni |
| 00000000000f | Nikhil — Beta student |
| 000000000010 | Pooja — Beta member |
| 000000000011 | module: alumni_directory |
| 000000000012 | module: groups |
| 000000000013 | module: events |
| 000000000014 | module: jobs |
| 000000000015 | module: mentorship |
| 000000000016 | module: messaging |
| 000000000017 | module: notifications |
| 000000000018 | module: imports |
| 000000000019 | module: audit_support |

The remaining fixed UUIDs (entitlements, memberships, groups, events, jobs, messages, notifications, import batches, audit events, etc.) follow sequentially in `seed_data.sql`.