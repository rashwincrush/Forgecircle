# P3 02 — Avatar Test Environment Fix Results

**Date:** 2026-06-07
**Status:** COMPLETE

---

## Problem Statement

`Avatar.test.jsx` was failing with "Invalid hook call" / "Cannot read properties of null (reading 'useState')" errors. This was a known P2 baseline issue.

---

## Root Causes Found

### 1. Duplicate React copies (PRIMARY)
`@testing-library/react` was installed ONLY in the parent `node_modules` (`/node_modules/@testing-library/react`), NOT in the frontend's `node_modules` (`/frontend/node_modules/@testing-library/react`). When Jest ran tests in the frontend directory, the parent's `@testing-library/react` resolved `react-dom` from the parent's `node_modules`, while the Avatar component imported `react` from the frontend's `node_modules`. This caused two copies of React to be loaded, breaking hooks.

**Fix:** Installed `@testing-library/react@13.4.0` and `@testing-library/jest-dom@5.16.5` into the frontend's `devDependencies`.

### 2. Missing `window.matchMedia` in jsdom (SECONDARY)
`Avatar.jsx` called `window.matchMedia('(prefers-reduced-motion: reduce)').matches` without checking if `matchMedia` exists. In jsdom, `window.matchMedia` may not exist or may return `undefined`.

**Fix:** Changed line 34 in `Avatar.jsx` from:
```javascript
const prefersReducedMotion = typeof window !== 'undefined' && window.matchMedia('(prefers-reduced-motion: reduce)').matches;
```
to:
```javascript
const mql = typeof window !== 'undefined' && typeof window.matchMedia === 'function'
  ? window.matchMedia('(prefers-reduced-motion: reduce)')
  : null;
const prefersReducedMotion = mql ? mql.matches : false;
```

### 3. Broken `jest.mock` for `ui` utils (TERTIARY)
The test file's `jest.mock('../../../utils/ui', ...)` was not matching the component's import path (`../../utils/ui`), causing the real `ui.js` module to load. The real `ui.js` imports `logger` as a default import, but the test's `logger` mock lacked `__esModule: true` and `default`, which would have caused module evaluation errors.

**Fix:** Removed the `ui` mock entirely and used the real `ui.js` module (which works fine in the test environment). Fixed the `logger` mock to include `__esModule: true` and `default` for correctness.

### 4. Ambiguous `screen.getByRole('img')` queries
The Avatar component renders the outer container with `role="img"` AND an inner `<img>` element. `screen.getByRole('img')` found both, causing "multiple elements" errors.

**Fix:** Changed all `screen.getByRole('img')` calls to `container.querySelector('img')` to target only the actual `<img>` element.

---

## Changes Made

| File | Change |
|------|--------|
| `frontend/package.json` | Added `@testing-library/react` and `@testing-library/jest-dom` to `devDependencies`; added `jest.moduleNameMapper` for React resolution |
| `frontend/src/components/common/Avatar.jsx` | Added null-safe `matchMedia` check |
| `frontend/src/components/common/__tests__/Avatar.test.jsx` | Removed broken `ui` mock; fixed `logger` mock; fixed ambiguous img selectors |

---

## Verification

| Check | Result |
|-------|--------|
| Avatar test | **PASS** — 18/18 tests pass |
| Build | **PASS** — `npm run build` completes with warnings only |

---

## Next Step

Proceed to **P3.3 Monitoring and Error Tracking Prep**.
