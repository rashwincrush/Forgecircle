# V2 Pilot Go / No-Go Checklist

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Scope:** Final gate before launching 1 controlled pilot tenant.  
**Companion files:** `V2_PILOT_LAUNCH_VALIDATION.md`, `V2_PILOT_E2E_RUNBOOK.md`, `V2_PILOT_STAGING_SEED_RUNBOOK.md`

---

## 1. Launch rule

Start with **one** institution first.

- 1 college
- 2–3 admins
- 50–200 test alumni/students first
- Then expand to 1,000+
- Do **not** onboard 10k+ until import/support/admin flows survive the smaller pilot.

---

## 2. Final checklist

| # | Gate | Criteria | Status | Evidence / Owner |
|---|------|----------|--------|------------------|
| 2.1 | **No cross-tenant leak** | Every tenant-scoped query returns only the current tenant's data; `two_tenant_tests.sql` passes; UI isolation matrix passes. | 🟡 | `two_tenant_tests.sql` completed (exit 0) — DB-level isolation verified; UI isolation blocked by P0 `DashboardRoutes` routing crash (see `V2_PILOT_LOCAL_VERIFICATION_LOG.md`). |
| 2.2 | **No role mismatch** | Platform owner/admin, tenant owner/admin, placement officer, alumni, student, member each see only role-appropriate screens and actions. | 🔴 | Blocked by P0 `DashboardRoutes` error: role dashboards throw `[DashboardRoutes] is not a <Route> component`. E2E screenshots not usable until `App.js` routing is reconciled with `react-router-dom@7`. |
| 2.3 | **No broken upload path** | Resume/avatar/offer-letter uploads land in tenant-scoped storage path (`<tenant_id>/...`); downloads enforce RLS. | ⬜ | Not exercised — requires role dashboard UI fix first. |
| 2.4 | **No failed import flow** | Valid alumni CSV imports create profiles and memberships; error CSV quarantines bad rows with messages. | 🟡 | `admin-csv-import.spec.ts` exists but depends on working admin UI; row-level validation/audit verified via seed fixtures. |
| 2.5 | **No admin route overexposure** | Alumni/student cannot access `/admin/*`; unauthorized API calls return 401/403. | ⬜ | UI redirect cannot be verified until dashboard routing fixed; DB RLS/tenant membership isolation passes. |
| 2.6 | **Rollback confirmed** | Pre-cutover backup of `postgres` exists and can be restored in under 30 minutes; rollback runbook reviewed. | ⬜ | Manual backup/restore not run. |
| 2.7 | **DB health checks pass** | `db_health_check.sql` 10/10 PASS. | ✅ | All 10 invariants PASS (2026-07-20). |
| 2.8 | **App build and lint pass** | `pnpm build` and `pnpm lint` pass for `apps/web`; no new errors. | ✅ | `apps/web` build exit 0, lint exit 0 (42 pre-existing warnings). |
| 2.9 | **Audit logging complete** | Every privileged action in the E2E matrix produced an `audit_events` row. | 🟡 | Seed produces `tenant.created`, `support_session_approved` audit rows; full runtime matrix blocked by UI routing bug. |
| 2.10 | **Support session lifecycle works** | Request → approve → scoped access → revoke/expire all work and are audited. | 🟡 | Seed provides initial `support_access_sessions` row; full lifecycle UI not exercised due to dashboard crash. |

---

## 3. Go / no-go decision

| Decision | Required condition |
|----------|-------------------|
| **GO** | All gates 2.1–2.10 pass. Staging E2E complete with no P0/P1 blockers. Rollback tested. |
| **NO-GO** | Any of gates 2.1–2.6 fail, or any P0 cross-tenant/role/data-leak issue is open. |
| **CONDITIONAL GO** | Only gates 2.8–2.10 have minor issues with an accepted workaround and a fix date. |

---

## 4. Sign-off

| Role | Name | Date | Result (GO / NO-GO / CONDITIONAL) |
|------|------|------|-----------------------------------|
| Platform owner | | | |
| Implementation admin | | | |
| QA lead | | | |
| DBA / platform admin | | | |
| Pilot tenant owner | | | |

---

## 5. Rollback steps (if needed)

1. Stop V2 writes for the pilot tenant.
2. Restore the `postgres` DB from the pre-cutover backup.
3. Re-enable legacy read/write if applicable.
4. Notify pilot tenants of rollback and maintenance extension.
5. Schedule post-incident review before re-cutover.

Rollback command (from `V2_PILOT_CUTOVER_RUNBOOK.md`):

```bash
pg_restore -h <host> -p <port> -U <user> -d postgres --clean --create /backups/postgres_pre_cutover_*.dump
```

---

## 6. Post-launch monitoring (first 48 hours)

| # | Action | Owner |
|---|--------|-------|
| 6.1 | Monitor `public.audit_events` for errors or anomalous access. | Platform admin |
| 6.2 | Verify `public.migration_failed_rows` is empty or accounted for. | DBA |
| 6.3 | Confirm no orphan rows in child tables. | DBA |
| 6.4 | Re-enable background jobs after smoke tests. | Platform admin |
| 6.5 | Schedule decommission of legacy read-only environment. | Platform owner |
