# FADOS V4 — Generic Readiness Layers & Test Taxonomy (Module-Agnostic)

**Purpose:** Universal checklist and test inventory applicable to ANY module, feature, or system area.  
**Source:** FADOS V4 canonical framework + cross-module pattern extraction (Mentorship, Directory, Alumni Giving, Job Portal, Groups, News, Help/Feedback, Dashboard).  
**Use:** Before declaring any module production-ready, verify every layer below has evidence.

---

## Part 1: The 16 Readiness Layers

| # | Layer | What to Verify | Evidence Required | Severity if Missing |
|---|-------|---------------|-------------------|-------------------|
| 1 | **Security** | Auth guards, RLS policies, injection prevention (SQL/XSS/CSRF), secrets hygiene, admin helper audit | Migration files with SECURITY DEFINER + search_path; explicit admin rejection in RPCs; no secrets in code | P0 |
| 2 | **Privacy** | Data classification, PII redaction, consent flows, DPDP/GDPR readiness, anonymized aggregates | No PII in public endpoints; consent checkbox in forms; data export capability | P0 |
| 3 | **Data Integrity** | DB constraints (NOT NULL, CHECK, UNIQUE, ENUM), foreign keys, cascade rules, partial indexes, invariant enforcement | `CREATE TABLE` with constraints; `CREATE INDEX` with `WHERE` clauses; trigger-based audit logging | P0 |
| 4 | **Permissions** | Role-based access (RBAC), row-level security (RLS), ownership checks, feature flag gating | `CREATE POLICY` statements; `app_is_admin_of()` or equivalent; `is_premium()` or `has_feature()` checks | P0 |
| 5 | **Performance** | Query optimization, index coverage, N+1 prevention, pagination, connection pooling, query timeout limits | `EXPLAIN ANALYZE` output; `pg_indexes` verification; `LIMIT`/`OFFSET` on all list queries | P1 |
| 6 | **Observability** | Structured logs, error tracking (Sentry), metrics, monitoring dashboards, alerting thresholds, distributed tracing | `captureException` calls; DB audit triggers; health check endpoints | P1 |
| 7 | **Resilience** | Retry logic with exponential backoff, circuit breakers, graceful degradation, fallback UI, timeout handling | `retry: 3` in API calls; `try/catch` with user-friendly messages; skeleton loaders | P1 |
| 8 | **Release Safety** | Feature flags, staged rollout, kill switches, dark launches, A/B test infrastructure | `useFeatureFlag()` hooks; `enabled` column in `feature_flags` table; per-environment config | P1 |
| 9 | **Documentation Truth** | Docs match current code; API contracts documented; migration rollback steps; onboarding guide | READMEs updated; OpenAPI/Swagger if applicable; rollback SQL per migration | P2 |
| 10 | **Rollback** | Confirmed rollback path for every migration; backward-compatible schema changes; data preservation | `DROP FUNCTION IF EXISTS`; `ALTER TABLE` additive only; blue/green deploy compatible | P1 |
| 11 | **CI/CD** | Pipeline exists; lint → build → unit tests → E2E smoke → security scan on every PR | `.github/workflows/ci.yml`; pre-commit hooks; build gate enforcement | P1 |
| 12 | **Environment Parity** | Dev / staging / production config matches; seed data parity; feature flag state consistency | `.env` templates; canonical test accounts; staging DB schema = production | P2 |
| 13 | **Integration Risk** | Third-party API contract stability; webhook reliability; external dependency fallback; MCP/server tool contracts | Retry on external APIs; webhook idempotency keys; timeout + fallback for AI services | P2 |
| 14 | **Cost / Rate Limits** | API quota enforcement; cloud cost controls; throttling under load; credit limit gates | Rate limit tables; `429` responses; usage-based feature gates; max rows per export | P2 |
| 15 | **Accessibility** | WCAG 2.2 AA compliance: keyboard navigation, screen reader labels, focus states, color contrast, touch targets | `axe-core` scan; `aria-label` attributes; focus-visible styles; 44px touch targets | P2 |
| 16 | **AI / Prompt Regression** | Prompt drift detection; versioned prompts; output schema validation; hallucination guards | Prompt versioning; structured output parsing; fallback on AI failure; human-in-the-loop for critical decisions | P3 |

---

## Part 2: E2E Test Taxonomy (Module-Agnostic)

### 13 Core E2E Types

| # | Type | What It Tests | Applies To | Example Modules |
|---|------|--------------|------------|-----------------|
| 1 | **lifecycle** | Full user journey: create → interact → complete → verify end state | Any workflow with state transitions | Mentorship (request→accept→schedule→end), Giving (submit→reject→verify), Jobs (post→apply→offer→accept), News (create→publish→view→comment) |
| 2 | **smoke** | Critical paths load without errors; server reachable; login works; core page renders | Every module | All modules: hub page, detail page, admin console |
| 3 | **role guards** | Each persona sees correct UI and is blocked from unauthorized routes | Any module with RBAC | All modules: anonymous, student, alumni, employer, admin, super admin, pending, rejected |
| 4 | **admin workflows** | CRUD operations, approval/rejection, bulk actions, export, settings | Admin-only features | Giving (verify/reject contributions), Directory (approve/reject profiles), Mentorship (approve mentors), Help (resolve tickets) |
| 5 | **negative permissions** | Blocked access, unauthorized mutation attempts, CSRF simulation, direct URL access | Any module with auth | All modules: alumni accessing admin routes; students accessing alumni-only features |
| 6 | **audit & notifications** | DB triggers fire; real-time notifications delivered; email sent; audit log written | Any module with side effects | Giving (contribution status change → notification), Mentorship (request → mentor notified), Help (ticket update → user notified) |
| 7 | **rate boundaries** | Daily limits enforced; max pending caps; quota exhaustion handled; throttle responses | Any module with limits | Giving (max 5 recurring schedules), Mentorship (daily request limit), Messaging (spam prevention) |
| 8 | **RLS policies** | Cross-user data isolation; self-data-only access; admin override verified | Any module with RLS | Directory (profiles), Giving (contributions), Mentorship (relationships), Messaging (conversations) |
| 9 | **accessibility** | axe-core WCAG 2.1 AA/2.2 AA scan; keyboard-only navigation; screen reader compatibility | Any UI module | All modules: landing pages, forms, tables, modals |
| 10 | **visual regression** | Baseline screenshots; responsive breakpoints; mobile vs desktop parity | Any module with UI | All modules: page layouts, component states, empty states |
| 11 | **full smoke** | End-to-end: login → navigate → perform core action → logout; no console errors | Any module | All modules: complete user session without JS errors |
| 12 | **scheduling / time-bound** | Timezone handling; countdown accuracy; conflict detection; expiration logic | Any module with dates | Giving (campaign deadlines), Events (RSVP deadlines), Mentorship (session scheduling) |
| 13 | **settings / configuration** | Preference persistence; toggle states; form validation; custom branding | Any module with user config | Giving (white-label), Mentorship (availability toggle), Directory (privacy settings) |

### E2E Persona Matrix (8 Canonical Personas)

| Persona | Role | What to Verify | Modules Applied |
|---------|------|--------------|-----------------|
| Anonymous | No auth | Redirected from protected routes; sees public content only | All |
| Approved Alumni | `role = 'alumni'`, `approval_status = 'approved'` | Full feature access; can create/mutate own data | All |
| Approved Student | `role = 'student'`, `approval_status = 'approved'` | Route-level blocked from alumni-only features | Giving, Directory, Mentorship |
| Employer | `role = 'employer'` | Route-level blocked from alumni-only features | Giving, Directory, Mentorship |
| Admin | `role = 'admin'` | Admin console access; can mutate all data in scope | All |
| Super Admin | `role = 'super_admin'` | Platform-wide admin access | All |
| Pending Alumni | `role = 'alumni'`, `approval_status = 'pending'` | Can browse but cannot mutate; redirected on restricted routes | All |
| Rejected Alumni | `role = 'alumni'`, `approval_status = 'rejected'` | Can browse but cannot mutate; redirected on restricted routes | All |

---

## Part 3: Unit Test Taxonomy (Module-Agnostic)

### 12 Core Unit Test Types

| # | Type | What It Tests | Layer |
|---|------|--------------|-------|
| 1 | **API layer** | RPC wrapper functions: correct arguments, error handling, response parsing | Data / Integration |
| 2 | **Security** | RLS simulation, unauthorized access rejection, injection prevention, input sanitization | Security |
| 3 | **audit log** | Writes triggered, pagination, filtering, ordering, immutability | Observability |
| 4 | **reasons / validation** | Required fields, schema validation, rejection reason requirements, format constraints | Data Integrity |
| 5 | **cancel / withdraw flow** | State transitions to terminal states: cancel, reject, delete, archive; reason capture | Data Integrity |
| 6 | **admin operations** | Approve, reject, bulk status update, export, hard delete, restore | Permissions |
| 7 | **service layer** | Business logic functions: calculations, aggregations, filters, transformations | Performance |
| 8 | **component rendering** | UI states: loading, empty, error, success, partial data; props validation | Resilience |
| 9 | **component actions** | Button clicks, form submits, modal opens, navigation triggers, toast notifications | UX |
| 10 | **card / list item** | Status chips, action buttons, conditional rendering, hover states, click handlers | UX |
| 11 | **settings panel** | Mode toggles, preference save, validation, default values, feature flag gating | Release Safety |
| 12 | **hooks** | Custom React hooks: query states, mutation invalidation, caching, refetch, enabled/disabled | Performance |

### Additional Unit Test Patterns (Cross-Module)

| Type | What It Tests | Example |
|------|--------------|---------|
| **Constants / labels** | Status label mappings, color mappings, enum translations | `contributionStatusLabels`, `itemPurposeTypeLabels` |
| **Date / time logic** | Countdown accuracy, timezone conversion, expiration detection | `useCountdown`, `isCampaignEnded` |
| **PDF / export generation** | Blob creation, content validation, filename formatting | `generateContributionReceiptPdf`, `exportAnalyticsCsv` |
| **Filter / search** | Query param serialization, debounce, result ranking | `useDirectorySearch`, `useJobFilter` |
| **Pagination** | Cursor/page handling, boundary conditions, empty pages | `usePaginatedQuery`, `getNextPageParam` |
| **Form validation** | Schema validation, error messages, submit guards | `useZodForm`, `validateContributionAmount` |
| **Feature flag gating** | Flag read, fallback behavior, tier enforcement | `useFeatureFlag`, `usePlanAccess` |
| **Cache invalidation** | Query key structure, stale time, optimistic updates | `queryClient.invalidateQueries`, `optimisticUpdate` |

---

## Part 4: Security Audit Checklist (Generic)

| # | Check | How to Verify | Evidence |
|---|-------|--------------|----------|
| 1 | Admin helper function audited | Read the actual function definition; verify dual-path or multi-source role check | `SELECT pg_get_functiondef('app_is_admin_of'::regprocedure);` |
| 2 | All RPCs use SECURITY DEFINER | `SELECT prosecdef FROM pg_proc WHERE proname = 'your_rpc'` | All `prosecdef = true` |
| 3 | Safe search_path on RPCs | Verify `SET search_path = public` in function body | No implicit schema resolution |
| 4 | Admin-only RPCs reject non-admin | Read function body for `IF NOT admin THEN RAISE EXCEPTION` | Explicit guard before data access |
| 5 | RLS enabled on all new tables | `SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public'` | `rowsecurity = true` |
| 6 | RLS policies cover all access patterns | `SELECT policyname, permissive, roles, cmd, qual FROM pg_policies` | SELECT/INSERT/UPDATE/DELETE each have policies |
| 7 | Input sanitization on free-text fields | Verify server-side stripping of `<script>`, `javascript:`, `onerror=` | Code inspection of update RPCs |
| 8 | Rate limiting enforced | Max active rows per user; dedup checks; daily caps | `CHECK` constraints or RPC-level validation |
| 9 | No PII in public endpoints | E2E regex scan for email patterns in page content; verify aggregate-only responses | `expect(pageContent).not.toMatch(/email-regex/)` |
| 10 | Self-data-only access verified | RLS policy uses `auth.uid() = owner_id` not just `true` | Policy `USING` clause inspection |
| 11 | Secrets not in code | `grep -r "password\|secret\|token" --include="*.js" --include="*.ts"` | All references use `process.env` |
| 12 | SQL injection prevention | Parameterized queries only; no string concatenation in SQL | `supabase.from().select().eq()` pattern |

---

## Part 5: Performance & Load Checklist (Generic)

| # | Check | How to Verify | Target |
|---|-------|--------------|--------|
| 1 | Query plan for list queries | `EXPLAIN (ANALYZE, BUFFERS, FORMAT JSON)` | No sequential scans on large tables |
| 2 | Index coverage verification | `SELECT indexname, indexdef FROM pg_indexes` | Index on all `WHERE`, `JOIN`, `ORDER BY` columns |
| 3 | Timing benchmark | 3-run average with `clock_timestamp()` | < 200ms for list; < 500ms for export |
| 4 | Row count sanity | `COUNT(*)` per table with active filters | Baseline for capacity planning |
| 5 | Pagination on all list endpoints | `LIMIT`/`OFFSET` or cursor-based | No unbounded `SELECT *` |
| 6 | N+1 prevention | Verify single query with `JOIN` vs multiple round-trips | RPC returns joined data in one call |
| 7 | Connection pool monitoring | `pg_stat_activity` peak count | < 80% of pool capacity |
| 8 | Frontend bundle impact | `npm run build` output size | No significant increase from new dependencies |
| 9 | Memory leak check | Heap snapshot before/after long session | No unbounded growth in React state |
| 10 | Concurrent mutation safety | Two users submit simultaneously | Unique constraints prevent duplicates |

---

## Part 6: Documentation Layers (Generic)

| # | Document | Purpose | Owner |
|---|----------|---------|-------|
| 1 | **FADOS Enterprise Readiness Scorecard** | Raw score + hard caps + final score + evidence citations | `@ClaimSafety` + `@DocumentationOS` |
| 2 | **FADOS Release Evidence Packet** | GO/NO-GO verdict, rollback plan, verification SQL, file manifest | `@HandoverOS` |
| 3 | **Migration Rollback Notes** | Per-migration `DROP` commands; backward compatibility statement | `@DatabaseRLS` |
| 4 | **Feature Flag Blueprint Update** | Tier mapping; implemented status; add-on pricing | `@PricingArchitect` |
| 5 | **API Contract Documentation** | RPC signatures; input/output schemas; error codes | `@APIArchitect` |
| 6 | **E2E Test Documentation** | Persona matrix; test data setup; canonical accounts | `@QAEngineer` |
| 7 | **Security Audit Report** | Admin helper verification; RLS policy inventory; input sanitization | `@SecurityAudit` |
| 8 | **Performance Benchmark Report** | Query plans; timing results; index inventory; capacity baseline | `@SaaSArchitect` |
| 9 | **Claim Safety Reconciliation** | Proven vs assumed vs unknown vs contradicted claims | `@ClaimSafety` |
| 10 | **Post-Deployment Verification** | SQL snippets to run after deploy; smoke test checklist | `@QAEngineer` + `@DebugDeep` |

---

## Part 7: Scoring Formula (Generic)

```
Raw Score = sum of (Dimension Weight × Subscore)

Dimensions:
- Discovery Complete          10%
- Surface Map Verified        10%
- Missing Layers Closed       15%
- Hardening Plan Executed     20%
- E2E Proof Passing           25%
- Release Evidence Packaged   10%
- Claim Safety Green          10%

Hard Caps (applied in order):
- Discovery incomplete                    → max 40
- Reverse Engineering contradictions    → max 50
- Any P0 blocker exists                   → max 60
- Any P1 blocker exists                   → max 70
- Security/privacy untested               → max 75
- Critical E2E paths missing              → max 80
- E2E tests skipped or mocked             → max 85
- No GO/NO-GO/CONDITIONAL GO verdict     → max 90
- Unresolved ClaimSafety assumptions      → max 95

Final Score = min(Raw Score, Lowest Applicable Cap)
```

---

## Part 8: Module-Agnostic Handoff Packet Template

```markdown
# FADOS Handoff Packet — [Module Name]

## Verdict: [GO / CONDITIONAL GO / NO-GO]

### What Changed
- [Feature 1]: [Files], [Flag]
- [Feature 2]: [Files], [Flag]

### Testing
- Unit tests: [N] passed
- E2E tests: [N] passed
- Build: [PASS / FAIL]

### Security
- Admin helper audited: [YES / NO]
- RLS on new tables: [YES / NO]
- Input sanitization: [YES / NO]

### Performance
- Load verification: [YES / NO]
- Query plans reviewed: [YES / NO]

### Rollback
- [Migration 1]: [DROP command]
- [Migration 2]: [DROP command]

### Post-Deploy Verification
```sql
-- Verify RPCs exist
SELECT proname FROM pg_proc WHERE proname IN (...);

-- Verify tables exist
SELECT tablename FROM pg_tables WHERE schemaname = 'public' AND tablename IN (...);

-- Verify RLS
SELECT tablename, rowsecurity FROM pg_tables WHERE schemaname = 'public' AND tablename IN (...);
```

*Gate tag: [STAGE-SAFE / STAGE-HOLD / STAGE-BLOCKED]*
```

---

*Generated from FADOS V4 canonical framework + cross-module pattern extraction.*  
*Applicable to: Mentorship, Directory, Alumni Giving, Job Portal, Groups, News, Help/Feedback, Dashboard, Messaging, Events, or any future module.*
