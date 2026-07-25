# ForgeCircle PWA QA Test Checklists

This document contains the manual QA checklists for CIRCLE-535, CIRCLE-536,
and CIRCLE-537. These tests must be executed on real devices against a
deployed instance (or local preview served over HTTPS via a tunnel).

## Prerequisites

- ForgeCircle web app deployed to a HTTPS URL (PWA requires HTTPS)
- Service worker registered (check DevTools → Application → Service Workers)
- Manifest linked (check DevTools → Application → Manifest)

## Automated Evidence (Already Verified)

The following has been verified programmatically via `scripts/pwa-audit.js`:

| Check | Status |
|-------|--------|
| manifest.json linked in index.html | PASS |
| theme-color meta (#2D9D7D) | PASS |
| apple-touch-icon link | PASS |
| Manifest has name, short_name, start_url | PASS |
| display: standalone | PASS |
| 192x192 PNG icon (any + maskable) | PASS |
| 512x512 PNG icon (any + maskable) | PASS |
| Service worker has install/activate/fetch handlers | PASS |
| SW caches offline.html | PASS |
| SW has skipWaiting + clients.claim | PASS |
| offline.html exists with retry button | PASS |
| 6 role-scoped manifests with distinct start_urls | PASS |
| Install prompt cooldown (7-day localStorage) | PASS (unit tested) |

**PWA Audit Score: 39/39 checks passed**

---

## CIRCLE-535: Android Chrome + Samsung Internet Install Test

### Device Requirements
- Android 10+ device with Chrome 90+ or Samsung Internet 14+
- Network connection (WiFi or mobile data)

### Test Steps

#### A. Chrome Install Prompt
- [ ] Navigate to ForgeCircle URL in Chrome
- [ ] Wait 5 seconds for `beforeinstallprompt` event
- [ ] Verify install banner appears at bottom of screen
- [ ] Tap "Install" button
- [ ] Verify Chrome's native install dialog appears
- [ ] Confirm installation
- [ ] Verify app icon appears on home screen
- [ ] Tap home screen icon → app opens in standalone mode (no browser chrome)
- [ ] Verify app opens to the correct start_url for the user's role

#### B. Chrome Dismiss Cooldown
- [ ] Clear site data (DevTools → Application → Clear storage)
- [ ] Reload page, wait for install banner
- [ ] Tap X (dismiss) button
- [ ] Verify banner disappears
- [ ] Reload page — banner should NOT reappear
- [ ] Check localStorage for `fc:pwa-install-dismissed-at` key
- [ ] Manually set the key to 8 days ago, reload — banner should reappear

#### C. Samsung Internet
- [ ] Open Samsung Internet browser
- [ ] Navigate to ForgeCircle URL
- [ ] Tap the menu (three lines) → "Add to Home screen"
- [ ] Verify app icon appears on home screen
- [ ] Tap icon → app opens in standalone mode

#### D. Android Manifest Validation
- [ ] Open Chrome DevTools → Application → Manifest
- [ ] Verify no warnings/errors shown
- [ ] Verify "Installability" section shows no failures
- [ ] Verify icons render correctly in the manifest panel

---

## CIRCLE-536: iOS Safari Add to Home Screen Test

### Device Requirements
- iPhone/iPad with iOS 14+ and Safari

### Test Steps

#### A. Add to Home Screen
- [ ] Open Safari, navigate to ForgeCircle URL
- [ ] Tap Share button (square with up arrow)
- [ ] Scroll and tap "Add to Home Screen"
- [ ] Verify the icon preview shows the ForgeCircle apple-touch-icon
- [ ] Tap "Add"
- [ ] Verify app icon appears on home screen with correct icon
- [ ] Tap home screen icon → app opens in standalone mode (no Safari chrome)
- [ ] Verify status bar matches theme-color (#2D9D7D)

#### B. iOS Offline Behavior
- [ ] With app open, enable Airplane Mode
- [ ] Navigate to a previously visited page
- [ ] Verify cached content loads (not a blank page)
- [ ] Navigate to an unvisited page
- [ ] Verify offline.html fallback page loads with retry button
- [ ] Disable Airplane Mode, tap retry → page reloads with live content

#### C. iOS Splash Screen
- [ ] Cold start the PWA from home screen
- [ ] Verify splash screen shows (white background + ForgeCircle logo)
- [ ] Verify splash screen disappears when app content loads

#### D. iOS Limitations (Known)
- [ ] Confirm: iOS does NOT show automatic install banner (by design)
- [ ] Confirm: iOS does NOT support service worker push notifications
- [ ] Confirm: iOS caches are more aggressive — manual cache clearing may be needed
- [ ] Confirm: iOS Safari storage limit is ~50MB vs Android's larger quota

---

## CIRCLE-537: Offline Mode + Cache Invalidation Across All Roles

### Test Matrix (6 roles × 2 states = 12 test cases)

| Role | Online | Offline |
|------|--------|---------|
| Alumni | | |
| Student | | |
| Employer | | |
| Placement Officer | | |
| Admin | | |
| Super Admin | | |

### Test Steps Per Role

#### A. Online Baseline
- [ ] Log in as the role
- [ ] Verify dashboard loads with role-specific content
- [ ] Verify the correct role-scoped manifest is loaded
  (check DevTools → Application → Manifest — start_url should match role)
- [ ] Navigate through 3-4 role-specific pages to populate cache

#### B. Offline Navigation
- [ ] Open DevTools → Network → set to "Offline"
- [ ] Reload the current page
- [ ] Verify cached content loads from service worker cache
- [ ] Navigate to a previously visited page — should load from cache
- [ ] Navigate to an unvisited page — should show offline.html fallback
- [ ] Verify offline.html has "You're offline" message and retry button

#### C. Cache Invalidation
- [ ] While still offline, attempt to create/edit a record
- [ ] Verify the write is queued (Flutter: SyncStatusBadge shows pending count;
  Web: appropriate error or offline message)
- [ ] Go back online (DevTools → Network → set to "Online")
- [ ] Verify queued writes sync to Supabase
- [ ] Verify SyncStatusBadge clears (count = 0)
- [ ] Reload page — verify fresh content is fetched (not stale cache)

#### D. SW Update Flow
- [ ] In DevTools → Application → Service Workers
- [ ] Check "Update on reload"
- [ ] Reload page
- [ ] Verify SW updates to new version (if deployed)
- [ ] Verify old caches are cleaned up (check Cache Storage)

#### E. Role-Specific Manifest Verification
- [ ] For each role, check that the correct manifest is referenced:
  - Alumni: `/manifest-alumni.json` (start_url: `/alumni-dashboard`)
  - Student: `/manifest-student.json` (start_url: `/student-dashboard`)
  - Employer: `/manifest-employer.json` (start_url: `/employer-dashboard`)
  - Placement Officer: `/manifest-placement_officer.json`
  - Admin: `/manifest-admin.json` (start_url: `/admin-dashboard`)
  - Super Admin: `/manifest-super_admin.json`

---

## Sign-off

Tester: _______________________  Date: ___________

Device(s) used: _______________________  OS/Browser: ___________

Notes:
_______________________________________________________________
_______________________________________________________________
