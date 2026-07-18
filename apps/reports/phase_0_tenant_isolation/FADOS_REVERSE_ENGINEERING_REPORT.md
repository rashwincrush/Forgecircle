# FADOS Reverse Engineering Report — Phase 1 Multi-Tenant Isolation

**Date:** 2026-07-20
**Mode:** Discovery (read-only, no edits)
**Scope:** Verify Phase 1A-1G implementation against live database state
**Method:** 4-stage verification (schema, constraints, RLS, data)

---

## Stage 1: Schema State Verification

### What was checked
- 49 Tier 1 tables expected to have `tenant_id` column
- All 49 expected to be `NOT NULL`
- 18 tables expected to have `scope_type` column (14 audit + 4 admin/platform)

### What was found

| Check | Expected | Actual | Status |
|---|---|---|---|
| Tables with `tenant_id` | 49 | 49 | PASS |
| Tables with `tenant_id NOT NULL` | 49 | 49 | PASS |
| Tables with `scope_type` | 18 | 18 | PASS |
| Tables with NULL `scope_type` rows | 0 | 0 | PASS |

### Anomalies
1. `csv_import_history` and `import_batches` have `tenant_id` default = NULL (original 13, pre-existing). All other 47 tables have default = `'00000000-0000-0000-0000-000000000001'::uuid`.
2. ~130 other tables do NOT have `tenant_id` — expected (Tier 2/3 derive tenant from parent FKs).

### Verdict: PASS

---

## Stage 2: Constraint Verification

### What was checked
- 15 new FK constraints (4 Tier 2 + 11 Tier 3)
- 36 new tenant_id indexes (Phase 1A)
- 13 original Tier 1 tables for tenant_id indexes

### What was found

| Check | Expected | Actual | Status |
|---|---|---|---|
| FK constraints present | 15 | 15 | PASS |
| FK constraints valid (not violated) | 15 | 15 | PASS |
| New tenant_id indexes | 36 | 36 | PASS |
| Original 13 tables with tenant_id index | 13 | 0 | **FAIL** |

### FINDING #1: Missing tenant_id indexes on original 13 tables

The 13 pre-existing Tier 1 tables have `tenant_id` columns but **no index** on them:

| Table | Has tenant_id | Has index |
|---|---|---|
| companies | YES | NO |
| conversations | YES | NO |
| events | YES | NO |
| groups | YES | NO |
| jobs | YES | NO |
| mentorship_relationships | YES | NO |
| notifications | YES | NO |
| placement_drives | YES | NO |
| reports | YES | NO |
| admin_notifications | YES | NO |
| feature_access_audit | YES | NO |
| csv_import_history | YES | NO |
| import_batches | YES | NO |

**Impact:** When RLS policies use `tenant_id = current_tenant_id()`, queries on these 13 tables will do full table scans. Performance degradation under load.

**Root cause:** Phase 1A only added indexes to the 36 new tables. The original 13 were not indexed.

**Severity:** P2 (performance, not security)

### Verdict: PASS with 1 finding (P2)

---

## Stage 3: RLS Policy Verification

### What was checked
- 7 new RLS policies on `activity_events`
- Full health check script (10 checks)

### What was found

#### activity_events policies (7/7 verified)

| Policy | CMD | USING | WITH CHECK | Status |
|---|---|---|---|---|
| ae_select_tenant | SELECT | `tenant_id = current_tenant_id()` | — | PASS |
| ae_select_platform_admin | SELECT | `is_platform_admin()` | — | PASS |
| ae_insert_tenant | INSERT | — | `tenant_id = current_tenant_id() AND (actor_id = auth.uid() OR source IN (...))` | PASS |
| ae_insert_platform_admin | INSERT | — | `is_platform_admin()` | PASS |
| ae_update_tenant_admin | UPDATE | `tenant_id = current_tenant_id() AND is_tenant_admin()` | same | PASS |
| ae_delete_tenant_admin | DELETE | `tenant_id = current_tenant_id() AND is_tenant_admin()` | — | PASS |
| ae_delete_platform_admin | DELETE | `is_platform_admin()` | — | PASS |

#### Health check results (10 checks)

| Check | Expected | Actual | Status |
|---|---|---|---|
| auth_rls_initplan | 0 | 1 | **FAIL** |
| multiple_permissive | 70 | 73 | **FAIL** |
| no_primary_key | 0 | 0 | PASS |
| unindexed_fk | 0 | 1 | **FAIL** |
| duplicate_index | 0 | 2 | FAIL (pre-existing) |
| anon_executable_sd | 0 | 0 | PASS |
| anon_executable_non_sd | 0 | 0 | PASS |
| rls_enabled_no_policy | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| placement_officer_in_is_admin_like | 1 | 1 | PASS |

### FINDING #2: auth_rls_initplan (P1)

`ae_insert_tenant` policy uses `auth.uid()` directly in WITH CHECK:
```sql
actor_id = auth.uid()
```
This causes an init plan per row. Should use subquery pattern:
```sql
actor_id = (SELECT auth.uid() AS uid)
```

**Severity:** P1 (performance under insert load)

### FINDING #3: unindexed_fk (P2)

`user_rate_limits.fk_user_rate_limits_user_id` — FK added but index not created (I forgot the `CREATE INDEX` statement for this table because it has a composite primary key on `(user_id, action_type)`).

**Note:** The PK on `(user_id, action_type)` may actually cover this FK. Need to verify.

**Severity:** P2 (may be false positive if PK covers it)

### FINDING #4: multiple_permissive (expected, not a bug)

Count went from 70 to 73. The 3 new pairs are from `activity_events`:
- 2 SELECT policies (tenant + platform_admin)
- 2 DELETE policies (tenant_admin + platform_admin)
- 2 INSERT policies (tenant + platform_admin) — but INSERT only counts as 1 pair

This is the expected pattern for tenant + platform admin separation. The expected count should be updated to 73.

**Severity:** Not a bug — update expected count in health check.

### Verdict: PASS with 2 findings (P1 initplan, P2 unindexed_fk)

---

## Stage 4: Data State Verification

### What was checked
- NULL tenant_id count across all 49 Tier 1 tables
- Orphan FK count across all 15 new FK tables
- Admin/super_admin membership count
- Orphan tenant_memberships
- scope_type NULL count across 18 tables

### What was found

| Check | Expected | Actual | Status |
|---|---|---|---|
| Tables with 0 NULL tenant_id | 49 | 49 | PASS |
| FK tables with 0 orphans | 15 | 15 | PASS |
| Admin memberships = admin users | 20 | 20 | PASS |
| All profiles have memberships | 82 | 82 | PASS |
| Orphan tenant_memberships | 0 | 4 | **FAIL** (pre-existing) |
| Tables with 0 NULL scope_type | 18 | 18 | PASS |

### FINDING #5: 4 orphan tenant_memberships (pre-existing)

4 tenant_memberships rows reference user_ids that don't exist in profiles. This is a pre-existing data integrity issue, not introduced by Phase 1E.

**Severity:** P3 (pre-existing, not Phase 1 related)

### Verdict: PASS (all Phase 1 data is clean; 4 pre-existing orphans noted)

---

## Contradiction Ledger

| # | Claim | Reality | Severity | Introduced by |
|---|---|---|---|---|
| 1 | "All 49 Tier 1 tables have tenant_id indexes" | 36 new tables indexed; 13 original tables NOT indexed | P2 | Phase 1A (omission) |
| 2 | "activity_events RLS is P16-clean" | P16 check passes, but auth_rls_initplan fails (1 policy) | P1 | Phase 1F (ae_insert_tenant) |
| 3 | "All 15 new FKs have indexes" | user_rate_limits FK may lack index (PK may cover) | P2 | Phase 1D (omission) |
| 4 | "multiple_permissive = 70" | Now 73 (3 new pairs from activity_events) | Info | Phase 1F (expected) |
| 5 | "0 orphan memberships" | 4 pre-existing orphan memberships | P3 | Pre-existing |

---

## ClaimSafety Checkpoint

```
What is proven:
  - 49/49 Tier 1 tables have tenant_id NOT NULL (direct query)
  - 0 NULL tenant_id rows across all 49 tables (direct count)
  - 15/15 new FK constraints exist and are valid (information_schema)
  - 0 orphaned FK rows across all 15 new FK tables (direct count)
  - 20/20 admin/super_admin memberships match admin users (direct count)
  - 7/7 activity_events RLS policies exist with correct cmd types (pg_policies)
  - for_all_missing_using = 0 (P16 health check clean)
  - 18/18 scope_type tables have 0 NULL scope_type rows

What is assumed:
  - ~130 tables without tenant_id are Tier 2/3 (derive from parent FKs)
  - The 4 orphan memberships are pre-existing (not introduced by Phase 1E)
  - duplicate_index = 2 is pre-existing (not introduced by Phase 1)

What is unknown:
  - Whether user_rate_limits PK on (user_id, action_type) covers the FK
  - Whether the 13 missing indexes cause measurable performance issues
  - Whether the auth_rls_initplan issue causes measurable insert slowdown

What is contradicted:
  - Claim "all tables indexed" vs reality "13 original tables not indexed"
  - Claim "health check clean" vs reality "auth_rls_initplan = 1, unindexed_fk = 1"

What is not tested:
  - Two-tenant isolation test (Gate 2 — not yet run)
  - RLS policy enforcement under authenticated user context
  - Insert performance with auth.uid() init plan

What is blocked:
  - Gate 2 (two-tenant test plan) — requires manual execution

Allowed claim:
  "Phase 1A-1F schema and data changes are correctly applied to the live database.
   49 Tier 1 tables have tenant_id NOT NULL with 0 NULL rows.
   15 new FK constraints are valid with 0 orphans.
   20 admin memberships match 20 admin users.
   activity_events has 7 tenant-scoped RLS policies with P16 check clean.
   3 findings: P1 initplan, P2 missing indexes (13+1), P3 pre-existing orphans."

Forbidden claim:
  "Phase 1 is production-ready and fully verified."
  "activity_events RLS has zero performance issues."
  "All Tier 1 tables are indexed for tenant queries."

Next action:
  1. Fix P1: Rewrite ae_insert_tenant to use (SELECT auth.uid() AS uid) subquery
  2. Fix P2: Add tenant_id indexes to 13 original Tier 1 tables
  3. Fix P2: Verify user_rate_limits PK coverage; add index if needed
  4. Update health check expected count: multiple_permissive 70 → 73
  5. Run Gate 2: Two-tenant isolation test plan

Gate tag: [CONDITIONAL — 3 findings must be fixed before Gate 2]
```

---

## Architecture Reconstruction Summary

### What the database actually has after Phase 1

```
Tier 1 (49 tables):
  - tenant_id: uuid, NOT NULL, default '00000000-...001'
  - scope_type: text (18 tables only), default 'tenant'
  - 36 tables have idx_{table}_tenant_id
  - 13 tables DO NOT have tenant_id index (FINDING #1)

Tier 2 (4 tables):
  - FK to parent: group_membership_audit→groups, notification_delivery_log→notifications,
    profile_approval_log→profiles, event_groups→groups
  - All 4 FKs valid, 0 orphans

Tier 3 (11 tables):
  - FK to profiles: auth_deletion_queue, deletion_queue, mentor_availability,
    resume_profiles, revoked_sessions, user_data_exports, user_rate_limits,
    user_roles, profile_views(viewer_id), user_invitations, avatar_oauth_backup
  - All 11 FKs valid, 0 orphans
  - user_rate_limits may lack covering index (FINDING #3)

activity_events RLS:
  - 7 policies (SELECT×2, INSERT×2, UPDATE×1, DELETE×2)
  - P16 clean (for_all_missing_using = 0)
  - auth_rls_initplan = 1 (FINDING #2)

tenant_memberships:
  - 82 memberships for 82 profiles
  - 20 admin/super_admin memberships = 20 admin users
  - 4 orphan memberships (pre-existing, FINDING #5)
```

---

## Handoff

| Finding | Severity | Fix needed | Phase |
|---|---|---|---|
| #1: 13 missing tenant_id indexes | P2 | Add indexes | Phase 1H |
| #2: auth_rls_initplan in ae_insert_tenant | P1 | Rewrite with subquery | Phase 1H |
| #3: user_rate_limits unindexed FK | P2 | Verify PK coverage, add if needed | Phase 1H |
| #4: multiple_permissive expected count | Info | Update health check | Phase 1H |
| #5: 4 orphan memberships | P3 | Clean up or document | Phase 2 |

**Recommendation:** Fix findings #1-#4 as Phase 1H before running Gate 2.
