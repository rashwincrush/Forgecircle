# Theme Archive V1 — Pre-Floating-Template

**Archived:** 2025-07-13
**Reason:** Replacing hardcoded teal/navy theme with dynamic floating template (Plus Jakarta Sans, floating sidebar, user-selectable accent + light/night mode)

## Archived Files

| Original File | Archive Copy | Description |
|---|---|---|
| `styles/brand-tokens.css` | `brand-tokens.v1.css` | Hardcoded --fc-* variables (teal #0d9488, navy #111b2e, Inter font) |
| `index.css` | `index.v1.css` | Inter font import + shadcn token mappings |
| `App.css` | `App.v1.css` | Ocean color aliases (--ocean-* → --fc-*) |
| `components/Auth/authV2.css` | `authV2.v1.css` | 2000+ lines of app-v2-sidebar classes |
| `components/Directory/ThemePicker.jsx` | `ThemePicker.v1.jsx` | Dev/preview theme picker (being replaced by ThemePickerWidget) |
| `tailwind.config.js` | `tailwind.config.v1.js` | Ocean color scale + Inter font family |
| `components/Layout/Navigation.js` | `Navigation.v1.js` | Flat sidebar (no floating, no radius) |
| `components/Layout/CollapsedSidebarNav.jsx` | `CollapsedSidebarNav.v1.jsx` | Collapsed icon rail for old sidebar |

## What Changed

- Font: Inter → Plus Jakarta Sans
- Sidebar: Flat navy #111b2e → Floating light #f8fafc (with night mode #0f172a)
- Primary color: Hardcoded teal #0d9488 → User-selectable accent (Pure Black / Linear Blue / Corporate Navy)
- Theme system: Static CSS variables → Dynamic CSS variables driven by useTheme hook
- Shape: No radius → Floating 24px radius
