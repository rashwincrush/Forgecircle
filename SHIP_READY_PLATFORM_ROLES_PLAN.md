# Full Plan — ForgeCircle Platform Roles Ship-Ready Drill

## Reference Playbooks (Confluence)

| Document | URL |
|----------|-----|
| **Live Production UI/UX Inspection & Error Fix Playbook** (9 phases + Fix-Run-Fix loop) | https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/7045122 |
| **UI/UX Quality Checks for Production Inspections** (6 categories — run after functional checks pass) | https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/6848525 |

---

## Hard Rules (Pinned)

1. **One role at a time, fully.** Complete ALL phases + ALL UX quality checks for ONE role before starting the next. Role 1 finishes fully → update `role-data-platform.js` → save → Role 2 starts.
2. **Maximum 3 subagents per task/session.** Switch to inline execution after 3.
3. **Real data only.** No synthetic/mock data. All test data created in Production ForgeCircle Supabase DB must be real (real tenant names, real account structures, real user profiles).
4. **Local dev server + Production ForgeCircle Supabase DB.** Frontend runs locally via `pnpm dev:web`. All data reads/writes hit Production Supabase.
5. **Fix all DB issues via MCP in production.** Follow the locked migration workflow from AGENTS.md:
   - Create migration file in `supabase/migrations/YYYYMMDD_HHMMSS_name.sql`
   - Push via FoundersOS MCP `apply_migration`
   - Verify via `execute_sql` (NOT `get_advisors`)
   - Archive migration file to `supabase/migrations_legacy_archived/`
   - Append to `supabase/applied_migrations_log.sql`
   - Commit immediately
6. **Fix Mode pauses for your approval.** Discovery + Planning are autonomous. Actual fixes (code/DB changes) wait for: "Approve Fix Mode for this batch."
7. **ClaimSafety on every stage.** No claiming production-ready/secure/complete without proven evidence.

---

## Frameworks

### Live Production UI/UX Inspection & Error Fix Playbook (9 Phases)

**Source:** [Confluence — Live Production UI/UX Inspection & Error Fix Playbook](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/7045122)

This is the core playbook. It runs **per-role** — complete all 9 phases for one role, then repeat for the next.

| Phase | Name | Outcome |
|-------|------|---------|
| 1 | Safety Check & Environment Discovery | Production endpoints identified, access verified |
| 2 | Production Audit (DB / API / Auth) | Current state mapped, P0 issues identified |
| 3 | Production Fixes (P0 / P1) | Blocking issues resolved via migrations |
| 4 | Test Account & Credentials | Working test account with correct role |
| 5 | Environment Configuration | Local app pointing at production backend |
| 6 | Automated Inspector Setup | Playwright/Appium spec capturing all telemetry |
| 7 | Iterative Fix-Run-Fix Loop | All errors resolved, UI rendering correctly |
| 8 | Navigation / IA Audit | Sidebar/menu shows correct items per role |
| 9 | Verification & Handoff | Evidence packet, browser preview, next-issue tracker |

**Core methodology — iterative Fix-Run-Fix loop:**
1. Run the automated inspector → capture all errors, RPC statuses, DOM/screen state
2. Diagnose root cause for each error (DB, frontend, config, auth)
3. Fix the root cause (migration, code edit, config change)
4. Rebuild and re-run the same inspector
5. Compare results across runs — errors should decrease monotonically
6. Repeat until 0 blocking errors and UI renders correctly

### UI/UX Quality Checks (6 Categories — Run After Phase 6 Passes Functionally)

**Source:** [Confluence — UI/UX Quality Checks for Production Inspections](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/6848525)

The 9-phase playbook verifies **functional correctness** (login works, RPCs succeed, sidebar renders). These 6 categories add the **design quality layer** that must run **after** functional checks pass.

#### Category 1: Data Truth Checks (P0)

**Principle:** A displayed value must be real data from the API, not a default/placeholder. `0` is only valid if the API returned a confirmed zero. If the API failed, the card must show `Unavailable`, `—`, or a skeleton state — never `0`.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 1.1 | Every metric card value comes from a successful API response | Card value === API response value. No card shows a hardcoded default. |
| 1.2 | If an API call fails, the corresponding card shows an error/unavailable state — not 0 | Failed card shows error state. No card shows 0 when data is unknown. |
| 1.3 | No card shows a value when the underlying data source is unavailable | Each card has: loading, error, success, and stale states. |
| 1.4 | Numeric values are formatted correctly (no raw floats, no missing commas) | All numbers use locale-appropriate formatting. |

**Anti-patterns to flag:** Card shows 0 during API failure; card shows value but no timestamp; card shows value but RPC returned error; all cards show 0 simultaneously.

#### Category 2: Error State Checks (P0)

**Principle:** Errors must be communicated clearly, without contradiction, and with a direct recovery action. "Please refresh" is not a recovery action — a Retry button is.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 2.1 | Only one error message per failure | 1 failure = 1 primary error presentation. |
| 2.2 | Error messages use consistent wording | All messages about the same failure use the same wording. |
| 2.3 | Every error has a direct recovery action (button/link), not just "please refresh" | Every error includes a clickable recovery action. |
| 2.4 | Error messages do not contradict other status indicators on the same page | All status indicators on the page are consistent. |
| 2.5 | Error severity is visually distinguishable | P0 errors use red/alert styling. P3 warnings use yellow/info styling. Visually distinct. |

**Anti-patterns to flag:** Inline alert + toast for same error; "Please refresh" with no retry button; "All systems operational" while showing data-load error; "Something went wrong" with no detail.

#### Category 3: Visual Element Checks (P1)

**Principle:** Every visual element must communicate meaning. Decorative elements that look like broken UI, loading placeholders, or navigation controls are confusing.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 3.1 | No oversized decorative elements that compete with data values | Decorative elements are smaller than or equal to the data value. |
| 3.2 | Every icon/arrow has a clear semantic meaning | Every icon has a tooltip or clear contextual meaning. |
| 3.3 | Trend indicators (up/down arrows) only appear when trend data is available | No trend indicators without trend data. |
| 3.4 | Loading states use skeletons, not 0 or blank | Loading = skeleton/spinner. Never 0 or blank during load. |
| 3.5 | Empty states communicate "no data yet" not "broken" | Empty state has: message + guidance + (optional) CTA. |

#### Category 4: Responsive Behavior Checks (P1)

**Principle:** The dashboard must work at multiple viewport sizes. A single-viewport inspection misses responsive issues.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 4.1 | Dashboard tested at 3+ viewports | 1920px, 1366px, 768px — all render without horizontal scroll or overflow. |
| 4.2 | Sidebar collapses at narrow widths | Sidebar collapses below 1100px. Hamburger menu appears. |
| 4.3 | Metric cards reflow to fewer columns at narrow widths | 3-col desktop, 2-col laptop, 1-col tablet. |
| 4.4 | No horizontal scroll at any tested viewport | scrollWidth ≤ innerWidth at all tested viewports. |
| 4.5 | Cookie/consent banner does not block main content at any viewport | Banner is compact (≤15% viewport height) or dismissible with one click. |
| 4.6 | Top navigation/actions remain accessible at narrow widths | All top-bar actions accessible (may be in dropdown at narrow widths). |

#### Category 5: Semantic & Terminology Checks (P1)

**Principle:** The same concept should use the same word everywhere. Status labels must be backed by evidence. Placeholders must match what the user can actually do.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 5.1 | Role name is consistent across URL, nav, greeting, badges, and permissions | One role name used everywhere. |
| 5.2 | Every status label ("Live", "Healthy", "Operational") has supporting evidence | Status labels include: label + evidence (timestamp, count, or check result). |
| 5.3 | Search placeholder matches what the user can search for | Placeholder accurately describes the search scope. |
| 5.4 | Page title matches the page's actual purpose | Title + subtitle accurately describe the page content. |
| 5.5 | Button labels describe the action, not the outcome | Button labels are action verbs. |

#### Category 6: Accessibility Checks (P1)

**Principle:** The dashboard must be usable by people using screen readers, keyboard navigation, and users with visual impairments.

| # | Check | Pass Criteria |
|---|-------|---------------|
| 6.1 | All page content contained by landmarks (main, nav, header, footer, aside) | axe-core "best-practice" landmark rule passes. |
| 6.2 | Keyboard navigation works (Tab/Shift+Tab/Enter/Escape) | Every interactive element is keyboard-reachable and operable. |
| 6.3 | Focus management on route changes | Focus moves to main content or page heading on route change. |
| 6.4 | ARIA labels on icon-only buttons | Every icon-only button has `aria-label` or `title`. |
| 6.5 | Color contrast meets WCAG AA (4.5:1 for text, 3:1 for large text) | All text and interactive elements pass contrast checks. |
| 6.6 | Skip-to-content link present and functional | Skip link is first focusable element, jumps to main content. |

---

## Phase 0: Pre-Work (Before Any Role) — COMPLETED

### 0A. Inventory ForgeCircle Production DB — DONE

- [x] Queried all roles, permissions, RLS policies, RPCs, tables, user counts via FoundersOS MCP `execute_sql`
- [x] Mapped the full backend
- [x] Identified existing test data vs what needed to be created
- [x] Output: `.fados/runs/2026-08-03-ship-ready/FADOS_PHASE_0A_DB_INVENTORY.md`

### 0B. Create Real Test Data in Production DB — DONE

- [x] Created 6 test users for each platform role (AM, PS, CSM, IO, PA, PO)
- [x] Reset passwords for all test accounts
- [x] Fixed NULL email_change issue blocking login
- [x] Verified all 6 accounts can log in
- [x] Output: `supabase/migrations/20260804_080000_ship_ready_test_data.sql` + `20260804_190000_fix_auth_users_null_email_change.sql` + `20260804_190100_fix_test_account_passwords.sql`

### 0C. Audit `role-data-platform.js` — DONE

- [x] Audited all 6 role data files for false claims
- [x] Fixed 35 false claims across PA and PO role data
- [x] Added 50 verified gap tags
- [x] Output: `apps/web/public/role-data-platform.js`

---

## Per-Role Pipeline (Run Fully For Each Role Before Moving to Next)

**Order:** Account Manager → Platform Support → CSM → Implementation Officer → Platform Admin → Platform Owner

For each role, complete ALL of the following in sequence:

### Phase 1: Safety Check & Environment Discovery

- [ ] Verify production Supabase endpoints and access
- [ ] Confirm local dev server can connect to production
- [ ] Document the role's production credentials

### Phase 2: Production Audit (DB / API / Auth)

- [ ] Map the role's routes, components, RPCs, permissions, RLS policies from production DB
- [ ] Identify P0 issues (auth failures, RPC 403s, missing tables, broken RLS)
- [ ] Document findings in run folder `.fados/runs/YYYY-MM-DD-ship-ready/role-N-<name>/`

### Phase 3: Production Fixes (P0 / P1)

- [ ] Fix blocking DB issues via migration workflow
- [ ] Fix blocking code issues (routes, permissions, components)
- [ ] Verify fixes via `execute_sql`

### Phase 4: Test Account & Credentials

- [ ] Verify test account exists with correct role
- [ ] Verify login works and redirects to correct dashboard
- [ ] Verify role permissions are correctly assigned

### Phase 5: Environment Configuration

- [ ] `.env.local` pointing at production Supabase
- [ ] Dev server running on localhost
- [ ] Test account can authenticate against production

### Phase 6: Automated Inspector Setup + Run

- [ ] Playwright spec captures: console errors, network errors, RPC failures, route accessibility, sidebar items, button contrast, heading presence
- [ ] Run inspector for this role
- [ ] Capture all telemetry to JSON

### Phase 7: Iterative Fix-Run-Fix Loop

- [ ] Diagnose each error (DB, frontend, config, auth)
- [ ] Fix root cause
- [ ] Re-run inspector
- [ ] Compare results — errors must decrease monotonically
- [ ] Repeat until: 0 blocking console errors, 0 RPC errors, 0 network errors, all routes accessible, no sidebar leaks

### Phase 8: Navigation / IA Audit

- [ ] Sidebar shows only items this role should see
- [ ] No tenant-scoped items leak into platform roles
- [ ] No platform-scoped items leak into tenant roles
- [ ] All sidebar links navigate to accessible pages

### Phase 9: Verification & Handoff

- [ ] Evidence packet compiled (telemetry JSON, screenshots, fix log)
- [ ] Browser preview available for Ashwin to review
- [ ] Next-issue tracker updated with any remaining non-blocking issues

### UX Quality Checks (6 Categories — After Phase 6 Passes Functionally)

- [ ] **Category 1: Data Truth (P0)** — card values match API responses, no fake 0s, loading/error/stale states
- [ ] **Category 2: Error State (P0)** — one error per failure, retry buttons, no contradictions, severity distinguishable
- [ ] **Category 3: Visual Element (P1)** — no oversized decoration, skeletons not 0s, empty states have guidance
- [ ] **Category 4: Responsive (P1)** — 3 viewports (1920/1366/768), sidebar collapse, card reflow, no horizontal scroll
- [ ] **Category 5: Semantic/Terminology (P1)** — role name consistent, status labels backed by evidence, button labels are action verbs
- [ ] **Category 6: Accessibility (P1)** — landmarks, keyboard nav, focus management, ARIA labels, color contrast, skip link

### Post-Role Closure (After EVERY Role, Not At The End)

- [ ] **Update `role-data-platform.js`** for this role IMMEDIATELY:
  - Add verdict badges (GO/NO-GO, readiness score, P0/P1 counts)
  - Update verified gaps (proven from the drill — replace assumed gaps with proven ones)
  - Update stage tags (missing → fixed, or missing → confirmed blocked)
  - Save file
- [ ] **Move to next role**

---

## Progress Tracker

### What Was Already Completed (Batched Across All 6 Roles)

The initial run completed **Phases 1-8 (functional layer)** for all 6 roles in a batch, plus P0/P1 fixes. This is the functional foundation — it verified that login works, routes are accessible, RPCs succeed, and sidebars are scoped correctly. The **design quality layer** (6 UX categories) and **per-role closure** were NOT done.

| Phase | AM | PS | CSM | IO | PA | PO |
|-------|----|----|-----|----|----|-----|
| 1 — Safety & Env Discovery | DONE | DONE | DONE | DONE | DONE | DONE |
| 2 — Production Audit | DONE | DONE | DONE | DONE | DONE | DONE |
| 3 — Production Fixes (P0/P1) | N/A | DONE | N/A | N/A | N/A | DONE |
| 4 — Test Account & Credentials | DONE | DONE | DONE | DONE | DONE | DONE |
| 5 — Environment Configuration | DONE | DONE | DONE | DONE | DONE | DONE |
| 6 — Automated Inspector Setup | DONE | DONE | DONE | DONE | DONE | DONE |
| 7 — Fix-Run-Fix Loop | DONE | DONE | DONE | DONE | DONE | DONE |
| 8 — Navigation/IA Audit | DONE | DONE | DONE | DONE | DONE | DONE |
| 9 — Verification & Handoff | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 1 — Data Truth (P0) | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 2 — Error State (P0) | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 3 — Visual Element (P1) | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 4 — Responsive (P1) | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 5 — Semantic/Terminology (P1) | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |
| UX Cat 6 — Accessibility (P1) | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL | PARTIAL |
| Closure — role-data-platform.js update | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE | NOT DONE |

**Functional verification results (all 6 roles):**
- 33/33 routes accessible
- 0 RPC errors, 0 network errors
- 0 sidebar leaks
- 0 heading mismatches
- 0 button contrast failures (after disabled-state exemption + parent-bg walk fix)

**P0/P1 fixes applied (batched):**
1. `admin_list_support_tickets` RPC — added `platform.support.access` permission check (PS was getting 403)
2. `/admin/access-requests` route — removed AdminGate, changed permission to `platform.support.access` (PS was blocked)
3. `platform_owner_role_changes` FK constraints — added 3 FKs to `profiles.id` (PostgREST joins were returning 400)
4. PO tenant membership removal — PO had `tenant_role='admin'` causing tenant-scoped sidebar items to leak
5. Heading mismatches — fixed 4 test expectations to match actual page headings
6. Button contrast — fixed Platform Health buttons + added disabled-state exemption to test
7. Accessibility landmark — wrapped banners div in `<aside>` in V3DashboardShell

### What Remains (Per-Role, Sequential)

For each role, starting from Role 1 (Account Manager):
1. Re-verify functional layer (quick re-run of inspector — should still pass)
2. Run all 6 UX Quality Categories
3. Fix any UX issues found
4. Compile evidence packet (Phase 9)
5. Update `role-data-platform.js` with verdict badges and verified gaps
6. Move to next role

---

## Role Details

| # | Role | Priority | Email | Routes | Key Known Gaps to Verify & Fix |
|---|------|----------|-------|--------|-------------------------------|
| 1 | Account Manager | 40 | am@forgecircle.test | 5 | No messaging, no notifications, no settings, no support. Renewals/Expansion/Contracts/NRR flows need verification. |
| 2 | Platform Support | 50 | platform-support@forgecircle.test | 2 | No messaging, no notifications, no settings. Support tickets + View-As need verification. |
| 3 | Customer Success Manager | 35 | csm@forgecircle.test | 5 | Blocked from messaging/notifications. Tenant health/at-risk alerts need verification. |
| 4 | Implementation Officer | 30 | implementation-officer@forgecircle.test | 2 | No messaging, no notifications, no settings, no support. Onboarding queue/case detail need verification. |
| 5 | Platform Admin | 20 | platform-admin-pure@forgecircle.test | 9 | No View-As, no Role Swap, no Access Control. Institutions/Packages/Templates/Health/Users need verification. |
| 6 | Platform Owner | 10 | platform-owner@forgecircle.test | 10 | Access Control blocked for all roles. Full platform management needs verification. |

---

## Data Sources

- **Production ForgeCircle Supabase DB** via FoundersOS MCP — `execute_sql` for reads, `apply_migration` for fixes
- **Local codebase** — routes, components, permission checks via grep/read
- **Local dev server** (`pnpm dev:web`) connected to Production Supabase — for live browser inspection
- **Playbook** — [Live Production UI/UX Inspection & Error Fix Playbook](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/7045122)
- **UX Quality Checks** — [UI/UX Quality Checks for Production Inspections](https://forgeashsworkspace-43851024.atlassian.net/wiki/spaces/~7120202e3ff93e37f842978897248dc9801679/pages/6848525)

---

## Safety Constraints

- All DB changes through controlled migration workflow (create → push → verify → archive → log → commit)
- Test accounts use dedicated credentials (not real user accounts)
- No destructive ops (DROP/DELETE/TRUNCATE) without explicit approval
- Network safety belt: POST/PUT/PATCH/DELETE blocked by default during inspection
- Fix Mode pauses for your approval
- Max 3 subagents per session
- One role at a time, fully — no batching across roles
