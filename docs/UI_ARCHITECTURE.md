# ForgeCircle UI Architecture Contract

**Scope:** `apps/legacy` React/Vite frontend.  
**Last updated:** 2026-07-12 (FC-UI-03 UI Consistency Bridge).  
**Owner:** Frontend guild / FADOS V4.

This document records the controlled baseline established by FC-UI-03. It is not a redesign manifest; it exists to stop visual inconsistency from spreading while heavy modules are migrated one by one.

---

## 1. Canonical visual stack

| Layer | Technology | Source of truth | Rule |
|---|---|---|---|
| Brand tokens | CSS custom properties | `src/styles/brand-tokens.css` | All static colours, radii, shadows, typography, and z-layers must reference `--fc-*` tokens. |
| New/migrated components | Tailwind + shadcn wrappers + Radix | `src/components/ui/*` | Use shadcn wrappers where they exist. Do not add raw Radix imports if a wrapper is available. |
| Legacy MUI bridge | MUI v5 `createTheme` + `ThemeProvider` | `src/styles/muiForgeCircleTheme.js` | MUI components are styled by the bridge. No new MUI screens or component usage. |
| Legacy auth shell | `authV2.css` | `src/components/Auth/authV2.css` | Preserve-only. No new `auth-v2-*` classes. |
| Founder tooling | `founder-cockpit.css` | `src/components/Founder/founder-cockpit.css` | Scoped to `FounderCockpit.jsx` and `RoleplayBanner.jsx`; never imported globally. |

### Brand language to preserve
- Navy (`--fc-sidebar`, `#111B2E`) + teal (`--fc-primary`, `#0D9488`) identity.
- Inter font family.
- Rounded cards (`--fc-radius-card`, 16px) and buttons (`--fc-radius-button`, 10px).
- Clear hierarchy and premium institutional SaaS feel.

---

## 2. MUI bridge status

- **Location:** `apps/legacy/src/styles/muiForgeCircleTheme.js`
- **Activation:** `ThemeProvider` wraps the app root in `App.js`.
- **Primary palette:** teal `#0D9488`.
- **Covered components:** Button, Card, Paper, InputBase, OutlinedInput, Dialog, Drawer, Tooltip, Chip, TableCell, TableRow, PaginationItem, CssBaseline focus states.
- **Important note:** MUI theme requires concrete JS colour values. The literals in the bridge intentionally mirror `brand-tokens.css` and must stay synchronized. No other file should contain raw ForgeCircle brand hex values.

### What this bridge does NOT do
- It does not migrate Jobs, Events, Mentorship, or Profile off MUI.
- It does not change form behaviour, validation, or business logic.
- It does not add dark mode.

---

## 3. Layering contract

Canonical z-index source of truth is defined in `src/styles/brand-tokens.css`:

```css
--fc-layer-base: 0;
--fc-layer-sticky-header: 30;
--fc-layer-sidebar: 40;
--fc-layer-skip-link: 100;        /* above header/sidebar when focused */
--fc-layer-popover: 110;
--fc-layer-sidebar-flyout: 120;
--fc-layer-roleplay-banner: 130;
--fc-layer-drawer: 140;
--fc-layer-modal-overlay: 150;
--fc-layer-modal-content: 160;
--fc-layer-toast: 170;            /* notifications above modals */
```

### Where the contract is applied
- `src/components/Auth/authV2.css`: header, sidebar, collapsed tooltip/flyout, dev-role-switcher.
- `src/components/Founder/founder-cockpit.css`: roleplay banner, founder modal overlay.
- `src/index.css`: skip-link, toast-container.
- `src/components/Landing/LandingPage.js` and `HomePage.js`: skip-link z-index tokens.
- `src/styles/muiForgeCircleTheme.js`: MUI `zIndex` numbers mirror the contract for modals, drawers, tooltips, snackbars, and app bars.

### Collision rules
1. Skip link must sit above sticky header and sidebar when focused.
2. Modal overlay/content must sit above popovers, banners, sidebar flyouts, and drawers.
3. Toasts/notifications sit above modals so users can see alerts during modal workflows.

---

## 4. Migration rule

Until a future atomic work order explicitly migrates a module:

- **Do not** add new MUI screens or new MUI component usage.
- **Do not** add new `auth-v2-*` classes.
- **Do not** add new direct Radix usage where an approved shadcn wrapper exists.
- **Do not** add raw ForgeCircle brand hex values outside approved token/theme files.
- Static inline colours, spacing, radii, and shadows in touched components must use canonical utilities/tokens.
- Dynamic inline styles are allowed only when values are genuinely runtime-calculated (width, transforms, charts, positioning).

### Approved token/theme files
- `src/styles/brand-tokens.css`
- `src/styles/muiForgeCircleTheme.js`
- `tailwind.config.js` / `tailwind.config.ts`

---

## 5. Regression guard

### Script
- **Path:** `apps/legacy/scripts/ui-consistency-guard.js`
- **Command:** `pnpm lint:ui-contract` (from `apps/legacy`)

### What it checks
The guard inspects *added* lines in the current git diff under `src/` and fails if a changed line:
1. introduces a raw ForgeCircle brand hex value outside approved token/theme files; or
2. introduces a new `auth-v2-*` class in a `.js/.jsx/.ts/.tsx` file.

It ignores existing code and approved token/theme files, so it only blocks *new* inconsistency.

### Enforcement status
- Currently a standalone check.
- Recommended next step: add to the pre-commit/CI lint gate once the team agrees on the baseline.

---

## 6. Related work orders

- **FC-UI-04** — Shared Shell and Auth Surface Migration (sidebar/header/message-notification profile area + one auth surface at a time).
- Future atomic orders: Jobs, Events, Mentorship, Profile MUI migration.
