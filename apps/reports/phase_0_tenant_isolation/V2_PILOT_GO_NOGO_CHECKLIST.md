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
| 2.1 | **No cross-tenant leak** | Every tenant-scoped query returns only the current tenant's data; `two_tenant_tests.sql` passes; UI isolation matrix passes. | 🟡 | `two_tenant_tests.sql` completed (exit 0) — DB-level isolation verified. UI matrix partially blocked: `3.11` expects tenant names on `/admin/super-admin` which renders `SuperAdminPanel` (role assignment UI) instead; remaining rows `3.12–3.38` blocked by the `get_entitled_features()` 404 until fixed (see `V2_PILOT_LOCAL_VERIFICATION_LOG.md` section 7). |
| 2.2 | **No role mismatch** | Platform owner/admin, tenant owner/admin, placement officer, alumni, student, member each see only role-appropriate screens and actions. | � | `3.7` role-appropriate dashboard tiles pass. `3.37–3.38` admin-route overexposure fail/timing issue: alumni/student briefly see `/admin/users`/`/admin/invites` before redirect. Other role-specific rows blocked by `get_entitled_features()` 404. |
| 2.3 | **No broken upload path** | Resume/avatar/offer-letter uploads land in tenant-scoped storage path (`<tenant_id>/...`); downloads enforce RLS. | ⬜ | Not exercised — `3.24`/`3.25` blocked by `FeatureUnavailable` due to missing `get_entitled_features()`. |
| 2.4 | **No failed import flow** | Valid alumni CSV imports create profiles and memberships; error CSV quarantines bad rows with messages. | 🟡 | `3.22`/`3.23` blocked by `FeatureUnavailable` on `/admin/csv`; row-level validation/audit verified via seed fixtures. |
| 2.5 | **No admin route overexposure** | Alumni/student cannot access `/admin/*`; unauthorized API calls return 401/403. | 🟡 | `3.37–3.38` fail because the alumni/student user is still on `/admin/users` or `/admin/invites` at `networkidle` time; the `ProtectedRoute` redirect may be asynchronous. DB RLS/tenant membership isolation passes. |
| 2.6 | **Rollback confirmed** | Pre-cutover backup of `postgres` exists and can be restored in under 30 minutes; rollback runbook reviewed. | ⬜ | Manual backup/restore not run. |
| 2.7 | **DB health checks pass** | `db_health_check.sql` 10/10 PASS. | ✅ | All 10 invariants PASS (2026-07-20). |
| 2.8 | **App build and lint pass** | `pnpm build` and `pnpm lint` pass for `apps/web`; no new errors. | ✅ | `apps/web` build exit 0, lint exit 0 (42 pre-existing warnings). |
| 2.9 | **Audit logging complete** | Every privileged action in the E2E matrix produced an `audit_events` row. | ✅ | `3.32–3.36` audit logging rows pass. Seed produces `tenant.created`, `support_session_approved` audit rows. |
| 2.10 | **Support session lifecycle works** | Request → approve → scoped access → revoke/expire all work and are audited. | 🟡 | `3.28–3.29` pass; `3.30–3.31` fail due to `FeatureUnavailable` on support routes caused by missing `get_entitled_features()`. |

---

## 3. Go / no-go decision

| Decision | Required condition |
|----------|-------------------|
| **GO** | All gates 2.1–2.10 pass. Staging E2E complete with no P0/P1 blockers. Rollback tested. |
| **NO-GO** | Any of gates 2.1–2.6 fail, or any P0 cross-tenant/role/data-leak issue is open. |
| **CONDITIONAL GO** | Only gates 2.8–2.10 have minor issues with an accepted workaround and a fix date. |

**Current decision (this session):** **NO-GO** — the `get_entitled_features()` and `create_group_and_add_admin()` RPCs have been added and `3.12` now passes, but 17/38 matrix rows still fail. The next systemic blocker is `profiles` table schema drift: the local V2 seed is missing `first_name`, `last_name`, `is_profile_complete`, `onboarding_completed_at`, `graduation_year`, `degree_program`, etc., causing `ProtectedRoute` to redirect alumni/student users to `/onboarding` instead of their dashboards. This cascades into group posts, jobs, support sessions, and admin overexposure tests.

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
