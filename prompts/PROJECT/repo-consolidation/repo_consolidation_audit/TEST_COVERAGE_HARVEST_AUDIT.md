# TEST COVERAGE HARVEST AUDIT

**Date:** 2026-06-09
**Mode:** Discovery Only

---

## 1. Canonical Test Files (Already Present)

| # | File | Type | What It Tests | Status |
|---|------|------|---------------|--------|
| 1 | `components/Auth/Onboarding.smoke.test.js` | Smoke | Component renders without crash | Skipped (`describe.skip`) |
| 2 | `components/common/__tests__/Avatar.test.jsx` | Unit | Avatar rendering, initials, fallbacks | Active |
| 3 | `components/Jobs/__tests__/jobApply.integration.test.js` | Integration | Job application flow | Active |
| 4 | `services/__tests__/socialLinks.validation.test.js` | Unit | Social link URL validation | Active |
| 5 | `utils/mapProfileForUI.test.js` | Unit | Profile mapping for UI | Active |

**Canonical total: 5 files**

---

## 2. Tenant Test Files (17 Total)

### Tier 1: Immediately Portable (7 files)

| # | File | What It Tests | Tenant Deps | Port Effort | Value |
|---|------|---------------|-------------|-------------|-------|
| 1 | `components/common/__tests__/Avatar.test.jsx` | Avatar rendering | NONE | 5 min | HIGH |
| 2 | `components/common/__tests__/LoadingSpinner.test.js` | Spinner rendering | NONE | 5 min | LOW |
| 3 | `components/Directory/__tests__/DirectoryCardSplit.test.jsx` | Profile card display | NONE | 5 min | MEDIUM |
| 4 | `services/__tests__/socialLinks.validation.test.js` | URL validation | NONE | 5 min | MEDIUM |
| 5 | `utils/__tests__/directoryDisplay.test.js` | Profile field helpers | NONE | 5 min | MEDIUM |
| 6 | `utils/__tests__/mapProfileForUI.test.js` | Profile mapping | NONE | 5 min | MEDIUM |
| 7 | `components/Auth/Onboarding.smoke.test.js` | Smoke test | LOW (mocked) | 5 min | LOW |

**Note:** Canonical already has files 1, 4, 5, 6. Only files 2, 3, 7 are net-new.

### Tier 2: Refactorable with Medium Effort (5 files)

| # | File | What It Tests | Refactor Needed | Effort | Value |
|---|------|---------------|-----------------|--------|-------|
| 8 | `components/Directory/__tests__/DirectoryPage.integration.test.jsx` | Directory RPC + MSW | Remove institution_id | 15 min | MEDIUM |
| 9 | `components/Jobs/__tests__/JobListingsPage.integration.test.jsx` | Job listings RPC | Remove institution_id | 15 min | MEDIUM |
| 10 | `hooks/__tests__/useDirectorySecure.test.js` | Directory hook | Generalize RPC params | 10 min | MEDIUM |
| 11 | `pages/__tests__/TsaOnboardingPage.integration.test.jsx` | Onboarding flow | Rename/generalize | 15 min | MEDIUM |
| 12 | `utils/__tests__/tsaOnboardingAccess.test.js` | Onboarding access | Generalize role | 10 min | MEDIUM |

### Tier 3: High Tenant Coupling — Do Not Port (5 files)

| # | File | Why Not Portable |
|---|------|------------------|
| 13 | `components/Admin/users/__tests__/TenantUsersPage.test.jsx` | Heavy TenantContext, useTenantUsersGrid dependency |
| 14 | `hooks/__tests__/useInstitutionFeatures.test.jsx` | Institution_id entitlements system (not in canonical) |
| 15 | `pages/console-admin/__tests__/ConsoleAdminTenantAdminsPage.integration.test.jsx` | Tenant owner management (not standalone) |
| 16 | `routes/__tests__/TenantGuards.test.jsx` | TenantContext route guards (not standalone) |
| 17 | `routes/__tests__/TenantPlanesRouting.test.jsx` | Multi-plane tenant routing (not standalone) |

---

## 3. Evidence Vault E2E Tests (Archived)

Path: `Backup/ForgeCircle_EVIDENCE_VAULT/project_archive/08_test_artifacts/tests/e2e/`

| File | What It Tests | Portable? |
|------|-------------|-----------|
| `admin-comprehensive-workflows.spec.ts` | Admin CRUD workflows | Needs review |
| `ashstu-approval-workflow.spec.ts` | User approval flow | Needs review |
| `ashstu-complete-workflow.spec.ts` | Full user lifecycle | Needs review |
| `lifecycle/cross-role-workflows.spec.ts` | Cross-role interactions | Needs review |

**Status:** Archived in evidence vault, not in active codebase. **Backlog item.**

---

## 4. Recommended Test Backlog

| Priority | Action | Files | Effort |
|----------|--------|-------|--------|
| P1 | Port simple unit tests from tenant | LoadingSpinner, DirectoryCardSplit | 10 min |
| P2 | Refactor integration tests | DirectoryPage, JobListingsPage | 30 min |
| P3 | Review evidence vault E2E tests | 4 spec files | 1 hour |
| P4 | Add missing module tests | Auth, Events, Groups, Mentorship, Messages | 4 hours |
| P5 | Add Cypress/Playwright E2E | Full user journeys | 8 hours |

---

## 5. Verdict

Canonical has **5 test files** (more than the 0 initially reported). Porting all tenant tests would add marginal value since most are either:
- **Already present** in canonical (Avatar, socialLinks, directoryDisplay, mapProfileForUI)
- **Tenant-coupled** and not applicable to standalone
- **Low-value** (smoke tests, spinners)

**Recommendation:** Do not block PR on test coverage. Add as backlog.

---

**TEST AUDIT COMPLETE.**
