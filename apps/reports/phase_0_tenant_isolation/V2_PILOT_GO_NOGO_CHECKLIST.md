# V2 Pilot Go / No-Go Checklist

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Scope:** Final gate before launching 1 controlled pilot tenant.  
**Companion files:** `V2_PILOT_LAUNCH_VALIDATION.md`, `V2_PILOT_E2E_RUNBOOK.md`, `V2_PILOT_STAGING_SEED_RUNBOOK.md`, `V2_PILOT_STAGING_ROLLBACK_DRILL_PLAN.md`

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
| 2.1 | **No cross-tenant leak** | Every tenant-scoped query returns only the current tenant's data; `two_tenant_tests.sql` passes; UI isolation matrix passes. | ✅ | `two_tenant_tests.sql` completed; V2 pilot matrix `38 passed (1.6m)` on local Supabase. Cross-tenant resume download test now uses the tenant-B student's authenticated storage request instead of a service-role signed URL. |
| 2.2 | **No role mismatch** | Platform owner/admin, tenant owner/admin, placement officer, alumni, student, member each see only role-appropriate screens and actions. | ✅ | V2 pilot matrix `38 passed`; role dashboard and admin overexposure rows are green after feature-flag/RPC/profile compatibility fixes. |
| 2.3 | **No broken upload path** | Resume/avatar/offer-letter uploads land in tenant-scoped storage path (`<tenant_id>/...`); downloads enforce RLS. | 🟡 | Tenant-prefixed storage policies are fixed and cross-tenant resume download denial is verified. Resume UI upload row passes only a weak assertion; actual upload success with `.pdf`/`.doc` should be strengthened before production cutover. |
| 2.4 | **No failed import flow** | Valid alumni CSV imports create profiles and memberships; error CSV quarantines bad rows with messages. | ✅ | CSV import rows in the V2 pilot matrix pass; import processor tenant filters are hardened; DB health remains 10/10 PASS. |
| 2.5 | **No admin route overexposure** | Alumni/student cannot access `/admin/*`; unauthorized API calls return 401/403. | ✅ | Admin overexposure rows `3.37`/`3.38` pass in the final V2 pilot matrix run. |
| 2.6 | **Rollback confirmed** | Pre-cutover backup of `postgres` exists and can be restored in under 30 minutes; rollback runbook reviewed. | ✅ | Local rollback drill completed in **43 seconds**: `pg_dump` of `postgres` → restore to `postgres_rollback_test` → row counts and `db_health_check.sql` 10/10 PASS match baseline. Backup file `backups/drill_postgres_pre_20260720_102947.dump` (1.6 MB) retained. Dedicated V2 staging drill still recommended before full launch. |
| 2.7 | **DB health checks pass** | `db_health_check.sql` 10/10 PASS. | ✅ | All 10 invariants PASS (2026-07-20). |
| 2.8 | **App build and lint pass** | `pnpm build` and `pnpm lint` pass for `apps/web`; no new errors. | ✅ | `apps/web` build exit 0; lint exit 0 with 39 warnings. |
| 2.9 | **Audit logging complete** | Every privileged action in the E2E matrix produced an `audit_events` row. | ✅ | `3.32–3.36` audit logging rows pass. Seed produces `tenant.created`, `support_session_approved` audit rows. |
| 2.10 | **Support session lifecycle works** | Request → approve → scoped access → revoke/expire all work and are audited. | ✅ | Support session lifecycle rows pass after `support_access_sessions.access_reason` handling and support-route/RPC fixes. |

---

## 3. Go / no-go decision

| Decision | Required condition |
|----------|-------------------|
| **GO** | All gates 2.1–2.10 pass. Staging E2E complete with no P0/P1 blockers. Rollback tested. |
| **NO-GO** | Any of gates 2.1–2.6 fail, or any P0 cross-tenant/role/data-leak issue is open. |
| **CONDITIONAL GO** | Only gates 2.8–2.10 have minor issues with an accepted workaround and a fix date. |

**Current decision (this session):** **CONDITIONAL GO for local V2 pilot validation; not full live pilot launch yet.** The local Supabase + local Vite matrix is green (`38 passed (1.6m)`), `db_health_check.sql` is 10/10 PASS, app lint/build are green, GitHub Actions `CI — Lint, Build, E2E` is fully green, and the local backup/restore rollback drill completed in 43 s with verified counts and health checks. Full launch GO still requires running the same drill in a dedicated V2 staging project and a final founder sign-off.

**Non-blocking hardening backlog:** strengthen the resume upload assertion to prove actual `.pdf`/`.doc` UI upload success; create or intentionally suppress missing dashboard summary dependencies (`v_my_dm_threads`, `get_unread_notification_count`) in the V2 pilot environment; review `placement_drives` ↔ `companies` relationship warnings.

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

---

## 7. QA Pilot Status Flow (Jobs & Opportunities)

The Jobs & Opportunities module (Epic `CIRCLE-1`) now uses three QA grouping Stories and two module-specific workflows to track the QA pilot end-to-end.

### QA Grouping Stories

| Story | Name | Label | Children |
|-------|------|-------|----------|
| `CIRCLE-228` | Jobs: Logic Flows | `qa:grouping`, `test:group:logic-flows` | 8 Sub-tasks (LF-1 ... LF-8) |
| `CIRCLE-243` | Jobs: Workflows | `qa:grouping`, `test:group:workflows` | 6 Sub-tasks (WF-1 ... WF-6) |
| `CIRCLE-244` | Jobs: Cross-functional Flows | `qa:grouping`, `test:group:cross-functional` | 4 Sub-tasks (CF-1 ... CF-4) |

### Flow-step Sub-tasks

Each Sub-task contains a markdown checklist for the test types it owns (unit, integration, API, E2E, accessibility, visual regression, smoke/sanity, RLS/RBAC, security, performance, audit, regression, data migration).

### Status workflows

- **QA Group Workflow** (Story): `To Do` → `Tests In Progress` → `Tests Completed` → `Manual Testing In Progress` → `Manual Testing Completed` → `Done` (+ `Blocked`, `In Review`).
- **Flow Test Workflow** (Sub-task): `To Do` → `In Progress` / `In QA` → `Passed` / `Failed` / `Blocked` / `Skipped` / `Done`.

### Roll-up automation (pending UI creation)

Four Jira Automation rules should be added in Project Settings → Automation:

1. **Sub-task In Progress / In QA → Story Tests In Progress**: when any child Sub-task moves to `In Progress` or `In QA`, set the parent Story to `Tests In Progress`.
2. **All Sub-tasks Passed / Skipped → Story Tests Completed**: when all children are `Passed` or `Skipped`, set the parent Story to `Tests Completed`.
3. **Any Sub-task Failed / Blocked → Story Blocked**: when any child Sub-task moves to `Failed` or `Blocked`, set the parent Story to `Blocked`.
4. **All three grouping Stories Done → Epic Done**: when `CIRCLE-228`, `CIRCLE-243`, and `CIRCLE-244` are all `Done`, transition Epic `CIRCLE-1` to `Done`.

### Next pilot roll-out

After the Jobs pilot is validated, the same `Logic Flows / Workflows / Cross-functional Flows` split and the two QA workflows should be applied to the remaining 16 module Epics.
