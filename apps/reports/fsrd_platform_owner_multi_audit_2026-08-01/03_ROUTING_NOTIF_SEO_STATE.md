# Audit 6-9: Routing, Notifications, SEO/Meta, State/Context

## Audit 6: Routing — 9 Findings

### ROUTE-001 [P1]: No catch-all for /platform/* paths
**File:** `AdminRoutes.jsx:351`
**Issue:** Unknown /platform/* URLs fall through to global catch-all → /dashboard
**Fix:** Add `<Route path="/platform/*" element={<PlatformCatchAll />} />` that redirects to `/platform`

### ROUTE-002 [P1]: platform_owner home path mismatch
**File:** `roleRouting.js:90-92`
**Issue:** Routes to `/super-admin-dashboard` but sidebar shows `/platform`
**Fix:** `case 'platform_owner': return '/platform';`

### ROUTE-003 [P2]: Route params :id not validated for UUID format
**File:** `AdminRoutes.jsx:211, 286, 301`
**Fix:** Create UUID validation wrapper component

### ROUTE-004 [P2]: Legacy /admin/* redirects don't preserve query params
**File:** `AdminRoutes.jsx:102-108`
**Fix:** Use custom redirect that preserves search params

### ROUTE-005 [P3]: Global catch-all redirects platform users to /dashboard
**File:** `App.js:128`
**Fix:** Add role-aware catch-all

### ROUTE-006 [P3]: No global scroll restoration on route change
**Fix:** Add ScrollToTop component using `useLocation`

### ROUTE-007 [P3]: No navigation guards for unsaved changes
**Fix:** Implement beforeunload handler for forms with unsaved changes

### ROUTE-008 [P4]: Platform routes use flat structure, no nested routes
**Note:** Works but doesn't leverage React Router v7 nested routing

### ROUTE-009 [P4]: Sidebar label "Dashboard" inconsistent with route
**Fix:** Rename to "Platform Home" or route to `/platform/dashboard`

---

## Audit 7: Notifications — 18 Findings

### NOTIF-001 [P3]: No loading toast during package save
**File:** `PackageEditorModal.jsx:114-137`
**Fix:** Add `toast.loading('Saving package...')`

### NOTIF-002 [P3]: No loading toast during tenant provisioning
**File:** `TenantSetupWizard.jsx:383-439`
**Fix:** Add `toast.loading('Provisioning tenant...')`

### NOTIF-003 [P3]: No loading toast during bulk tenant action
**File:** `PlatformHealthDashboard.jsx:91-112`
**Fix:** Add `toast.loading('Processing N tenant(s)...')`

### NOTIF-004 [P3]: No loading toast during feature flag toggle
**File:** `TenantDetailPage.jsx:259-285`
**Fix:** Add `toast.loading('Updating feature flag...')`

### NOTIF-005 [P2]: Duplicate toasts on rapid clicks (Find User)
**File:** `PlatformUsersPage.jsx:118-137`
**Fix:** Add stable toast IDs: `{ id: 'find-user-error' }`

### NOTIF-006 [P2]: Duplicate toasts on rapid clicks (Assign Role)
**File:** `PlatformUsersPage.jsx:118-137`
**Fix:** Add stable toast IDs

### NOTIF-007 [P4]: Dashboard error uses inline alert instead of toast
**Note:** Intentional, no action needed

### NOTIF-008 [P2]: Wrong toast type for partial failure
**File:** `TenantSetupWizard.jsx:421,427`
**Issue:** Shows `toast.success` when email failed
**Fix:** Use `toast.warning` for partial success

### NOTIF-009 [P3]: TemplateStudio has no success toasts
**Note:** Read-only, no CRUD — acceptable

### NOTIF-010 [P4]: NotificationCenter not used in Platform
**Note:** Direct toast usage is acceptable but inconsistent

### NOTIF-011 [P3]: No loading toast for package save
**File:** `PlatformPackagesPage.jsx:142-174`
**Fix:** Add `toast.loading('Saving package...')`

### NOTIF-012 [P4]: Toast.jsx wrapper not used in Platform
**Note:** Current implementation acceptable

### NOTIF-013-016 [P4]: CLEAN — notification infrastructure is sound
- Bell icon with unread count: working
- Real-time updates: working
- toFriendlyToast: working
- mapSupabaseErrorToToast dedup: working

### NOTIF-017 [P3]: No loading toast for remove tenant member
**File:** `PlatformUsersPage.jsx:159-172`
**Fix:** Add `toast.loading('Removing user from tenant...')`

### NOTIF-018 [P3]: No loading toast for add tenant member
**File:** `PlatformUsersPage.jsx:139-157`
**Fix:** Add `toast.loading('Adding user to tenant...')`

---

## Audit 8: SEO/Meta — 8 Findings

### SEO-001 [P1]: Platform admin pages lack noindex,nofollow
**File:** `index.html:1-23`
**Issue:** Internal admin tools should not be indexed by search engines
**Fix:** Add `useEffect` in App.js to inject `<meta name="robots" content="noindex,nofollow">` for `/platform/*` routes

### SEO-002 [P1]: No dynamic page titles
**File:** `App.js:1-294`
**Issue:** Only NewsDetailPage sets document.title
**Fix:** Install react-helmet-async, add per-page titles (e.g., "Tenants | ForgeCircle Admin")

### SEO-003 [P2]: Static meta description
**File:** `index.html:12`
**Fix:** Use react-helmet-async for per-page descriptions

### SEO-004 [P2]: No OpenGraph tags
**Fix:** Add og:title, og:description, og:image

### SEO-005 [P2]: No Twitter card tags
**Fix:** Add twitter:card, twitter:title, twitter:description

### SEO-006 [P3]: No canonical URL tags
**Fix:** Add `<link rel="canonical" href={window.location.href}>`

### SEO-007 [P3]: No structured data (JSON-LD)
**Fix:** Add Organization schema

### SEO-008 [P4]: PackageEditorModal — no SEO impact (correct)
**Note:** CLEAN

---

## Audit 9: State/Context — 19 Findings

### STATE-001 [P1]: AuthContext value not memoized
**File:** `AuthContext.js:1213-1259`
**Issue:** New object on every render → all consumers re-render
**Fix:** Wrap value in `useMemo` with all dependencies

### STATE-002 [P2]: fetchUserProfile has no isMounted check
**File:** `AuthContext.js:83-375`
**Fix:** Add `mountedRef` check before setState

### STATE-003 [P2]: Email backfill effect has no isMounted check
**File:** `AuthContext.js:1167-1182`
**Fix:** Add `let mounted = true` pattern

### STATE-004 [P2]: Push notification effect has no isMounted check
**File:** `AuthContext.js:1185-1194`
**Fix:** Add mounted check

### STATE-005 [P1]: RoleplayContext value not memoized
**File:** `RoleplayContext.jsx:259-271`
**Fix:** Wrap value in `useMemo`

### STATE-006 [P2]: startRoleplay has no isMounted check
**File:** `RoleplayContext.jsx:98-178`
**Fix:** Add mountedRef

### STATE-007 [P1]: ViewAsRoleContext value not memoized
**File:** `ViewAsRoleContext.jsx:313-337`
**Fix:** Wrap value in `useMemo`

### STATE-008 [P2]: logPreviewSession has no isMounted check
**File:** `ViewAsRoleContext.jsx:111-133`
**Fix:** Add mounted check

### STATE-009-015 [P2]: All Platform useEffect hooks lack cleanup
**Files:** PlatformDashboard, PlatformHealthDashboard, PlatformPackagesPage, PlatformUsersPage, TenantListPage, TenantDetailPage, TemplateStudio (4 tabs)
**Fix:** Add `isMounted` flag or AbortController

### STATE-016 [P3]: AuthContext uses 8+ useState hooks
**Fix:** Consider useReducer for related state

### STATE-017 [P3]: Inconsistent data fetching patterns
**Fix:** Standardize on TanStack Query

### STATE-018 [P4]: AuthContext has 230+ line useEffect
**Fix:** Extract into separate hooks

### STATE-019 [P4]: Duplicate sessionStorage restoration logic
**File:** `ViewAsRoleContext.jsx:84-107, 180-201`
**Fix:** Extract into custom hook
