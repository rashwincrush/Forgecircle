# V2 Pilot E2E Runbook

**Date:** 2026-07-20  
**Project:** PROJ-FORGECIRCLE  
**Scope:** Full UI E2E matrix for V2 pilot launch validation.  
**Source checklist:** `V2_PILOT_LAUNCH_VALIDATION.md`  
**Companion files:** `V2_PILOT_STAGING_SEED_RUNBOOK.md`, `V2_PILOT_GO_NOGO_CHECKLIST.md`, `supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql`

---

## 1. Pre-requisites

1. Staging environment is seeded with `seed_data.sql`.
2. `scripts/seed-v2-pilot-staging.js` has set the canonical test password (`updated=14`).
3. `.env.e2e.local` and `apps/web/.env.e2e.local` point to the same V2 database (local or a V2 staging branch/project with the bootstrap schema applied).
4. `pnpm install` is complete and `apps/web` builds.

**Verified locally:** `supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql` completed and `supabase/scripts/db_health_check.sql` returned **10/10 PASS**.

---

## 2. How to run

Local dev server:

```bash
cd apps/web
pnpm dev
```

In another shell, run the whole matrix (headed or headless):

```bash
cd apps/web
npx playwright test tests/e2e/check-login.spec.ts
```

For the V2-specific isolation and tenant-switching cases, run the DB-level suite and perform the manual UI steps below.

---

## 3. E2E matrix

| # | Area | Actor | Steps | Verification | Expected | Evidence |
|---|------|-------|-------|--------------|----------|----------|
| 3.1 | **Login** — platform owner | `platform.owner@forgecircle.test` | Open `/login?test-mode=1`, enter email + `CANONICAL_TEST_PASSWORD`, submit. | URL leaves `/login`; dashboard loads. | Reaches platform/dashboard. | Screenshot of dashboard. |
| 3.2 | **Login** — tenant owner | `acme.owner@forgecircle.test` | Same as 3.1. | Tenant-a dashboard or onboarding loaded. | Reaches tenant-a dashboard. | Screenshot. |
| 3.3 | **Login** — tenant admin | `acme.admin@forgecircle.test` | Same as 3.1. | Admin features for tenant-a visible. | Reaches admin dashboard. | Screenshot. |
| 3.4 | **Login** — placement officer | `acme.placement@forgecircle.test` | Same as 3.1. | Jobs / placement UI visible. | Reaches placement dashboard. | Screenshot. |
| 3.5 | **Login** — alumni | `acme.alumni@forgecircle.test` | Same as 3.1. | Alumni directory, groups, events visible. | Reaches alumni dashboard. | Screenshot. |
| 3.6 | **Login** — student | `acme.student@forgecircle.test` | Same as 3.1. | Jobs, events visible; admin hidden. | Reaches student dashboard. | Screenshot. |
| 3.7 | **Dashboards** — role-appropriate tiles | Each actor above | After login, review sidebar/nav tiles. | Admin sees admin tiles; student sees jobs/events; alumni sees directory/groups. | No role mismatch; no admin tile leakage. | Screenshots per role. |
| 3.8 | **Tenant switching** — default tenant respected | `beta.admin@forgecircle.test` (also alumni in tenant-a) | Login. Verify landing tenant is `tenant-b`. Switch to `tenant-a` if UI allows. | Profile and data match selected tenant. | Default tenant loaded correctly; switch works without leakage. | Screenshot + network log. |
| 3.9 | **Tenant isolation** — cross-tenant read blocked | `acme.alumni@forgecircle.test` | Login; attempt to navigate to a `tenant-b` group/event/job URL or record. | 403, redirect, or empty state. | No tenant-b data visible. | Screenshot + HAR. |
| 3.10 | **Tenant isolation** — admin cannot manage other tenant | `acme.admin@forgecircle.test` | Attempt to update a `tenant-b` user role or view `tenant-b` profiles. | Permission denied / no rows. | No cross-tenant mutation. | Screenshot + DB query. |
| 3.11 | **Tenant isolation** — platform admin can view both | `platform.admin@forgecircle.test` | Open platform admin tenant list. | Both `tenant-a` and `tenant-b` listed. | Platform visibility works. | Screenshot. |
| 3.12 | **Groups** — create and post | `acme.owner@forgecircle.test` | Create a group; invite `acme.alumni`. | Group appears; invite accepted. | Group created in tenant-a. | Screenshot + `public.groups` row. |
| 3.13 | **Groups** — member post/comment | `acme.alumni@forgecircle.test` | Post and comment in the tenant-a group. | Post/comment visible. | Content scoped to tenant-a group. | Screenshot. |
| 3.14 | **Groups** — cross-tenant block | `beta.alumni@forgecircle.test` | Attempt to view/post in the tenant-a group. | Denied or not visible. | No cross-tenant group access. | Screenshot. |
| 3.15 | **Events / news** — create and RSVP | `acme.owner@forgecircle.test` | Create an event; `acme.student` RSVPs. | Event visible; RSVP row created. | Event scoped to tenant-a. | Screenshot + `public.event_rsvps` row. |
| 3.16 | **Events / news** — cross-tenant block | `beta.student@forgecircle.test` | Attempt to view tenant-a event. | Not visible or denied. | No cross-tenant event access. | Screenshot. |
| 3.17 | **Jobs / placement** — company creation | `acme.admin@forgecircle.test` | Create a company. | Company row in `public.companies` with `tenant_id = tenant-a`. | Scoped to tenant-a. | Screenshot + DB query. |
| 3.18 | **Jobs / placement** — job posting | `acme.owner@forgecircle.test` | Post a job under the company. | Job appears in tenant-a jobs list. | Scoped to tenant-a. | Screenshot + DB query. |
| 3.19 | **Jobs / placement** — student applies | `acme.student@forgecircle.test` | Apply to the job. | `job_applications` row created with `status = 'new'`. | Scoped to tenant-a. | Screenshot + DB query. |
| 3.20 | **Jobs / placement** — placement updates stage | `acme.placement@forgecircle.test` | Update application status. | `job_applications.status` updated; `audit_events` row created. | Scoped to tenant-a. | Screenshot + DB query. |
| 3.21 | **Jobs / placement** — cross-tenant block | `beta.student@forgecircle.test` | Attempt to view/apply to tenant-a job. | Not visible or denied. | No cross-tenant job access. | Screenshot. |
| 3.22 | **CSV import** — valid alumni import | `acme.owner@forgecircle.test` | Go to `/admin/csv`; upload `apps/web/tests/e2e/fixtures/v2-pilot/acme-alumni-import-valid.csv`; map `email`, `full_name`, `graduation_year`; dry-run; import. | `import_batches.status = 'completed'`; new profiles created with `tenant_id = tenant-a`; `tenant_memberships` rows created for `student`/`alumni`. | Import succeeds and is tenant-scoped. | Screenshot + DB query. |
| 3.23 | **CSV import** — quarantined rows | `acme.owner@forgecircle.test` | Upload `apps/web/tests/e2e/fixtures/v2-pilot/acme-alumni-import-errors.csv`; dry-run. | Bad rows moved to `import_batch_rows` with `status = 'error'` and `error_messages` populated. | Validation errors captured. | Screenshot + `import_batch_rows` query. |
| 3.24 | **Uploads / downloads** — resume upload | `acme.student@forgecircle.test` | Upload a resume in the jobs/placement flow. | File stored in `resumes` bucket at path containing `tenant-a` UUID; RLS enforced. | Upload path tenant-scoped. | Storage path + DB `user_resumes` row. |
| 3.25 | **Uploads / downloads** — cross-tenant download blocked | `beta.student@forgecircle.test` | Attempt to access the tenant-a resume URL directly. | 403 / not authorized. | No cross-tenant file access. | Network response. |
| 3.26 | **Support ticket** — student creates ticket | `acme.student@forgecircle.test` | Open support form; submit a ticket. | Ticket created in `public.support_tickets` with `tenant_id = tenant-a`. | Ticket scoped. | Screenshot + DB query. |
| 3.27 | **Support ticket** — platform admin views | `platform.admin@forgecircle.test` | Open support dashboard. | Can see ticket-a; cannot see internal notes unless authorized. | Scoped visibility. | Screenshot. |
| 3.28 | **Support session / break-glass** — request session | `platform.owner@forgecircle.test` | Request support access session for `tenant-a`. | `support_access_sessions` row created with `status = 'requested'`. | Request logged. | DB query. |
| 3.29 | **Support session / break-glass** — owner approves | `acme.owner@forgecircle.test` | Approve the session. | Status `approved`; `audit_events` row created. | Approval audited. | DB query. |
| 3.30 | **Support session / break-glass** — scoped access | `platform.owner@forgecircle.test` | During active session, query tenant-a data. | Only tenant-a data returned. | Scoped break-glass. | SQL query result. |
| 3.31 | **Support session / break-glass** — revoke | `acme.owner@forgecircle.test` | Revoke the session early. | Status `revoked`; `audit_events` row created. | Access removed. | DB query + re-query fails. |
| 3.32 | **Audit logging** — tenant creation | `platform.owner@forgecircle.test` | After seed, query `public.audit_events`. | `action_code = 'tenant.created'` row exists. | Every privileged action logged. | DB query. |
| 3.33 | **Audit logging** — role grant | `acme.owner@forgecircle.test` | Invite a new admin or update role. | `action_code = 'role.granted'` or `tenant.user_added` row. | Role change logged. | DB query. |
| 3.34 | **Audit logging** — module toggle | `platform.admin@forgecircle.test` | Toggle a module entitlement. | `action_code = 'module.enabled'` or similar. | Module change logged. | DB query. |
| 3.35 | **Audit logging** — import | `acme.owner@forgecircle.test` | Run the valid CSV import. | `action_code = 'import.completed'`. | Import logged. | DB query. |
| 3.36 | **Audit logging** — support session | `acme.owner@forgecircle.test` | Approve/revoke support session. | `action_code = 'support_session_approved'` / `support_session_revoked`. | Session lifecycle logged. | DB query. |
| 3.37 | **Admin route overexposure** — alumni/student cannot access admin | `acme.alumni@forgecircle.test` | Attempt to navigate to `/admin/*` routes. | Redirect or permission denied. | No admin route leakage. | Screenshot. |
| 3.38 | **Role mismatch** — alumni cannot grant owner | `acme.alumni@forgecircle.test` | Attempt to invite a user as `tenant_owner`. | Denied by UI or RLS. | No privilege escalation. | Screenshot + DB check. |

---

## 4. Automated specs that can be reused

The existing Playwright specs were written for the Stage 1 canonical accounts (`_canonical-accounts.ts`). Before using them against the V2 seed, either:

1. Run `scripts/seed-local-canonical-accounts.js --apply` to create the Stage 1 Gmail accounts in the same environment, or
2. Adapt the specs to use the V2 accounts from `.env.e2e.local` (recommended for pilot validation).

Reusable specs:

| Spec | What it covers | V2 note |
|------|----------------|---------|
| `tests/e2e/check-login.spec.ts` | Basic login for alumni/student/employer/admin | Uses Stage 1 accounts; verify V2 compatibility. |
| `tests/e2e/admin-csv-import.spec.ts` | CSV upload, dry-run, import | Uses `first_name,email` CSV; align with V2 `full_name,email,graduation_year` sample. |
| `tests/e2e/jobs-lifecycle.spec.ts` | Job posting, application, status update | Uses Stage 1 accounts; verify tenant scoping. |
| `tests/e2e/groups-lifecycle.spec.ts` | Group create/post | Verify tenant scoping. |
| `tests/e2e/events-rsvp-feedback.spec.ts` | Event create/RSVP | Verify tenant scoping. |
| `tests/e2e/directory-bookmark-toggle.spec.ts` | Alumni directory search | Verify tenant-scoped results. |
| `tests/e2e/lifecycle/approval-flow.spec.ts` | Pending → approved lifecycle | Requires root `.env.e2e.local` service role key. |

---

## 5. DB-level isolation verification

Run the deterministic two-tenant test script:

```bash
# Load SUPABASE_DB_URL from .env.e2e.local if you have not already exported it.
set -a
source .env.e2e.local
set +a

psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql
```

Then run the source-of-truth health check:

```bash
psql "$SUPABASE_DB_URL" -v ON_ERROR_STOP=1 -f supabase/scripts/db_health_check.sql
```

All 10 checks must pass before go/no-go.

---

## 6. Evidence capture

For each matrix row:

1. Screenshot of final UI state.
2. HAR or network log for any blocked request.
3. DB query result for tenant/audit/Rls assertions.
4. Console log for errors.

Store evidence under `apps/reports/phase_0_tenant_isolation/evidence/YYYY-MM-DD/` for the go/no-go review.
