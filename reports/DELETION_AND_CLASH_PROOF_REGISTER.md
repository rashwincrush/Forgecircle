# Deletion and Clash Proof Register — ForgeCircle Legacy UI

**Stage:** Option E — Forensic Verification Gate (read-only)
**Mode:** FADOS Discovery Mode. No files were edited, deleted, or moved.
**Branch:** `agent/PROJ-FORGECIRCLE/FC-UI-RECOVERY`
**Date:** 2026-07-12
**Scope:** `apps/legacy/src` — CSS systems, shadcn/ui components, MUI, Tailwind, inline styles, token cascade

---

## 1. Purpose

This register converts "probable technical debt" findings into a **safe migration register**.
Every candidate file or style conflict is proven against six checks before any action is assigned.

| Check | Required evidence | Status of this pass |
|-------|-------------------|---------------------|
| Reachability | Static imports, barrel exports, lazy/dynamic imports, route refs, Storybook/tests | DONE (source-level) |
| Build inclusion | Whether it enters the production dependency graph | DONE (build CSS/JS inspected) |
| Runtime usage | Which role, route, viewport, UI state loads it | PARTIAL (static trace; no live computed-style capture this pass) |
| Visual impact | Screenshot + computed-style/cascade evidence | PARTIAL (screenshots exist in `apps/reports/tmp/discovery/screenshots/`; model could not render images — see §9) |
| Replacement | Exact canonical component/token that replaces it | ASSIGNED per row |
| Safe action | Keep / Migrate / Quarantine / Delete | ASSIGNED per row |

**Deletion is allowed only when ALL five conditions are true:**
```
No static or dynamic import
No reachable route or feature-flag path
No test/Storybook dependency
No production bundle reference
No runtime usage in tested role flows
```

---

## 2. Style Systems Inventory (Proven)

| # | System | Location | Lines | Loaded how | In prod bundle? | Evidence |
|---|--------|----------|-------|------------|-----------------|----------|
| 1 | **brand-tokens.css** (LOCKED v2) | `src/styles/brand-tokens.css` | 310 | Global via `App.js:7` | YES | `--fc-*` source of truth; present in `build/assets/index-CGjU6E2E.css` |
| 2 | **index.css** (shadcn semantic bridge) | `src/index.css` | 852 | Entry via `index.jsx:3` | YES | shadcn tokens (`--primary`, `--background`…) wired to `--fc-*`; `.dark` variant |
| 3 | **App.css** (ocean aliases + utilities) | `src/App.css` | 221 | Global via `App.js:6` | YES | `--ocean-*` aliases → `--fc-*`; `.glass-card`; `bg-ocean-*` utilities |
| 4 | **authV2.css** | `src/components/Auth/authV2.css` | 1979 | 5 Auth components (Login, ForgotPassword, EnhancedRegister, ApprovalPendingScreen, RejectionPage) | YES | Scoped `.auth-v2-*` / `.dashboard-v2-*`; consumes `--fc-*` with fallbacks |
| 5 | **founder-cockpit.css** | `src/components/Founder/founder-cockpit.css` | 1059 | Global via `App.js:8` | YES | Scoped `.roleplay-*` / `.fc-cockpit-*`; one `body:has()` selector |
| 6 | **LoadingSpinner.css** | `src/components/common/LoadingSpinner.css` | 12 | `LoadingSpinner.js:3` | YES | Scoped to spinner |
| 7 | **EventCalendarOverrides.css** | `src/components/Events/EventCalendarOverrides.css` | 24 | `EventCalendar.js:12` | YES (chunked) | Scoped calendar overrides |
| 8 | **EventFeedbackDashboard.css** | `src/components/Events/EventFeedbackDashboard.css` | 48 | **NOT IMPORTED ANYWHERE** | **NO** | Orphan — component `EventFeedbackDashboard.js` is live but does NOT import this CSS |
| 9 | **stories CSS** (page/button/header) | `src/stories/*.css` | 130 | Storybook stories only | NO (dev-only) | `Page.tsx`, `Button.tsx`, `Header.tsx` |
| 10 | **MUI** (`@mui/material` + icons + x-date-pickers) | 36 source files | — | Direct imports per component | YES (main bundle 4.8 MB) | **No `createTheme` / `ThemeProvider` anywhere** → default blue palette |
| 11 | **shadcn/ui wrappers** | `src/components/ui/*.jsx` | 28 files | 7 imported; 21 not imported | 7 YES / 21 NO | See §3 |
| 12 | **Tailwind** (v3.4.17) | `tailwind.config.js` | — | PostCSS build | YES | Token bridge: utilities → `var(--*)` → `--fc-*` |
| 13 | **Inline styles** | 99 files, 550 `style={{}}` | — | Per component | YES | Mix of static + dynamic (dynamic values are legitimate) |
| 14 | **Headless UI** (`@headlessui/react`) | `UserDetailDrawer.jsx` + others | — | Direct imports | YES | `Dialog`, `Dialog.Panel` used for custom drawer |

---

## 3. shadcn/ui Component Reachability Register

**Method:** grep for `from '.../ui/<component>'` across all `.jsx/.js/.tsx/.ts`; broader reference scan; lazy/dynamic import scan; test + Storybook scan; build-bundle inspection.

| Component | Static import? | Lazy/dynamic? | Test ref? | Storybook? | In bundle? | Verdict | Replacement / Note |
|-----------|---------------|---------------|-----------|------------|------------|---------|--------------------|
| `button.jsx` | YES (4 placement pages + Onboarding) | no | no | no | YES | **KEEP** | Canonical button — used in placement + onboarding |
| `card.jsx` | YES (4 placement pages) | no | no | no | YES | **KEEP** | Canonical card — placement module |
| `Breadcrumbs.jsx` | YES (PlanUpgrade, Pricing, AdminNews, NewsPage) | no | YES (mocked in AdminMessagingPage.test) | no | YES | **KEEP** | Canonical breadcrumbs |
| `badge.jsx` | YES (StatusBadge) | no | no | no | YES | **KEEP** | Canonical badge |
| `skeleton.jsx` | YES (7 files: News, Messaging, Groups) | no | YES (mocked in AdminMessagingPage.test) | no | YES | **KEEP** | Canonical skeleton |
| `TiptapEditor.jsx` | YES (3 files: AdminNews, GroupAnnouncements, NewsDetail) | no | no | no | YES | **KEEP** | Canonical rich-text editor |
| `ShimmerImage.jsx` | YES (NewsWidget, NewsDetail, NewsPage) | no | no | no | YES | **KEEP** | Canonical image placeholder |
| `Drawer.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | Custom accessible drawer (portal + focus trap). Not used by FC-UI-02 shell. Re-evaluate when shell drawers migrate. |
| `MaskedToken.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | Utility; 0 refs outside ui/. Keep as library inventory until token-display feature lands. |
| `accordion.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | Radix wrapper unused; `accordion-down/up` keyframes defined in tailwind config. Library inventory. |
| `alert.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 69 "alert" refs are `alert()` calls + MUI `<Alert>`, not this file. Library inventory. |
| `avatar.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 111 "avatar" refs are MUI `<Avatar>` + custom avatars, not this file. Library inventory. |
| `checkbox.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 50 "checkbox" refs are native `<input type=checkbox>` + MUI. Library inventory. |
| `dialog.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | App uses Headless UI `Dialog` + MUI `Dialog`, NOT this Radix wrapper. Do NOT delete — reconcile first (see §6). |
| `dropdown-menu.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 0 refs. Library inventory. |
| `form.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 281 "form" refs are `<form>` elements, not this file. Library inventory. |
| `input.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 170 "input" refs are native `<input>` + MUI. Library inventory. |
| `label.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 320 "label" refs are native `<label>` + MUI. Library inventory. |
| `popover.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | Shell uses `@radix-ui/react-popover` DIRECTLY (CollapsedSidebarNav.jsx:25), bypassing this wrapper. Reconcile (see §6). |
| `progress.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 32 "progress" refs are MUI `CircularProgress`/`LinearProgress`. Library inventory. |
| `scroll-area.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 0 refs. Library inventory. |
| `select.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 297 "select" refs are native `<select>` + MUI `<Select>`. Library inventory. |
| `separator.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 2 refs are incidental. Library inventory. |
| `switch.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 50 "switch" refs are MUI `<Switch>`. Library inventory. |
| `table.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 155 "table" refs are native `<table>` + MUI `<Table>`. Library inventory. |
| `tabs.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 24 "tabs" refs are MUI `<Tabs>`. Library inventory. |
| `textarea.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | 82 "textarea" refs are native + MUI. Library inventory. |
| `tooltip.jsx` | NO | NO | NO | NO | NO | **QUARANTINE** | Shell uses `@radix-ui/react-tooltip` DIRECTLY (CollapsedSidebarNav.jsx:26), bypassing this wrapper. Reconcile (see §6). |

**Verdict summary:** 7 KEEP · 21 QUARANTINE · 0 DELETE

> **Why zero deletes:** Every unused shadcn wrapper is library inventory with no runtime harm. "Zero imports" proves they are not load-bearing, but it does NOT prove they are harmful. Deletion would remove future migration scaffolding for no safety gain. They are quarantined (flagged as not-yet-adopted) and revisited per-module during migration.

---

## 4. Clash Evidence Register

| Clash ID | Claim | Evidence found | Real clash? | Severity | Safe action |
|----------|-------|----------------|-------------|----------|-------------|
| C1 | "Duplicate `.glass-card`" | Two definitions: `App.css:70` (loaded) + `EventFeedbackDashboard.css:2` (orphan, NOT loaded, NOT in bundle) | **NO runtime clash** — orphan is dead. File-level duplicate only. | P3 | DELETE orphan `EventFeedbackDashboard.css` (meets all 5 deletion conditions) |
| C2 | "Conflicting root tokens" | `--fc-*` (brand-tokens.css) → `--primary/--background` (index.css) → `--ocean-*` (App.css) all WIRED to `--fc-*`. No conflicting values. | **NO clash** — three-level alias chain, all resolve to `--fc-*`. | P4 | KEEP. Lock `brand-tokens.css` as canonical (already done). Deprecate `--ocean-*` aliases gradually. |
| C3 | "Import order causes cascade collision" | `App.js` loads App.css (L6) → brand-tokens.css (L7) → founder-cockpit.css (L8). App.css `--ocean-*` refs `--fc-*` via `var()` (lazy resolution). | **NO clash** — CSS custom properties resolve at use-time, not definition-time. Order is safe. | P4 | KEEP. No reordering needed. |
| C4 | "MUI is clashing" | MUI in 36 files, 512 `sx={{}}`, 1000+ component instances. **Zero `createTheme`/`ThemeProvider`** → MUI renders with DEFAULT blue palette (`#1976d2`), not ForgeCircle teal. | **YES — real visual clash.** MUI screens (Jobs, Mentorship, Events, Profile, Registration) render unbranded blue alongside teal/amber brand surfaces. | **P1** | MIGRATE: either (a) add an MUI `createTheme` wired to `--fc-*` as an interim bridge, or (b) replace MUI components module-by-module with shadcn/Tailwind. Do NOT rip out MUI without replacement. |
| C5 | "authV2.css is a clashing parallel system" | authV2.css is 1979 lines, scoped to `.auth-v2-*`/`.dashboard-v2-*`, consumes `--fc-*` with fallbacks. No generic element selectors. | **PARTIAL** — scoped (low leak risk) and token-aware, BUT defines a parallel component vocabulary (`.auth-v2-btn-primary`, `.auth-v2-input`) instead of using shadcn/Tailwind. | P2 | MIGRATE (first target): replace auth-v2 component classes with shadcn/Tailwind equivalents one auth surface at a time. Do NOT delete authV2.css until each surface is migrated + visually verified. |
| C6 | "founder-cockpit.css leaks globally" | Loaded globally in App.js:8. All selectors scoped to `.roleplay-*`/`.fc-cockpit-*` except one `body:has(.roleplay-banner)` selector. | **LOW** — scoped; the `body:has()` selector only activates when roleplay banner is present. | P3 | MIGRATE: move import from global `App.js` into `FounderCockpit` component + `RoleplayBanner` component (code-split the CSS). Low risk. |
| C7 | "Every inline style should become Tailwind" | 550 `style={{}}` across 99 files. Many are dynamic (calculated widths, transforms, chart positions, runtime colors). | **FALSE claim** — dynamic inline styles are legitimate and should NOT be force-converted. | P4 | KEEP dynamic inline styles. Convert only STATIC inline styles (hardcoded colors, fixed spacing) to Tailwind/tokens during per-module migration. |
| C8 | "Every Tailwind colour is a token violation" | Tailwind config wires colors to `var(--*)` → `--fc-*`. Some utilities use raw hex fallbacks in `var(--ocean-300, #99F6E4)` for shades with no `--fc-*` equivalent. | **PARTIAL** — semantic colors need approved exceptions for shades not in the token system (ocean-300, ocean-400, ocean-800, ocean-950). | P3 | APPROVE EXCEPTIONS for the 4 ocean shades with no fc-* equivalent. Document them. Do not treat as violations. |
| C9 | "shadcn/Radix primitives described as working but report calls them unused" | CONTRADICTION RECONCILED: The **Radix primitives** (`@radix-ui/react-popover`, `@radix-ui/react-tooltip`) ARE used directly by `CollapsedSidebarNav.jsx` (FC-UI-02 shell). The **shadcn wrappers** (`ui/popover.jsx`, `ui/tooltip.jsx`) are NOT used. Both statements are true — they describe different layers. | **RESOLVED** — not a clash, a layering distinction. | P4 | DOCUMENT: decide canonical pattern — either use shadcn wrappers OR use Radix directly, not both. Recommend: adopt shadcn wrappers as the canonical layer (they add a11y + className normalization). |

---

## 5. Token Cascade Truth (Proven)

The token architecture is **already consolidated** (FC-UI-01). The chain:

```
Tailwind utility (e.g., bg-primary, text-ocean-500)
   │
   ▼
CSS variable (var(--primary), var(--ocean-500))
   │  defined in: index.css :root  /  App.css :root
   ▼
Brand token (var(--fc-primary) = #0D9488)
   │  defined in: brand-tokens.css :root  [LOCKED v2]
   ▼
Hex value
```

**There is no conflicting root token.** The `--ocean-*` aliases and shadcn `--primary/--background` tokens are indirection layers, all resolving to `--fc-*`.

**The one real exception:** MUI does NOT participate in this chain. With no `createTheme`, MUI components use MUI's default theme palette. This is the single largest proven visual inconsistency.

---

## 6. Canonical Component Decision (Required before Fix Mode)

The codebase currently uses THREE dialog/drawer implementations and TWO popover/tooltip approaches:

| Primitive | Implementation A | Implementation B | Implementation C | Canonical pick |
|-----------|-----------------|-----------------|-----------------|----------------|
| Dialog/Modal | MUI `<Dialog>` (35 uses) | Headless UI `<Dialog>` (UserDetailDrawer) | shadcn `ui/dialog.jsx` (0 uses) | **DECIDE** |
| Drawer | shadcn `ui/Drawer.jsx` (0 uses) | Custom `UserDetailDrawer` (Headless UI) | — | **DECIDE** |
| Popover | Radix direct (`CollapsedSidebarNav`) | shadcn `ui/popover.jsx` (0 uses) | — | **DECIDE** |
| Tooltip | Radix direct (`CollapsedSidebarNav`) | shadcn `ui/tooltip.jsx` (0 uses) | MUI `<Tooltip>` (30 uses) | **DECIDE** |
| Button | shadcn `ui/button.jsx` (placement) | MUI `<Button>` (155 uses) | `fc-btn-primary` CSS class | **DECIDE** |
| Card | shadcn `ui/card.jsx` (placement) | MUI `<Card>` (85 uses) | `.glass-card` / `.fc-card` CSS | **DECIDE** |
| Select | MUI `<Select>` (27 uses) | shadcn `ui/select.jsx` (0 uses) | native `<select>` | **DECIDE** |
| Table | MUI `<Table>` (12 uses) | shadcn `ui/table.jsx` (0 uses) | native `<table>` | **DECIDE** |

**This decision must be made by Ashwin before Fix Mode.** The recommendation from evidence:

> **Retain shadcn/Radix selectively as the canonical primitive layer** for new + migrated surfaces. MUI stays in place for unmigrated modules (with an interim `createTheme` bridge to `--fc-*`) until each module is migrated. Do NOT run parallel deletions.

---

## 7. Deletion-Approved Candidates (Meet ALL 5 Conditions)

| Candidate | Static import | Dynamic import | Route/flag path | Test/Storybook | Bundle ref | Runtime usage | **Verdict** |
|-----------|--------------|----------------|-----------------|----------------|------------|---------------|-------------|
| `src/components/Events/EventFeedbackDashboard.css` | NONE | NONE | NONE | NONE | NONE (0 in build CSS) | NONE (component lives but does NOT import this CSS) | **DELETE** |

**Only 1 file qualifies for immediate deletion.** All other candidates fail at least one condition.

---

## 8. Quarantine List (Unused but NOT Safe to Delete)

These 21 shadcn wrappers + 1 Drawer are unused but retained as library inventory. They are flagged `QUARANTINE` = "not-yet-adopted, revisit during per-module migration."

```
src/components/ui/Drawer.jsx
src/components/ui/MaskedToken.jsx
src/components/ui/accordion.jsx
src/components/ui/alert.jsx
src/components/ui/avatar.jsx
src/components/ui/checkbox.jsx
src/components/ui/dialog.jsx
src/components/ui/dropdown-menu.jsx
src/components/ui/form.jsx
src/components/ui/input.jsx
src/components/ui/label.jsx
src/components/ui/popover.jsx
src/components/ui/progress.jsx
src/components/ui/scroll-area.jsx
src/components/ui/select.jsx
src/components/ui/separator.jsx
src/components/ui/switch.jsx
src/components/ui/table.jsx
src/components/ui/tabs.jsx
src/components/ui/textarea.jsx
src/components/ui/tooltip.jsx
```

**Reason retained:** Unused components are not automatically harmful. They may be intentional library inventory for the migration path. Deletion gains nothing and removes scaffolding.

---

## 9. Evidence Gaps (What This Pass Could NOT Verify)

| Gap | Why | What's needed |
|-----|-----|---------------|
| Live computed-style capture | No browser automation run this pass | Run Playwright with `getComputedStyle()` on MUI vs shadcn vs authV2 surfaces to capture exact rendered colors per role/route |
| Screenshot visual review | Model cannot render images | Ashwin (human) should review screenshots in `apps/reports/tmp/discovery/screenshots/` — particularly MUI-heavy pages (Jobs, Mentorship, Events) vs auth/dashboard pages |
| Storybook build inclusion | Storybook config not inspected | Verify whether stories CSS + V2*.stories.jsx ship in any production Storybook build |
| Feature-flag-gated routes | Not all feature-flag paths traced | Confirm no feature flag enables any quarantined component at runtime |

---

## 10. Recommended Implementation Order (For Fix Mode — NOT executed this pass)

Per the Option E sequence, with evidence-based adjustments:

1. **Lock `brand-tokens.css`** as canonical token source. *(Already done — FC-UI-01. Confirm lock.)*
2. **Canonical component decision** (§6) — Ashwin must pick: retain shadcn/Radix selectively OR choose custom primitives. Not both by accident.
3. **MUI interim bridge** — add `createTheme` wired to `--fc-*` so MUI screens stop rendering default blue. *(Highest visual-impact P1 fix.)*
4. **Delete the 1 approved orphan** — `EventFeedbackDashboard.css`. *(Trivial, safe.)*
5. **Quarantine, don't rip:** authV2.css, founder-cockpit.css, MUI — by usage area.
6. **Fix verified global cascade issues** — `.glass-card` hardcoded teal (C1 orphan already resolved); `body:has()` selector in founder-cockpit.css (C6).
7. **Migrate shared shell** — sidebar, header, drawers, messages, notifications. *(Shell already uses Radix directly — adopt shadcn wrappers as canonical here.)*
8. **Migrate authV2.css surfaces first** — Login, ForgotPassword, Register, ApprovalPending, Rejection. *(Most visible shared surface; authV2.css is scoped + token-aware = lowest-risk migration.)*
9. **Migrate one template + one role flow at a time** — Jobs (MUI), then Mentorship (MUI), then Events (MUI).
10. **Delete only after replacement + visual-regression proof.**

---

## 11. ClaimSafety Checkpoint

```
Status:         PROVEN (static analysis) + PARTIAL (runtime visual)
Allowed claim:  The token system is consolidated to --fc-* with no conflicting root
                tokens. 7 shadcn components are load-bearing. 21 are unused but not
                harmful. 1 CSS file (EventFeedbackDashboard.css) is a proven orphan
                safe to delete. MUI renders with its default palette (no createTheme)
                across 36 files — a proven visual clash. authV2.css is scoped and
                token-aware, not a global cascade polluter.
Forbidden claim: "authV2.css is safe to delete" (it is load-bearing on 5 auth pages).
                "MUI can be removed" (36 files, 1000+ instances — must be replaced first).
                "All inline styles are violations" (dynamic values are legitimate).
                "The register is visually verified" (computed-style capture not run).
                "Quarantined shadcn components are harmful" (no evidence of harm).
Next action:    (1) Ashwin makes the canonical component decision (§6).
                (2) Run Playwright computed-style capture to close the visual-evidence gap.
                (3) Human review of discovery screenshots for MUI vs brand clash.
                (4) Then enter Fix Mode with the implementation order in §10.
Gate tag:       STAGE-SAFE (discovery + verification complete; visual gap documented)
```

---

## 12. Handoff Packet

```
FADOS Handoff Packet — Option E Forensic Verification Gate
Date: 2026-07-12
Scope: apps/legacy/src — CSS, shadcn, MUI, Tailwind, tokens, inline styles
Evidence sources scanned:
  - Source: all .css files, all ui/*.jsx, App.js, index.jsx, tailwind.config.js, package.json
  - Build: build/assets/*.css, build/assets/*.js (bundle inclusion)
  - Tests: src/pages/__tests__/*.test.jsx
  - Discovery: reports/FORGE-CIRCLE-UI-*.md, apps/reports/tmp/discovery/screenshots/
  - Git: branch agent/PROJ-FORGECIRCLE/FC-UI-RECOVERY (commits FC-UI-01/02/04)
Findings summary:
  P1: MUI default-palette clash (36 files, no createTheme) — C4
  P2: authV2.css parallel component vocabulary (scoped, token-aware) — C5
  P3: founder-cockpit.css global load (scoped, low risk) — C6; ocean shade exceptions — C8
  P3: EventFeedbackDashboard.css orphan — C1 (DELETE-approved)
  P4: token aliases consistent (no clash) — C2/C3; inline-style claim false — C7; layering reconciled — C9
Evidence classification: 9 PROVEN clashes/claims · 0 ASSUMED · 0 CONTRADICTED (prior contradiction resolved)
Open contradictions: NONE (shadcn-vs-Radix "working vs unused" reconciled in C9)
Recommended next skill: /fados-hardening-plan (after Ashwin's canonical component decision)
Gate tag: STAGE-SAFE
```
