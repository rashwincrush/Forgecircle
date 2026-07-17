# ForgeCircle UI/UX Audit — 2026-07-17

## Route

ForgeQA → `@UIUXAudit` with Product and QA lenses.

## Scope and evidence

This audit covers the six account roles and the role-aware modules exposed by the React web app. Evidence reviewed:

- `apps/web/src/App.js` — 184 route declarations.
- `apps/web/src/navigation/sidebarNav.js` — role/permission/feature-flag navigation.
- `apps/web/src/contexts/AuthContext.js` — account permissions.
- `apps/web/src/features/*/manifest.json` — 16 feature manifests.
- `apps/web/src/components/Layout/V3DashboardShell.jsx`, `V3Sidebar.jsx`, `Header.js`, and their styles.
- Existing visual and sidebar evidence under `apps/docs/audits/screenshots/visual-audit/` and `apps/reports/sidebar-audit/`.
- Existing Playwright coverage under `apps/web/tests/e2e/sidebar/` and `apps/web/tests/e2e/visual-inconsistency/`.

## Account coverage

| Role | Primary page/workspace | Navigation/modules checked |
|---|---|---|
| Student | Student dashboard | Directory, opportunities, mentorship, communities, profile, notifications, messaging, placement |
| Alumni | Alumni dashboard | Directory, opportunities, mentorship, communities, giving, profile, notifications, messaging |
| Employer | Employer dashboard | Job postings, company profile, events, profile, notifications, messaging |
| Placement Officer | Placement dashboard | Companies, drives, outcome evidence, referral impact, audit trail, events, groups |
| Admin | Admin dashboard | People, content/approvals, analytics, data tools, governance, security/support |
| Super Admin | Super-admin dashboard | All admin modules plus platform-owner controls and security workflows |

## Findings

### Fixed in this pass

**P2 — Mobile navigation landmark contract.** `Header.js` exposes `aria-controls="mobile-nav"`, but the shared sidebar did not have a matching identifier. This affected every authenticated role and made the mobile menu relationship incomplete for assistive technology and automated checks.

Change applied: `V3Sidebar.jsx` now exposes `id="mobile-nav"` and a role-specific navigation label. A Playwright assertion protects the contract for all six role journeys.

### Previously identified and verified in source

- Placement Officer has `access:events` and `access:groups`; the Communities navigation can render for that role.
- Dev bypass feature flags are seeded so flagged navigation can render during local visual work.
- Sidebar search matches item labels, paths, and group labels.
- Single-item groups render as direct links to avoid duplicate labels and icons.
- The shell includes skip-to-content, keyboard navigation, focus-visible states, mobile drawer focus handling, and reduced-motion support.

## Remaining validation gaps

The repository contains screenshots and Playwright suites, but this session did not have a live authenticated browser session or canonical test password available. Therefore, the following remain **not runtime-verified in this pass**:

- Every route’s rendered empty/loading/error state at desktop and mobile widths.
- Keyboard and screen-reader behavior through every modal and form.
- Real role-by-role navigation clicks against live feature flags.
- Visual regression comparison after the current in-progress worktree changes.

## Recommended next UI pass

1. Run the role matrix at 1440px and 390px widths with canonical accounts.
2. Capture loading, empty, error, and success states for each module manifest.
3. Run axe checks on dashboards, directory, jobs, mentorship, events, admin worklist, and placement drives.
4. Review remaining legacy MUI screens for token, spacing, and responsive consistency against the shared shell.

## Verdict

**CONDITIONAL PASS for the shared shell/navigation change.** The source-level contract is fixed and protected by a regression assertion. Full page-level UI/UX certification requires the runtime matrix above.

## Handoff packet

- **From:** ForgeQA / UIUXAudit
- **To:** QAEngineer + UIUXAudit
- **Scope:** Six roles, 16 feature manifests, shared shell/navigation, existing visual evidence.
- **Files changed:** `apps/web/src/components/Layout/V3Sidebar.jsx`, `apps/web/tests/e2e/sidebar/sidebar-visual.spec.ts`.
- **Validation:** Source inspection completed; runtime tests pending canonical credentials/browser session.
- **Rollback:** Revert the two-file patch; no data, auth, or production state changed.
- **Next gate:** Run the authenticated desktop/mobile visual and accessibility matrix.
