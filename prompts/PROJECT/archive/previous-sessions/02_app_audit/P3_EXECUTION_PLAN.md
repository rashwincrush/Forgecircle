# P3 Execution Plan

**Date:** 2026-06-07
**Phase:** F — P3 Execution Plan
**Status:** COMPLETE (Plan created; awaiting human approval to execute)

---

## Session Recovery Status

| Phase | Document | Status |
|-------|----------|--------|
| A — Recovery Verification | `P3_SESSION_00_RECOVERY_VERIFICATION.md` | **COMPLETE** |
| B — DB Security Snapshot | `P3_SESSION_01_DB_SECURITY_SNAPSHOT.md` | **COMPLETE** |
| C — Performance Snapshot | `P3_SESSION_02_PERFORMANCE_SNAPSHOT.md` | **COMPLETE** |
| D — Build/Test Snapshot | `P3_SESSION_03_BUILD_TEST_SNAPSHOT.md` | **COMPLETE** |
| E — Commit/Tag Consistency | `P3_SESSION_04_COMMIT_TAG_CONSISTENCY.md` | **COMPLETE** |

**Baseline verification:**
- Certified tag `forgecircle-p2-certified-2026-06-07` exists and points to `f056a1d`
- HEAD = `f056a1d` (no drift from certified baseline)
- Anon-executable SECURITY DEFINER = 21 (intentional)
- Public bucket listing = 0
- Mutable search_path = 0
- Build passes
- `socialLinks.validation.test.js` passes
- `Avatar.test.jsx` fails (known, pre-documented)

**P0/P1/P2 status:** **VALID** — no regressions detected.

---

## P3 Execution Order

P3 tasks must be executed in this exact order, in small crash-safe batches.

---

## P3.1 — RLS InitPlan Optimization

**Goal:** Reduce `auth_rls_initplan` performance warnings without changing access behavior.

**Current scope:** 84 policies with unwrapped `auth.uid()`, `auth.role()`, or `current_setting()` calls.

**Approach:**
- Work in batches of 5–10 policies.
- Replace `auth.uid()` with `(select auth.uid())` where semantically identical.
- Replace `auth.role()` with `(select auth.role())` where semantically identical.
- Do not modify policies that already use `(select ...)`.
- Do not weaken, broaden, or change any policy logic.

**Deliverables:**
- `P3_01_RLS_INITPLAN_OPTIMIZATION_PLAN.md` — per-policy migration table
- `P3_01_RLS_INITPLAN_OPTIMIZATION_RESULTS.md` — before/after advisor results
- Migration SQL file + rollback SQL file

**Validation:**
- Re-run Performance Advisor after each batch.
- Re-run role access checks for affected modules.
- Verify no policies are accidentally weakened.

**Launch blocking:** No.

---

## P3.2 — Avatar Test Environment Fix

**Goal:** Fix `Avatar.test.jsx` invalid hook call / React version mismatch.

**Approach:**
- Run `npm ls react react-dom @testing-library/react react-test-renderer`.
- Check for duplicate React copies.
- Verify `react` and `react-dom` versions match.
- Verify `@testing-library/react` is compatible with React 18.
- Check Jest transform/moduleNameMapper config.
- Fix only test config/dependencies — do not change production Avatar logic unless a real bug is found.

**Deliverables:**
- `P3_02_AVATAR_TEST_ENV_FIX_PLAN.md`
- `P3_02_AVATAR_TEST_ENV_FIX_RESULTS.md`
- Exact dependency/config change documented
- Build and test results captured

**Launch blocking:** No.

---

## P3.3 — Monitoring and Error Tracking

**Goal:** Prepare production observability without overengineering.

**Current state:** `@sentry/react` and `@sentry/tracing` are already in `frontend/package.json` dependencies.

**Approach:**
- Evaluate current Sentry integration status (is it wired up in `App.js` or `index.js`?).
- Verify Sentry DSN is loaded from environment variables, not hardcoded.
- Document any remaining setup steps (environment variables, source maps, release tracking).
- Evaluate Supabase logs/advisor review process.
- Evaluate uptime monitoring options.
- Do not add paid tools without human approval.

**Deliverables:**
- `P3_03_MONITORING_ERROR_TRACKING_PLAN.md`
- `P3_03_MONITORING_ERROR_TRACKING_RESULTS.md`
- Environment variable checklist
- Rollback/removal plan

**Launch blocking:** No (recommended before full launch).

---

## P3.4 — Load and Performance Testing

**Goal:** Smoke-test critical flows under load.

**Critical flows:**
1. Public directory browse/search
2. Public jobs browse/search
3. Login
4. Profile load
5. Job application
6. Employer application dashboard
7. Event RSVP
8. Group feed
9. Messaging thread load/send
10. Admin pending approvals

**Approach:**
- Use safe test accounts and respect rate limits.
- Do not stress production aggressively without explicit human approval.
- If production app is not live, test against staging or document plan.

**Deliverables:**
- `P3_04_LOAD_TEST_PLAN.md`
- `P3_04_LOAD_TEST_RESULTS.md`
- Response-time summary
- Error summary
- DB/API bottleneck notes

**Launch blocking:** No (recommended before scaling).

---

## P3.5 — Historical Data Admin Review

**Goal:** Review and document admin action recommendations.

**Current state:**
- 16 pending/unapproved jobs with active applications
- 5 groups with only one admin

**Approach:**
- Query database to identify the exact records.
- Do not auto-clean or modify data.
- Produce a recommendation table for human review.

**Deliverables:**
- `P3_05_HISTORICAL_DATA_ADMIN_REVIEW.md`

**Launch blocking:** No.

---

## P3.6 — Public Form Rate Limit / CAPTCHA Review

**Goal:** Review public forms for abuse protection.

**Endpoints to review:**
- Registration identity check
- Security question lookup
- Password reset token flow
- Contact/feedback forms if any
- Job search / directory search (expensive queries)
- Public uploads if any

**Approach:**
- Document current protection per endpoint.
- Classify abuse risk.
- Recommend fixes (rate limits, CAPTCHA, etc.).
- Do not add CAPTCHA without human approval.

**Deliverables:**
- `P3_06_PUBLIC_FORM_ABUSE_PROTECTION.md`

**Launch blocking:** No.

---

## P3.7 — Audit Logging Minor Gaps

**Goal:** Close non-blocking audit logging gaps.

**Gaps to review:**
- Storage delete
- Notification read/open
- Message read receipts
- Connection accept/decline

**Approach:**
- Add logs only where useful and not noisy.
- Do not log secrets, full messages, files, JWTs, or sensitive PII.
- Prefer existing trigger or function-based logging patterns.

**Deliverables:**
- `P3_07_AUDIT_LOGGING_GAP_CLOSURE.md`
- Migration and rollback if changes are made.

**Launch blocking:** No.

---

## P3.8 — Launch Checklist

**Goal:** Complete production launch readiness checklist.

**Checklist areas:**
- Infrastructure (Supabase, Vercel, domain, SSL, env vars)
- Security (public functions documented, RLS, internal tables, admin seeds)
- Data (demo data classified, seed cleanup, historical review)
- Product demo (demo accounts per role, scripted demo flow)
- Rollback (certified tag, DB rollback files, Vercel rollback, emergency process)

**Deliverables:**
- `P3_08_LAUNCH_CHECKLIST.md`
- `P3_08_LAUNCH_CHECKLIST_RESULTS.md`

**Launch blocking:** Yes — this is the final gate before soft launch.

---

## Safe Commit Recommendation (Before P3 Execution)

Before starting P3.1, create a safe commit of all P2 remediation work:

1. Stage the 35 modified tracked files (P2 frontend/test/migration fixes).
2. Stage the untracked documentation, test infrastructure, and configuration files.
3. Add `test-results/` to `.gitignore` if not present.
4. Commit with a clear message indicating this is the P2 work consolidation.
5. Tag as `forgecircle-p2-work-consolidated-2026-06-07` for rollback safety.

**This preserves the certified baseline (`f056a1d`) while giving P3 a clean working state.**

---

## Crash-Safe Working Rules

1. Work in small phases.
2. Do not run multiple broad tool operations at once.
3. After every phase, write a document.
4. After every phase, summarize exact next step.
5. Avoid huge context reads unless necessary.
6. Prefer targeted grep/search.
7. Do not keep long terminal processes running without timeout.
8. Commit after meaningful stable groups.
9. Tag stable milestones.
10. Stop if memory/context seems inconsistent.

---

## Next Exact Instruction Needed from Human

Before any P3 execution begins, human approval is required for:

1. **Safe commit of P2 work** — commit the 35 modified tracked files + untracked docs/infrastructure?
2. **P3 task priority** — which P3 task should start first?
3. **P3.1 batch size** — confirm 5–10 policies per batch?
4. **Sentry/monitoring approval** — proceed with Sentry setup (already in package.json)?
5. **Load test target** — staging, production, or deferred?
6. **Historical data cleanup** — human review required before any data changes.

**Default recommendation:** Start with P3.1 (RLS InitPlan) in small batches, then P3.2 (Avatar test fix), then P3.3 (monitoring).
