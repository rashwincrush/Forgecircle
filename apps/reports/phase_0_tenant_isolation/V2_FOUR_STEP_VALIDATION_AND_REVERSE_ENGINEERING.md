# ForgeCircle V2 — Four-Step Validation & Reverse Engineering

**Date:** 2026-07-19  
**Scope:** `supabase/schema_blueprints/forgecircle_v2/*` after the P0/P1 safety fix pass (`71d08821`)  
**Environment:** Isolated local Postgres (localhost:5433), `postgres` superuser  
**Verdict:** PASS with one fixed fixture gap

---

## 1. Scope Freeze (ForgeRouter)

| Item | Value |
|------|-------|
| User request | "Do 4 types of validations and reverse engineering for the work we did now" |
| Interpreted task | Run the ForgeRouter four-step validation (SC/DA/AP/AS) plus a reverse-engineering pass over the V2 database blueprint that was just committed. |
| In-scope | `supabase/schema_blueprints/forgecircle_v2/*`, local validation database, `supabase/scripts/db_health_check.sql` |
| Out-of-scope | Live production DB, frontend code, unrelated repo changes |
| Routing | **Engine:** ForgeAudit Engine (PDOA) + ForgeQA Engine; **Councils:** TechnicalAuditCouncil, DatabaseDataCouncil, SecurityComplianceCouncil, QAEvidenceCouncil; **Personas:** ReverseEngineeringOS, DatabaseRLS, SecurityAudit, QAEngineer, TechnicalDebtAuditor, ClaimContradictionAuditor, AIGeneratedCodeValidator |

---

## 2. Validation 1 — Schema / Technical Audit

### What was checked
- All 109 `public` tables have RLS enabled.
- Security-definer helper functions are granted only to `authenticated` and `service_role`.
- Tenant root policies use `fc_tenant_visible` / `fc_tenant_module_enabled` / `fc_has_active_support_access` instead of blanket `is_platform_admin()`.
- Global catalog / explicit admin surfaces retain `is_platform_admin()` where appropriate.

### Evidence

```text
policies_with_is_platform_admin            |  27
policies_with_fc_tenant_visible            |  85
policies_with_fc_tenant_module_enabled     |  94
policies_with_fc_has_active_support_access | 119
tables_with_rls_enabled                    | 109
tables_without_rls                         |   0
```

Tables still referencing `is_platform_admin()` are all global catalogs or explicit platform-admin surfaces:

```
api_versions, consent_versions, degree_programs, degrees,
email_template_versions, email_templates, feature_catalog,
feature_dependencies, feature_role_permissions, module_templates,
package_features, packages, sub_processors, template_approvals,
template_pack_items, template_packs, tenant_memberships,
tenant_module_entitlements, tenants
audit_events, support_access_sessions
```

`audit_events` and `support_access_sessions` are documented break-glass / session-management surfaces; `tenant_memberships` and `tenant_module_entitlements` are explicit admin surfaces per `TWO_TENANT_TEST_SUITE.md`.

### Verdict
PASS. The intended P0/P1 wiring is in place in the running database.

---

## 3. Validation 2 — RLS & Tenant Isolation (Security Audit)

### What was checked
- Re-ran `two_tenant_tests.sql` end-to-end.
- Verified platform admin cannot read tenant groups without an active approved support session.
- Verified tenant members can read their own data and cannot read cross-tenant data.
- Verified `service_role` BYPASSRLS and `authenticated` grants are correct.

### Evidence

```bash
PGPASSWORD=postgres psql -h localhost -p 5433 -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -f two_tenant_tests.sql
# => V2 two-tenant RLS test suite completed
```

Initial run after the seed sat idle for several hours failed at **7.2** because the seeded `support_access_sessions` row had expired. The fixture used `expires_at = now() + interval '1 hour'`. This was fixed by changing the seed to `now() + interval '10 years'` and updating the local row; the suite then passed.

### Verdict
PASS after fixing the seed fixture TTL.

---

## 4. Validation 3 — Module Entitlement Wiring (Data Accuracy)

### What was checked
- `tenant_module_entitlements` contains the expected tenant/module matrix.
- `fc_tenant_module_enabled` is called in root table policies for the correct module keys.
- Test 5.5c in `two_tenant_tests.sql` disables `groups` for Tenant B and confirms `groups` access is blocked.

### Evidence

Tenant/module entitlement fixture:

```text
 display_name  |  module_key   | is_enabled
 Acme College  | audit_support | t
 Acme College  | groups        | t
 Acme College  | mentorship    | t
 Acme College  | messaging     | t
 Beta Institute| audit_support | t
 Beta Institute| groups        | t
 Beta Institute| mentorship    | f
 Beta Institute| messaging     | f
```

Module-gated root tables (sample from `pg_policies`):

```text
alumni_profiles          -> alumni_directory
companies                -> jobs
conversations            -> messaging
events                   -> events
groups                   -> groups
jobs                     -> jobs
mentorship_*             -> mentorship
notifications*           -> notifications
placement_drives         -> jobs
programs                 -> mentorship
support_ticket_messages  -> audit_support
support_tickets          -> audit_support
```

### Verdict
PASS. Module entitlements are wired to root table RLS.

---

## 5. Validation 4 — ForgeRouter Four-Step Scoring

| Criterion | Score | Reason |
|-----------|-------|--------|
| **Source credibility (SC)** | 95 | All claims are tied to committed SQL, `pg_catalog` queries, and the passing health-check/test suite. Live DB state not yet verified. |
| **Data accuracy (DA)** | 85 | Local DB matches the blueprint; helper usage counts match intent. One fixture gap (seed TTL) was found and fixed. |
| **Alignment with purpose (AP)** | 95 | Directly addresses the P0/P1 gaps: support-session-aware access, module entitlement gating, no blanket `is_platform_admin()` on tenant data. |
| **Alignment with system (AS)** | 90 | Fits the multi-tenant/RLS architecture. Trade-off: `fc_has_active_support_access` and `fc_tenant_module_enabled` are `plpgsql` to allow forward references, which is slightly non-idiomatic but necessary for one-pass applies. Local grants are documented but not part of the blueprint. |

**Overall four-step average:** **91.25%** — PASS.

---

## 6. Reverse Engineering — V2 DB Policy / Function Graph

### Helper functions (from `pg_proc`)

| Function | Language | Security definer | Volatility | Key dependency |
|----------|----------|------------------|------------|----------------|
| `fc_tenant_visible(p_tenant_id uuid)` | sql | yes | stable | `fc_is_tenant_member(...)` OR `fc_has_active_support_access(..., 'metadata')` |
| `fc_tenant_module_enabled(p_tenant_id, p_module_key)` | plpgsql | yes | stable | `module_catalog` + `tenant_module_entitlements` |
| `fc_has_active_support_access(p_tenant_id, p_required_sensitivity, p_user_id)` | plpgsql | yes | stable | `support_access_sessions` + `fc_support_sensitivity_permits(...)` |
| `fc_support_sensitivity_permits(p_required, p_granted)` | sql | yes | stable | text enum comparison |
| `fc_is_tenant_member(p_tenant_id, p_user_id)` | sql | yes | stable | `tenant_memberships` |
| `is_platform_admin(p_user_id)` / `is_platform_owner` / `is_tenant_admin` | sql | yes | stable | `platform_memberships` / `tenant_memberships` |

### Policy dependency counts

```text
is_tenant_admin              : 75 tables, 201 policies
fc_has_active_support_access : 75 tables, 119 policies
fc_tenant_visible            : 62 tables,  85 policies
current_tenant_id            : 43 tables, 105 policies
fc_tenant_module_enabled     : 26 tables,  94 policies
is_platform_admin            : 21 tables,  27 policies  (admin/global surfaces only)
is_platform_owner            :  4 tables,  11 policies
```

### Trust boundary inference

1. **Tenant boundary:** `fc_tenant_visible` is the main gate. It requires either active tenant membership or an approved, active, non-expired support session with `metadata` sensitivity.
2. **Module boundary:** `fc_tenant_module_enabled` is layered on top for module root tables; disabled modules block both reads and writes.
3. **Support sensitivity:** `fc_has_active_support_access` enforces time-bound, approved, sensitivity-scoped break-glass access; `fc_support_sensitivity_permits` prevents a low-sensitivity session from reading sensitive data.
4. **Admin surfaces:** `is_platform_admin` remains only on global catalogs (`degrees`, `packages`, etc.), tenant membership/entitlement management, and the support session mechanism itself.

---

## 7. Findings & Fixes Applied

| # | Finding | Severity | Status | Evidence |
|---|---------|----------|--------|----------|
| 1 | Seeded `support_access_sessions` row expired after 1 hour, causing `two_tenant_tests.sql` 7.2 to fail on re-runs. | P1 | FIXED | `seed_data.sql` changed to `now() + interval '10 years'`; local row updated; suite re-passed. |
| 2 | No `is_platform_admin()` leakage into tenant data root policies. | — | CONFIRMED | `pg_policies` scan of 27 `is_platform_admin()` policies shows only global/admin surfaces. |
| 3 | All 109 public tables have RLS enabled and no missing policies. | — | CONFIRMED | `pg_tables` / `pg_class` query + `db_health_check.sql` `rls_enabled_no_policy` = 0. |
| 4 | All helper functions are `SECURITY DEFINER` and granted only to `authenticated` / `service_role`; no `anon` / `public` grants. | — | CONFIRMED | `information_schema.routine_privileges` query returned 0 rows for `anon`/`public`. |

---

## 8. Health Check (CI Gate)

```bash
PGPASSWORD=postgres psql -h localhost -p 5433 -U postgres -d postgres \
  -v ON_ERROR_STOP=1 -f supabase/scripts/db_health_check.sql
```

```text
anon_executable_non_sd             | 0      | 0      | PASS
anon_executable_sd                 | 0      | 0      | PASS
auth_rls_initplan                  | 0      | 0      | PASS
duplicate_index                    | 0      | 0      | PASS
for_all_missing_using              | 0      | 0      | PASS
multiple_permissive                | 73     | 6      | PASS
no_primary_key                      | 0      | 0      | PASS
placement_officer_in_is_admin_like | 1      | 1      | PASS
rls_enabled_no_policy                | 0      | 0      | PASS
unindexed_fk                         | 0      | 0      | PASS
```

All 10 checks pass.

---

## 9. Exit Gate

- **Two-tenant isolation:** proven.
- **Support-session-aware access:** proven.
- **Module-disabled blocking:** proven.
- **Health checks:** all PASS.
- **One fixture bug:** fixed.

**Overall V2 P0/P1 safety fix pass validation verdict: PASS.**

The reverse-engineered graph confirms the intended trust boundaries are implemented in the running database.
