# FADOS V4 — Universal Layers & Tests Taxonomy

**Scope:** Module-agnostic. Applicable to ANY product, feature, or system area.
**Use:** Before declaring anything production-ready, verify every item below has evidence.

---

## Part 1: The 16 Readiness Layers

| # | Layer | What to Verify | Evidence Required | Severity |
|---|-------|---------------|-------------------|----------|
| 1 | **Security** | Auth guards, RLS policies, injection prevention (SQL/XSS/CSRF), secrets hygiene, admin helper audit | Migration files with `SECURITY DEFINER` + `search_path`; explicit admin rejection in RPCs; no secrets in code | P0 |
| 2 | **Privacy** | Data classification, PII redaction, consent flows, DPDP/GDPR readiness, anonymized aggregates | No PII in public endpoints; consent checkbox in forms; data export capability | P0 |
| 3 | **Data Integrity** | DB constraints (`NOT NULL`, `CHECK`, `UNIQUE`, `ENUM`), foreign keys, cascade rules, partial indexes, invariant enforcement | `CREATE TABLE` with constraints; `CREATE INDEX` with `WHERE` clauses; trigger-based audit logging | P0 |
| 4 | **Permissions** | Role-based access (RBAC), row-level security (RLS), ownership checks, feature flag gating | `CREATE POLICY` statements; `app_is_admin_of()` or equivalent; `is_premium()` or `has_feature()` checks | P0 |
| 5 | **Performance** | Query optimization, index coverage, N+1 prevention, pagination, connection pooling, query timeout limits | `EXPLAIN ANALYZE` output; `pg_indexes` verification; `LIMIT`/`OFFSET` on all list queries | P1 |
| 6 | **Observability** | Structured logs, error tracking, metrics, monitoring dashboards, alerting thresholds, distributed tracing | `captureException` calls; DB audit triggers; health check endpoints | P1 |
| 7 | **Resilience** | Retry logic with exponential backoff, circuit breakers, graceful degradation, fallback UI, timeout handling | `retry: 3` in API calls; `try/catch` with user-friendly messages; skeleton loaders | P1 |
| 8 | **Release Safety** | Feature flags, staged rollout, kill switches, dark launches, A/B test infrastructure | `useFeatureFlag()` hooks; `enabled` column in `feature_flags` table; per-environment config | P1 |
| 9 | **Documentation Truth** | Docs match current code; API contracts documented; migration rollback steps; onboarding guide | READMEs updated; OpenAPI/Swagger if applicable; rollback SQL per migration | P2 |
| 10 | **Rollback** | Confirmed rollback path for every migration; backward-compatible schema changes; data preservation | `DROP FUNCTION IF EXISTS`; `ALTER TABLE` additive only; blue/green deploy compatible | P1 |
| 11 | **CI/CD** | Pipeline exists; lint → build → unit tests → E2E smoke → security scan on every PR | `.github/workflows/ci.yml`; pre-commit hooks; build gate enforcement | P1 |
| 12 | **Environment Parity** | Dev / staging / production config matches; seed data parity; feature flag state consistency | `.env` templates; canonical test accounts; staging DB schema = production | P2 |
| 13 | **Integration Risk** | Third-party API contract stability; webhook reliability; external dependency fallback | Retry on external APIs; webhook idempotency keys; timeout + fallback for AI services | P2 |
| 14 | **Cost / Rate Limits** | API quota enforcement; cloud cost controls; throttling under load; credit limit gates | Rate limit tables; `429` responses; usage-based feature gates; max rows per export | P2 |
| 15 | **Accessibility** | WCAG 2.2 AA compliance: keyboard navigation, screen reader labels, focus states, color contrast, touch targets | `axe-core` scan; `aria-label` attributes; focus-visible styles; 44px touch targets | P2 |
| 16 | **AI / Prompt Regression** | Prompt drift detection; versioned prompts; output schema validation; hallucination guards | Prompt versioning; structured output parsing; fallback on AI failure; human-in-the-loop for critical decisions | P3 |

---

## Part 2: E2E Test Taxonomy (13 Types)

| # | Type | What It Tests |
|---|------|--------------|
| 1 | **lifecycle** | Full user journey: create → interact → complete → verify end state |
| 2 | **smoke** | Critical paths load without errors; server reachable; login works; core page renders |
| 3 | **role guards** | Each persona sees correct UI and is blocked from unauthorized routes |
| 4 | **admin workflows** | CRUD operations, approval/rejection, bulk actions, export, settings |
| 5 | **negative permissions** | Blocked access, unauthorized mutation attempts, CSRF simulation, direct URL access |
| 6 | **audit & notifications** | DB triggers fire; real-time notifications delivered; email sent; audit log written |
| 7 | **rate boundaries** | Daily limits enforced; max pending caps; quota exhaustion handled; throttle responses |
| 8 | **RLS policies** | Cross-user data isolation; self-data-only access; admin override verified |
| 9 | **accessibility** | axe-core WCAG 2.1 AA/2.2 AA scan; keyboard-only navigation; screen reader compatibility |
| 10 | **visual regression** | Baseline screenshots; responsive breakpoints; mobile vs desktop parity |
| 11 | **full smoke** | End-to-end: login → navigate → perform core action → logout; no console errors |
| 12 | **scheduling / time-bound** | Timezone handling; countdown accuracy; conflict detection; expiration logic |
| 13 | **settings / configuration** | Preference persistence; toggle states; form validation; custom branding |

### E2E Persona Matrix (8 Canonical Personas)

| # | Persona | Role | What to Verify |
|---|---------|------|---------------|
| 1 | **Anonymous** | No auth | Redirected from protected routes; sees public content only |
| 2 | **Approved Alumni** | `role = 'alumni'`, `approval_status = 'approved'` | Full feature access; can create/mutate own data |
| 3 | **Approved Student** | `role = 'student'`, `approval_status = 'approved'` | Route-level blocked from alumni-only features |
| 4 | **Employer** | `role = 'employer'` | Route-level blocked from alumni-only features |
| 5 | **Admin** | `role = 'admin'` | Admin console access; can mutate all data in scope |
| 6 | **Super Admin** | `role = 'super_admin'` | Platform-wide admin access |
| 7 | **Pending Alumni** | `role = 'alumni'`, `approval_status = 'pending'` | Can browse but cannot mutate; redirected on restricted routes |
| 8 | **Rejected Alumni** | `role = 'alumni'`, `approval_status = 'rejected'` | Can browse but cannot mutate; redirected on restricted routes |

---

## Part 3: Unit Test Taxonomy (12 Types)

| # | Type | What It Tests | Layer |
|---|------|--------------|-------|
| 1 | **API layer** | RPC wrapper functions: correct arguments, error handling, response parsing | Data / Integration |
| 2 | **security** | RLS simulation, unauthorized access rejection, injection prevention, input sanitization | Security |
| 3 | **audit log** | Writes triggered, pagination, filtering, ordering, immutability | Observability |
| 4 | **reasons / validation** | Required fields, schema validation, rejection reason requirements, format constraints | Data Integrity |
| 5 | **cancel / withdraw flow** | State transitions to terminal states: cancel, reject, delete, archive; reason capture | Data Integrity |
| 6 | **admin operations** | Approve, reject, bulk status update, export, hard delete, restore | Permissions |
| 7 | **service layer** | Business logic: calculations, formatting, state machines, helper utilities | Business Logic |
| 8 | **component rendering** | Card states: active / past / pending / empty / error; props validation | UI |
| 9 | **component actions** | Click handlers: schedule, cancel, end, chat open, apply, bookmark, share | UI / Interaction |
| 10 | **request / item card** | Status chips, action buttons, dropdowns, select-all, bulk actions | UI / Interaction |
| 11 | **settings panel** | Preference toggles, form validation, mode switching, availability | UI / Configuration |
| 12 | **hooks** | Custom hooks: loading states, fetch logic, cleanup, debounce, memoization | Logic / Integration |

---

## Part 4: What Autopilot Missed vs What Personas Added (20 Gaps)

| # | Gap Type | Caught By |
|---|----------|-----------|
| 1 | Admin metadata exposure in public views | @SecurityAudit + @DatabaseRLS |
| 2 | Unit test coverage for hooks | @QAEngineer + @DebugDeep |
| 3 | PropTypes / runtime type validation | @QAEngineer |
| 4 | Retry/timeout resilience | @SaaSArchitect |
| 5 | Hard-delete / GDPR erasure | @SecurityAudit |
| 6 | Audit logging for compliance | @DatabaseRLS |
| 7 | Privacy level enforcement | @SecurityAudit |
| 8 | Advanced filter indexes (GIN, partial) | @SaaSArchitect |
| 9 | CSV export sanitization | @SecurityAudit |
| 10 | Form validation (min/max, type checking) | @UIUXAudit |
| 11 | Component duplication / dead code | @SaaSArchitect |
| 12 | Plan/tier gating infrastructure | @ProductManager |
| 13 | E2E test fixture data issues | @QAEngineer |
| 14 | Rate limiting on mutations | @SecurityAudit |
| 15 | Webhook idempotency | @SaaSArchitect |
| 16 | Keyboard navigation / focus traps | @UIUXAudit |
| 17 | Visual regression (screenshot baselines) | @UIUXAudit |
| 18 | SQL pen-test (injection vectors) | @SecurityAudit |
| 19 | Cron job monitoring / dead man's switch | @SaaSArchitect |
| 20 | AI prompt regression guards | @SaaSArchitect |

---

*Generated: 2026-06-16 | FADOS V4 | Module-Agnostic Taxonomy | 16 Layers | 13 E2E Types | 12 Unit Types | 8 Personas | 20 Autopilot Gaps*
