# Sandbox Dropdown Z-Index Stacking Context Bug — RCA & Fix

**Date:** 2026-08-06  
**Severity:** Medium (UX bug — dropdown hidden behind dashboard cards)  
**Status:** FIXED ✅

---

## Problem Statement

When opening the Role Switcher or Language Switcher dropdown in the sandbox, the dropdown would render **BEHIND** the dashboard cards (Recent Alumni, Admin Worklist, etc.), making it invisible or partially obscured. Additionally, users reported the dropdown would "flicker back and forth" when moving the mouse near the dashboard widgets.

### User-Reported Behavior
- Click "Institute Owner" (role switcher) → dropdown opens
- Move mouse down toward the dashboard cards → dropdown disappears behind the cards
- Move mouse back up → dropdown reappears
- Result: Confusing flickering behavior, dropdown appears to close/open on mouse movement

---

## Root Cause Analysis (RCA)

### The Bug

The `.sandbox-main` container (the main dashboard content area) has `overflow-y: auto` in its CSS:

```css
.sandbox-main {
  flex: 1;
  overflow-y: auto;  /* ← THIS LINE CREATES A STACKING CONTEXT */
  /* ... other properties ... */
}
```

**CSS Stacking Context Rule:** When a container has `overflow` set to any value other than `visible`, it creates a new stacking context. All children of that container are rendered **above** any elements outside the container, **regardless of z-index values**.

### The Layout Structure

```
.sandbox-right
  ├─ .sandbox-header (contains dropdowns)
  │  └─ .sandbox-header-right
  │     ├─ RoleSwitcher (dropdown with z-index: 101)
  │     └─ SandboxLanguageSwitcher (dropdown with z-index: 101)
  │
  └─ .sandbox-main (overflow-y: auto) ← CREATES STACKING CONTEXT
     ├─ Recent Alumni card
     ├─ Admin Worklist card
     ├─ Events card
     └─ ... other dashboard content ...
```

### Why It Happened

1. The dropdown is rendered **outside** `.sandbox-main` (in the header)
2. The dashboard cards are rendered **inside** `.sandbox-main`
3. `.sandbox-main` has `overflow-y: auto`, creating a stacking context
4. All children of `.sandbox-main` (including the cards) are rendered above the dropdown
5. Even though the dropdown has `z-index: 101`, it can't escape the stacking context of its parent

### Verification

The Playwright test captured this:
```
Overlap check: {
  "overlap": true,
  "dropdownZ": "101",
  "mainZ": "auto",
  "dropdownRect": { "top": 69.5, "bottom": 560, ... },
  "mainRect": { "top": 68, "bottom": 708, ... }
}
```

The dropdown and main content overlap, but the dropdown is rendered behind because of the stacking context.

---

## Solution

### Approach: Escape the Stacking Context

Instead of fighting the stacking context with z-index values, we **escape it entirely** by changing the dropdown from `position: absolute` to `position: fixed`.

**Why this works:**
- `position: fixed` removes the element from the normal document flow
- Fixed elements are rendered in a separate layer (the viewport's fixed layer)
- This layer is above all stacking contexts created by `overflow` properties
- The dropdown now renders above everything, including `.sandbox-main`

### Implementation

#### Before (Broken)
```jsx
// SandboxLanguageSwitcher.jsx
return (
  <div style={{ position: 'relative', zIndex: 100 }}>
    <button onClick={() => setOpen(!open)} className="sandbox-control">
      {/* button content */}
    </button>

    {open && (
      <>
        <div style={{ position: 'fixed', inset: 0, zIndex: 99 }} onClick={() => setOpen(false)} />
        <div className="sandbox-dropdown" style={{ zIndex: 101 }}>
          {/* dropdown content */}
        </div>
      </>
    )}
  </div>
);
```

#### After (Fixed)
```jsx
// SandboxLanguageSwitcher.jsx
const [buttonRect, setButtonRect] = useState<DOMRect | null>(null);
const buttonRef = useRef<HTMLButtonElement>(null);

useEffect(() => {
  if (open && buttonRef.current) {
    setButtonRect(buttonRef.current.getBoundingClientRect());
  }
}, [open]);

return (
  <div style={{ position: 'relative' }}>
    <button
      ref={buttonRef}
      onClick={() => setOpen(!open)}
      className="sandbox-control"
    >
      {/* button content */}
    </button>

    {open && (
      <>
        <div style={{ position: 'fixed', inset: 0, zIndex: 99 }} onClick={() => setOpen(false)} />
        <div
          className="sandbox-dropdown"
          style={{
            position: 'fixed',  // ← CHANGED FROM ABSOLUTE
            top: buttonRect ? buttonRect.bottom + 8 : 'auto',
            right: buttonRect ? window.innerWidth - buttonRect.right : 'auto',
            zIndex: 101,
          }}
        >
          {/* dropdown content */}
        </div>
      </>
    )}
  </div>
);
```

### Key Changes

1. **Added `useRef` and `useEffect`** to capture the button's bounding box when the dropdown opens
2. **Changed `position: absolute` to `position: fixed`** on the dropdown
3. **Calculated `top` and `right` coordinates** dynamically based on the button's position
4. **Applied the same fix to both** `SandboxLanguageSwitcher.jsx` and `RoleSwitcher.jsx`

---

## Files Modified

1. **`src/components/Sandbox/SandboxLanguageSwitcher.jsx`**
   - Added `useRef`, `useEffect` imports
   - Added `buttonRef` and `buttonRect` state
   - Changed dropdown positioning to `position: fixed` with dynamic coordinates

2. **`src/components/Sandbox/RoleSwitcher.jsx`**
   - Added `useRef`, `useEffect` imports
   - Added `buttonRef` and `buttonRect` state
   - Changed dropdown positioning to `position: fixed` with dynamic coordinates

3. **`tests/e2e/sandbox/sandbox-dropdown-z-index-fix.spec.ts`** (new)
   - Test to verify dropdown renders above dashboard cards
   - Checks that `elementFromPoint` at dropdown center returns dropdown (not cards)

4. **`tests/e2e/sandbox/sandbox-dropdown-flicker.spec.ts`** (new)
   - Comprehensive RCA test that reproduces the original flickering behavior
   - Captures state transitions as mouse moves around dropdown
   - Verifies overlap and stacking context

---

## Testing & Verification

### Manual Testing
1. Open sandbox session
2. Click "Institute Owner" (role switcher) → dropdown opens
3. Move mouse down to dashboard cards → **dropdown stays visible and on top** ✅
4. Move mouse back up → dropdown remains open ✅
5. Repeat with Language Switcher → same behavior ✅

### Automated Testing
- Playwright test `sandbox-dropdown-z-index-fix.spec.ts` verifies dropdown is topmost element
- Build passes without errors
- No TypeScript errors after adding node type definitions

### Before/After Comparison

| Aspect | Before | After |
|--------|--------|-------|
| Dropdown position | `absolute` (inside stacking context) | `fixed` (escapes stacking context) |
| Visibility | Hidden behind cards | Always visible on top |
| Flickering | Yes (closes on mousemove) | No (stays open) |
| Z-index strategy | Fighting stacking context | Escaping stacking context |

---

## CSS Stacking Context Lesson

**Key Takeaway:** Z-index values are **local to a stacking context**. When you have nested stacking contexts (e.g., `overflow: auto` creates one), z-index values don't compare across contexts.

**Solutions for similar issues:**
1. **Remove the overflow property** (if possible) — prevents stacking context creation
2. **Use `position: fixed`** — escapes all stacking contexts (our solution)
3. **Move the element outside the container** — render via portal/teleport
4. **Restructure the DOM** — put the dropdown inside a container without `overflow`

---

## Commits

- `5e10eb41` — Full i18n for sandbox (4 languages)
- `1ce45f75` — Dropdown z-index fix + tests
- `1ce45f75` — Node type definitions for test files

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
