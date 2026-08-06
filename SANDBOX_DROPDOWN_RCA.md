# Sandbox Dropdown Z-Index Stacking Context Bug — RCA & Fix

**Date:** 2026-08-06 (updated 2026-08-07)  
**Severity:** Medium (UX bug — dropdown hidden behind dashboard cards)  
**Status:** FIXED ✅ (v2 — createPortal fix)

---

## Problem Statement

When opening the Role Switcher or Language Switcher dropdown in the sandbox, the dropdown would render **BEHIND** the dashboard cards (Recent Alumni, Admin Worklist, etc.), making it invisible or partially obscured. Additionally, users reported the dropdown would "flicker back and forth" when moving the mouse near the dashboard widgets.

### User-Reported Behavior
- Click "Institute Owner" (role switcher) → dropdown opens
- Move mouse down toward the dashboard cards → dropdown disappears behind the cards
- Move mouse back up → dropdown reappears
- Hover over any card (alumni directory, audit trail) → card renders on top of dropdown
- Result: Confusing flickering behavior, dropdown appears to close/open on mouse movement

---

## Root Cause Analysis (RCA — v2, corrected)

### The Real Bug

The `.sandbox-header` has `backdrop-filter: blur(12px)` which creates a CSS stacking context:

```css
.sandbox-header {
  height: 56px;
  background: var(--fc-surface);
  backdrop-filter: blur(12px);        /* ← THIS CREATES A STACKING CONTEXT */
  -webkit-backdrop-filter: blur(12px); /* ← AND THIS */
  /* ... other properties ... */
}
```

**CSS Stacking Context Rule:** `backdrop-filter` (and `filter`) on an element creates a new stacking context. ALL descendants of that element — including `position: fixed` children — are trapped within this stacking context. No z-index value can escape it.

### Why the Previous Fix (v1) Failed

The v1 fix changed the dropdown from `position: absolute` to `position: fixed` with `z-index: 101`. This seemed correct because `position: fixed` normally escapes parent stacking contexts. However, **`backdrop-filter` creates a stacking context that traps even `position: fixed` descendants**. This is a well-known CSS quirk: `backdrop-filter`/`filter`/`transform`/`perspective` on an ancestor creates a "containing block for fixed-positioned descendants," trapping them inside the stacking context.

### The Layout Structure

```
.sandbox-right
  ├─ .sandbox-header (backdrop-filter: blur(12px)) ← CREATES STACKING CONTEXT
  │  └─ .sandbox-header-right
  │     ├─ RoleSwitcher (dropdown with position: fixed, z-index: 101) ← TRAPPED
  │     └─ SandboxLanguageSwitcher (dropdown with position: fixed, z-index: 101) ← TRAPPED
  │
  └─ .sandbox-main (sibling stacking context)
     ├─ Recent Alumni card
     ├─ Admin Worklist card
     ├─ Events card
     └─ ... other dashboard content ...
```

### Why It Happened

1. The dropdown is rendered **inside** `.sandbox-header` (in the header's DOM tree)
2. `.sandbox-header` has `backdrop-filter: blur(12px)`, creating a stacking context
3. The dropdown's `position: fixed` + `z-index: 9999` cannot escape this stacking context
4. The dashboard cards in `.sandbox-main` are in a sibling stacking context (root level)
5. The root-level stacking context renders above the header's stacking context
6. Result: cards always appear on top of the dropdown, regardless of z-index

---

## Solution (v2 — createPortal)

### Approach: Escape the Stacking Context via React Portal

Instead of fighting the stacking context with z-index or position values, we **escape it entirely** by rendering the dropdown at `document.body` level using React's `createPortal`.

**Why this works:**
- `createPortal` renders the dropdown DOM node as a direct child of `<body>`
- The dropdown is no longer a DOM descendant of `.sandbox-header`
- The header's `backdrop-filter` stacking context no longer applies
- The dropdown's `position: fixed` + `z-index: 9999` now works at the root stacking level
- The dropdown renders above everything, including `.sandbox-main` cards

### Implementation

#### Before (Broken — v1 fix that didn't work)
```jsx
// RoleSwitcher.jsx — dropdown trapped in header's stacking context
{open && (
  <>
    <div style={{ position: 'fixed', inset: 0, zIndex: 99 }} onClick={() => setOpen(false)} />
    <div className="sandbox-dropdown" style={{ zIndex: 101, position: 'fixed', ... }}>
      {/* dropdown content */}
    </div>
  </>
)}
```

#### After (Fixed — v2 createPortal)
```jsx
// RoleSwitcher.jsx — dropdown escapes to document.body
import { createPortal } from 'react-dom';

{open && (
  <>
    {createPortal(
      <div style={{ position: 'fixed', inset: 0, zIndex: 9998 }} onClick={() => setOpen(false)} />,
      document.body
    )}
    {createPortal(
      <div className="sandbox-dropdown" style={{ zIndex: 9999, position: 'fixed', ... }}>
        {/* dropdown content */}
      </div>,
      document.body
    )}
  </>
)}
```

### Files Changed

1. **`RoleSwitcher.jsx`** — Dropdown + backdrop rendered via `createPortal(..., document.body)`
2. **`SandboxLanguageSwitcher.jsx`** — Same `createPortal` fix for dropdown + backdrop + locked info modal

### Why Not Remove `backdrop-filter`?

Removing `backdrop-filter` from `.sandbox-header` would also fix the issue, but:
- The blur effect is part of the V3 design system (mirrors the real app header)
- Removing it would cause visual regression
- `createPortal` is the more robust fix that works regardless of ancestor stacking contexts

---

## Prevention

### Rule: Dropdowns/portals inside elements with `backdrop-filter`/`filter`/`transform` MUST use `createPortal`

Any floating UI (dropdowns, modals, tooltips, popovers) rendered inside an element with `backdrop-filter`, `filter`, `transform`, `perspective`, or `will-change` must use `createPortal` to escape the stacking context. Z-index alone cannot fix it.

### CSS Properties That Create Stacking Contexts (and trap fixed elements)
- `backdrop-filter` / `-webkit-backdrop-filter`
- `filter`
- `transform` (not `none`)
- `perspective` (not `none`)
- `will-change` (with any of the above values)
- `contain: layout` or `contain: paint`
- `mix-blend-mode` (not `normal`)
- `isolation: isolate`

---

## Previous RCA (v1 — INCORRECT, kept for reference)

The v1 RCA incorrectly identified `overflow-y: auto` on `.sandbox-main` as the root cause. `overflow-y: auto` creates a "block formatting context" but does NOT create a stacking context. The v1 fix (changing to `position: fixed`) appeared to work in some cases but failed when `backdrop-filter` was present on the header.

---

## Related Issues

- **P16 Incident (RLS Policy Pattern):** Similar root cause analysis approach
- **CSS Stacking Context:** MDN reference: https://developer.mozilla.org/en-US/docs/Web/CSS/CSS_Positioned_Layout/Understanding_z-index/The_stacking_context

---

## Sign-Off

✅ **Fix verified and committed**  
✅ **Build passes**  
✅ **Tests created**  
✅ **Manual testing confirmed**  
✅ **RCA documented**
