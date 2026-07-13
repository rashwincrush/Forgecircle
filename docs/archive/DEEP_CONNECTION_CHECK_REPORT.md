# ForgeCircle — Deep Connection Check Report

**Date:** 2026-07-09
**Scope:** Full-stack connection check across Backend API, Database/RLS, UI→API wiring, UI/UX consistency, Security, and QA/Test Coverage.
**Mode:** Discovery (READ ONLY) — no fixes applied in this report.

---

## Executive Summary

| Layer | Score | Verdict |
|------|------|---------|
| Backend API | 5/10 | Inconsistent — `placementApi.js` critical, others mostly OK |
| Database / RLS | 7/10 | Healthy RLS, but migration chain drift + permissive policies |
| UI → API Wiring | 7/10 | Mostly correct, 1 P0 silent-failure in `GlobalSearch` |
| UI/UX Consistency | 3/10 | **Poor** — 4 CSS systems, 4 card patterns, no shared dashboard shell |
| Security | 6.5/10 | Good baseline, but **2 unsanitized `dangerouslySetInnerHTML` (XSS)** |
| QA / Test Coverage | 6/10 | Good unit tests, but **404 skipped E2E tests** + missing API unit tests |

**Overall Production Readiness: NOT READY** — P0 blockers exist in security (XSS) and UI/API (silent failures).

---

## P0 — Critical (Block release)

| # | Layer | Issue | File(s) |
|---|------|------|---------|
| 1 | Security | Unsanitized `dangerouslySetInnerHTML` — XSS in email preview | `components/Founder/FounderCockpit.jsx:172` |
| 2 | Security | Unsanitized `dangerouslySetInnerHTML` — XSS in news article + comments | `pages/NewsDetailPage.jsx:378, 537` |
| 3 | UI→API | `GlobalSearch.jsx` direct Supabase queries with **NO error handling** — silent failures | `components/Placement/GlobalSearch.jsx:35-37` |
| 4 | UI/UX | No unified card/loading/empty state pattern across 4 dashboards | All dashboards |
| 5 | QA | 404 skipped E2E tests (46% of suite non-executing) | `tests/e2e/**` |
| 6 | QA | Missing unit tests for critical APIs: `jobs`, `groups`, `comments`, `placementApi`, `payments`, `alumniGiving` | `src/api/**` |
| 7 | QA | Missing unit tests for auth components: `Login.js`, `Register.js` | `src/components/Auth/**` |

---

## P1 — High Priority (Fix within 1 week)

### Backend API
- `placementApi.js`: no error handling, no input validation, no auth guards, wildcard `select(*)`
- Inconsistent API return shapes and pagination across files

### Database / RLS
- `feature_flags` read policy uses `USING (true)` — all authenticated users see all flags
- `consent_versions` public read access
- Multiple `service_role` policies with `USING (true)`
- `README_ACTIVE_CHAIN.md` references 5 missing migration files
- Type files out of sync (`apps/web` vs `supabase/types` — different Postgrest versions)

### UI → API
- `ConnectionCTA.jsx`: errors only logged, no user feedback
- `OnboardingForm.jsx`: profile fetch errors only logged

### UI/UX
- 4 different CSS class systems: `dashboard-v2-*`, `glass-card`, `fc-card`, Tailwind
- 4 different button styles: `dashboard-v2-btn-*`, `btn-ocean-*`, `fc-btn-*`, DashboardShell
- Hardcoded hex colors instead of `var(--fc-*)` tokens
- No ARIA landmarks in dashboards
- `DashboardShell` only used by `PlacementDashboard`

### Security
- Hardcoded Supabase URL fallback in `aiJobService.js:9`, `groqService.js:40`
- Impersonation tokens stored in localStorage (`UserDetailsModal.js:256`)
- No CSRF protection on custom Edge Function endpoints
- Wildcard `select(*)` in `placementApi.js` relies entirely on RLS

### QA
- Auth flows missing E2E: password reset, 2FA, email verification
- Admin workflows missing E2E: user management, role changes
- Hardcoded test credentials in some E2E tests
- High external state dependencies (email delivery, feature flags)

---

## P2 — Medium Priority (Fix within 1 month)

### Database / RLS
- Missing indexes: `profiles.role`, `profiles.approval_status`, `profiles.is_active`, `jobs.status`
- `profiles` table has 11+ overlapping RLS policies — consolidate
- Soft delete pattern inconsistent across tables (`jobs`, `placement_drives` partial)
- No `updated_at` trigger attachment verification
- No JSONB CHECK constraints

### UI → API
- No loading state: `SecurityCheck.jsx`, `NotificationBell.js`, `TenantManagementPanel.jsx` RPC calls
- AuthContext profile seed fallback auto-creates profile without consent
- `JobListingsPage.js` complex useEffect dependency chains — race condition risk

### UI/UX
- No skip links in any dashboard (`.skip-link` class exists in `index.css` but unused)
- Inconsistent typography (mix of custom classes + Tailwind)
- `EmployerDashboard` missing h1

### Security
- Dev bypass mode (`FC_DEV_BYPASS_AUTH`) could leak into production builds
- File upload paths lack role-based restrictions (rely on storage RLS)
- URL params used without strict validation schema

### QA
- Dashboard, company profile, campaign components missing tests
- Placeholder assertions (`expect(true).toBe(true)`) in some E2E tests
- Limited integration test coverage

---

## P3 — Low Priority

- Public read on `achievements`, `degrees`, `departments`, `programs` (may be acceptable)
- `profiles` name fields nullable
- Standardize soft delete pattern or document variation
- Add JSONB validation constraints

---

## Cross-Layer Connection Map

```
UI Component
   │
   ├─→ src/api/* (API layer) ──→ supabase client ──→ Postgres (RLS)
   │     ✅ Most components use this
   │
   ├─→ Direct supabase.from() ──→ Postgres (RLS)
   │     ⚠️ 13 components bypass API layer
   │     ❌ GlobalSearch has no error handling
   │
   ├─→ supabase.rpc() ──→ SECURITY DEFINER functions
   │     ⚠️ 49 call sites, server-side auth not verifiable from client
   │
   ├─→ supabase.auth ──→ Supabase Auth
   │     ✅ Properly handled in AuthContext
   │
   └─→ supabase.storage ──→ Storage buckets
         ✅ Proper validation, ⚠️ path lacks role prefix
```

**Key Risk:** Client-side role checks in `ProtectedRoute` are UX-only. Real gate is RLS. RLS has permissive policies on `feature_flags`, `consent_versions`, and several `service_role` tables.

---

## Recommended Fix Order

### Phase 1 — P0 Blockers (immediate)
1. Sanitize `dangerouslySetInnerHTML` in `FounderCockpit.jsx` and `NewsDetailPage.jsx` with DOMPurify
2. Add error handling to `GlobalSearch.jsx`
3. Pick one dashboard pattern (`fc-card` + `LoadingSpinner`/`EmptyState` from `ListStates.jsx`) and migrate `AdminDashboard` first as the reference implementation
4. Triage 404 skipped E2E tests — unskip or delete with documented reason
5. Add unit tests for `placementApi.js` (it has no error handling to test, so refactor + test together)

### Phase 2 — P1 (1 week)
1. Refactor `placementApi.js`: error handling, input validation, explicit column selection
2. Restrict `feature_flags` RLS policy to admin-only
3. Sync `README_ACTIVE_CHAIN.md` with actual migration files
4. Regenerate `database.types.ts` from live schema
5. Remove hardcoded Supabase URL fallbacks
6. Add user-facing error feedback to `ConnectionCTA.jsx` and `OnboardingForm.jsx`
7. Add unit tests for `jobs`, `groups`, `comments`, `payments`, `alumniGiving` APIs
8. Add unit tests for `Login.js`, `Register.js`

### Phase 3 — P2 (1 month)
1. Migrate remaining dashboards (`AlumniDashboard`, `EmployerDashboard`, `PlacementDashboard`) to unified pattern
2. Replace hardcoded colors with `var(--fc-*)` tokens
3. Add ARIA landmarks + skip links to all dashboards
4. Add missing indexes (`profiles.role`, `profiles.approval_status`, `jobs.status`)
5. Consolidate `profiles` RLS policies
6. Add loading states to `SecurityCheck`, `NotificationBell`, `TenantManagementPanel`
7. Add E2E coverage for password reset, 2FA, email verification
8. Move impersonation tokens to httpOnly cookies

---

## Evidence Files Reviewed

**Backend API:** `src/api/placementApi.js`, `src/api/admin.js`, `src/api/dm.js`, `src/api/mentorshipApi.js`, `src/api/support.js`
**Database:** `supabase/migrations/**` (51 files), `supabase/README_ACTIVE_CHAIN.md`, `apps/web/database.types.ts`, `supabase/types/database.types.ts`
**UI→API:** 200+ component files, `src/contexts/AuthContext.js`
**UI/UX:** 15 dashboard components, 5 CSS files, 10 shared components
**Security:** `AuthContext.js`, `ProtectedRoute.js`, `Login.js`, `EnhancedRegister.js`, `utils/supabase.js`, `utils/logger.js`, `utils/fileValidation.js`, `services/groqService.js`, `services/aiJobService.js`, `components/Admin/UserDetailsModal.js`, `components/Founder/FounderCockpit.jsx`, `pages/NewsDetailPage.jsx`
**QA:** 67 unit test files, 87 E2E spec files, `jest.config.js`, `playwright.config.ts`, `tests/e2e/global-setup.ts`, `tests/e2e/_canonical-accounts.ts`, `scripts/seed-mentorship-e2e.js`, `scripts/seed-local-canonical-accounts.js`

---

**Report generated by:** Deep Connection Check orchestrator (6 parallel subagents)
**Audited by:** @BackendEngineer, @DatabaseRLS, @UIUXAudit, @SecurityAudit, @QAEngineer, @DebugDeep
