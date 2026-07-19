# ForgeCircle V2 — Founder Approval Gate

**Date:** 2026-07-19
**Decision maker:** Ashwin (Founder/CEO)
**Status:** APPROVED as future database direction

---

## 1. Approval Decision

The V2 greenfield database blueprint (`supabase/schema_blueprints/forgecircle_v2/`) is approved as the **future database direction** for ForgeCircle.

This approval is based on:
- Committed V2 blueprint (`63135aed`)
- P0/P1 safety fix pass (`71d08821`)
- Four-step validation + reverse engineering report (`59dc09d6`)
- Passing `two_tenant_tests.sql` and `db_health_check.sql` in isolated local Postgres

---

## 2. Architecture Decisions Recorded

| # | Decision | Rationale |
|---|----------|-----------|
| 1 | **Shared database, tenant-isolated by RLS** | Keeps operational simplicity while enforcing strict row-level isolation per tenant. |
| 2 | **No alumni cap in the schema** | Tenant capacity is a commercial/operational concern, not a schema constraint. |
| 3 | **Packages and modules handled by `module_catalog` + `tenant_module_entitlements`** | Enables per-tenant feature gating and clear module boundaries in RLS policies. |
| 4 | **Platform admin cannot casually read tenant data** | `fc_tenant_visible` now requires active tenant membership or an approved support session. |
| 5 | **Support access requires an approved, active, time-bound session** | `support_access_sessions` + `fc_has_active_support_access` provide break-glass access with audit trail. |
| 6 | **Tenant owner controls tenant data** | `tenant_memberships` roles and `is_tenant_admin` enforce ownership boundaries. |

---

## 3. Execution Path Chosen

**Option B — New Supabase project / branch**

Build V2 from scratch in a clean database, then migrate data carefully.

This is the chosen path because:
- It validates the V2 architecture in a real Supabase-like environment.
- It gives a clean long-term foundation without live-DB baggage.
- It avoids touching the current production database during rehearsal.

**Constraint:** V2 does **not** replace the live DB until migration mapping, rehearsal, and explicit cutover approval are complete.

---

## 4. Immediate Next Steps

1. Create an isolated Supabase branch or new project.
2. Apply the full V2 blueprint in order:
   - `000_bootstrap_core.sql`
   - `001_module_identity_admin.sql` through `011_module_audit_support.sql`
   - `012_v2_indexes.sql`
   - `seed_data.sql`
3. Run `two_tenant_tests.sql`.
4. Run `supabase/scripts/db_health_check.sql`.
5. Exit gate: all checks pass in a Supabase-like environment (not only local Docker).
6. After exit gate, proceed to Stage 5: data migration mapping from the current live DB to V2.

---

## 5. Exit Gate Criteria

- [ ] `000`–`012` apply cleanly in Supabase isolated environment.
- [ ] `seed_data.sql` loads without errors.
- [ ] `two_tenant_tests.sql` passes.
- [ ] `db_health_check.sql` passes all 10 checks.
- [ ] No cross-tenant reads/writes under `authenticated` role.
- [ ] Founder re-approves before any production cutover.

---

**Approved by:** Ashwin
**Approval recorded in commit:** (to be appended)
