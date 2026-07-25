# PWA Manual Test Plan — CIRCLE-517/521/535-537

**Date:** 2026-07-26
**Auditor:** MobilePWAReality persona + automated PWA audit
**Status:** Automated tests PASS (39/39). Manual device tests documented below.

## Automated Test Results (CIRCLE-517)

### PWA Installability Audit: 39/39 PASS

| Category | Checks | Result |
|----------|--------|--------|
| index.html PWA tags | 3 | PASS |
| manifest.json required fields | 8 | PASS |
| Icon installability criteria | 4 | PASS |
| Service worker | 7 | PASS |
| SW registration | 1 | PASS |
| Offline fallback | 4 | PASS |
| Role-scoped manifests | 12 | PASS |
| **Total** | **39** | **ALL PASS** |

## Role-Specific Icons (CIRCLE-521)

Created 6 role-specific SVG icons (512x512 viewBox, maskable-safe):

| Role | Icon File | Description |
|------|-----------|-------------|
| admin | `/icon-admin.svg` | Document/list with indicator |
| alumni | `/icon-alumni.svg` | Shield with checkmark |
| employer | `/icon-employer.svg` | Document with arrow |
| student | `/icon-student.svg` | Person with graduation cap |
| super_admin | `/icon-super_admin.svg` | Gold shield on dark green |
| placement_officer | `/icon-placement_officer.svg` | Person with tracking indicators |

Each role manifest now references its role-specific icon with `purpose: "any maskable"`.

**Note:** SVG icons are scalable and work for PWA install. For optimal Android adaptive icon rendering, PNG versions (192px, 512px, 512px maskable) should be generated from these SVGs using a tool like sharp or ImageMagick. The base `icon-192.png` and `icon-512.png` remain as fallbacks.

## Manual Device Test Cases (CIRCLE-535-537)

### CIRCLE-535: Android Chrome + Samsung Internet

**Pre-requisites:** Android device with Chrome 120+ and Samsung Internet 22+

#### Test 1: Install on Android Chrome
1. Open `https://forgecircle.app` in Chrome
2. Tap menu (⋮) → "Install app" / "Add to Home screen"
3. Verify: Install prompt appears with ForgeCircle name and icon
4. Tap "Install"
5. Verify: App appears in app drawer with correct icon
6. Open from home screen
7. Verify: App opens in standalone mode (no browser chrome)
8. Verify: Splash screen shows with theme color #2D9D7D

**Expected:** PASS — manifest.json has all required fields, 192px+512px icons, maskable icon, standalone display.

#### Test 2: Install on Samsung Internet
1. Open `https://forgecircle.app` in Samsung Internet
2. Tap menu (≡) → "Add page to" → "Home screen"
3. Verify: App icon appears on home screen
4. Open from home screen
5. Verify: Opens in standalone mode

**Expected:** PASS — Samsung Internet uses same Web Manifest standard.

#### Test 3: Role-scoped install (admin)
1. Login as admin → navigate to `/admin-dashboard`
2. The page should link `manifest-admin.json` via dynamic manifest switching
3. Tap menu → "Install app"
4. Verify: Install prompt shows "ForgeCircle Admin" with admin icon
5. Install and open
6. Verify: Opens directly to `/admin-dashboard`

**Expected:** PASS — manifest-admin.json has `start_url: "/admin-dashboard"`, distinct name "ForgeCircle Admin", and admin-specific icon.

### CIRCLE-536: iOS Safari (Manual Add to Home Screen)

**Pre-requisites:** iPhone/iPad with iOS 16+

#### Test 4: Add to Home Screen on iOS Safari
1. Open `https://forgecircle.app` in Safari
2. Tap Share button (□↑)
3. Tap "Add to Home Screen"
4. Verify: Dialog shows "ForgeCircle" name and icon
5. Tap "Add"
6. Verify: Icon appears on home screen with apple-touch-icon (180x180)
7. Open from home screen
8. Verify: Opens in standalone mode (no Safari chrome)
9. Verify: Status bar uses theme color #2D9D7D

**Expected:** PASS — apple-touch-icon.png (180x180) exists, manifest has display:standalone, theme-color meta tag present.

#### Test 5: iOS Safari role-scoped icon
1. Login as student → navigate to `/student-dashboard`
2. Tap Share → "Add to Home Screen"
3. Verify: Icon shows student-specific icon (if dynamic manifest switching works)
4. Note: iOS Safari has limited dynamic manifest support — may use default manifest

**Expected:** PARTIAL — iOS Safari caches the manifest at first load. Dynamic manifest switching may not work on iOS. The default manifest.json will be used with the base icon.

### CIRCLE-537: Offline Mode + Cache Invalidation

**Pre-requisites:** App installed, logged in as each role

#### Test 6: Offline navigation fallback
1. Open app (online) and navigate to `/dashboard`
2. Turn on airplane mode (or disable WiFi)
3. Reload the page
4. Verify: Offline page (`/offline.html`) appears with retry button
5. Tap "Retry"
6. Verify: Stays on offline page (still offline)

**Expected:** PASS — SW has fetch listener with network-first for navigation, falls back to offline.html.

#### Test 7: Offline cached asset access
1. Open app (online) and load the dashboard (caches static assets)
2. Turn on airplane mode
3. Navigate to a previously-visited page
4. Verify: Page loads from cache (static assets served from SW cache)
5. Verify: API calls fail gracefully (no crash, shows error state)

**Expected:** PASS — SW uses cache-first for static assets, network-first for navigation. API calls to Supabase will fail (cross-origin, bypassed by SW).

#### Test 8: Cache invalidation on SW update
1. Note current SW version (check DevTools → Application → Service Workers)
2. Deploy new SW version (bump CACHE_NAME from `forgecircle-pwa-v1` to `forgecircle-pwa-v2`)
3. Visit the app
4. Verify: New SW is installed (skipWaiting called)
5. Verify: Old cache is deleted (activate handler clears old caches)
6. Verify: New assets are fetched from network

**Expected:** PASS — SW has `skipWaiting()` in install handler, `clients.claim()` in activate handler, and clears old caches in activate handler.

#### Test 9: Offline mode per role
1. Login as alumni → load `/alumni-dashboard` (caches role-specific assets)
2. Go offline
3. Reload
4. Verify: Offline page appears (not a blank screen)
5. Repeat for each role: student, employer, admin, super_admin, placement_officer

**Expected:** PASS — All role manifests have the same SW registration. Offline fallback is role-agnostic.

## Service Worker Analysis

| Feature | Implementation | Status |
|---------|---------------|--------|
| Precache | `/`, `/offline.html`, `/manifest.json`, `/favicon.svg`, `/logo.jpeg` | PASS |
| Navigation strategy | Network-first → cached shell → offline.html | PASS |
| Static asset strategy | Cache-first → network → offline fallback | PASS |
| Cross-origin bypass | Supabase, analytics, Sentry bypassed | PASS |
| Cache versioning | `forgecircle-pwa-v1` (bump on deploy) | PASS |
| skipWaiting | Called in install handler | PASS |
| clients.claim | Called in activate handler | PASS |
| Old cache cleanup | `caches.keys()` → delete non-matching | PASS |

## Known Limitations

1. **SVG icons on Android:** Android Chrome may not render SVG icons for adaptive icons. PNG versions (192px, 512px maskable) should be generated from the SVGs for production.
2. **iOS dynamic manifest:** iOS Safari does not reliably switch manifests after login. The default `manifest.json` will be used for all roles on iOS.
3. **Offline API calls:** The SW bypasses cross-origin requests, so Supabase API calls will fail offline. The app should handle this gracefully with error states (verified in the UI layer).

## Recommendations

1. Generate PNG versions of role-specific icons (192px, 512px, 512px maskable) using sharp/ImageMagick
2. Add a `cache-first` strategy for role-specific manifest files
3. Consider adding a "You are offline" banner in the app shell (not just the offline.html fallback)
4. Test on real devices before the flag flip (CIRCLE-704)
