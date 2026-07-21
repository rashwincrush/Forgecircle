# FADOS Scope & Safety Gate — Epic Autopilot

**Run:** `.fados/runs/2026-07-21-0538`  
**Date:** 2026-07-21

## User Request
Run all kinds of tests (including visual tests) for each remaining Jira epic, seed real data for the tests, and complete all epics one by one — fixing gaps as needed — on autopilot mode. Use a maximum of 5 agents at any time.

## Interpreted Task
Autopilot the remaining 8 CIRCLE epics sequentially. For each epic:
1. Run a multi-dimensional discovery/audit (visual, functional, DB/RLS, frontend code, cross-module).
2. Seed real canonical data for E2E tests.
3. Fix identified gaps.
4. Run regression tests (lint, build, E2E, visual).
5. Update Jira sub-tasks/epics to Done.

## Approved Objective
Close every remaining CIRCLE epic by producing passing, real-data-backed tests and fixing the gaps uncovered by those tests.

## In-Scope
- CIRCLE-15 Alumni Giving
- CIRCLE-16 Companies
- CIRCLE-17 Alumni Directory
- CIRCLE-25 Placement
- CIRCLE-26 Privacy Center
- CIRCLE-27 Profile
- CIRCLE-28 Support
- CIRCLE-209 Platform Gaps & Enterprise Capabilities
- Associated files under `apps/web/src/components/<module>/`, `apps/web/src/routes/`, `apps/web/tests/e2e/`, `supabase/migrations/` (via run folder first), `apps/reports/`, and `.fados/runs/2026-07-21-0538/`.

## Out-of-Scope
- Production deployments
- Other projects
- The locked Penpot template (File ID `62c64f36-5474-816c-8008-4966822ac04c`)
- Root `FADOS_*.md` artifacts (all reports go inside this run folder or `apps/reports/`)

## Allowed Actions
- Read/audit code, DB schema, RLS, tests
- Create/add test files, seed scripts, fixtures, and reports
- Edit source files to fix verified gaps
- Run lint, build, unit, E2E, and visual tests
- Transition Jira issues to Done with evidence comments
- Commit and push to the current branch

## Forbidden Actions
- Delete or reset the local DB now (deferred to the end per user)
- Run `supabase db reset` or destructive schema changes without explicit approval
- Touch `.env*`, secrets, JWT tokens, or production credentials
- Push to `main` directly
- Create/modify root `FADOS_*.md` files

## Personas / Skills / Councils (from Founder OS DB live query)
- **ForgeQA Engine** — evidence-backed readiness proof
- **QAEvidenceCouncil** — QA/evidence verdict
- **FrontendCouncil** — frontend/visual regression verdict
- **QAEngineer** — test strategy and execution
- **VisualRegressionSpecialist** — visual regression testing
- **TestDataFixtureOS** — test data and fixtures
- **AuditOrchestrator** — comprehensive multi-dimensional audit
- **ModuleWalkerOS** — systematic 30-layer traversal
- **BackendEngineer** — server/API/data layer implementation
- **FrontendEngineer** — UI implementation
- **DatabaseRLS** — schema, RLS, permissions

## Epic Processing Order
1. **CIRCLE-27 Profile** (foundational, used by Directory/Jobs; existing smoke tests)
2. **CIRCLE-17 Alumni Directory**
3. **CIRCLE-16 Companies**
4. **CIRCLE-28 Support**
5. **CIRCLE-25 Placement**
6. **CIRCLE-26 Privacy Center**
7. **CIRCLE-15 Alumni Giving**
8. **CIRCLE-209 Platform Gaps & Enterprise Capabilities**

Order may be adjusted based on blocker findings.

## Stop Conditions
- All P0 tests passing for the current epic
- Jira epic/sub-tasks moved to Done
- User explicitly stops autopilot
- A hard blocker is found that requires human decision

## Agent Concurrency Limit
Maximum 5 agents running at any time.

## Fix Mode Approval
User has already directed: "fix all the gaps when required" and "go on Auto pilot mode". This is recorded as Fix Mode approval for the in-scope epics.
