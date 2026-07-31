# Fix Queue — Prioritized Action Items

## P1 — Fix Now (18 items)

### 1. Memoize AuthContext value
**File:** `src/contexts/AuthContext.js:1213-1259`
**Effort:** 30 min
```javascript
const value = useMemo(() => ({ ... }), [user, profile, session, loading, ...]);
```

### 2. Memoize RoleplayContext value
**File:** `src/contexts/RoleplayContext.jsx:259-271`
**Effort:** 15 min

### 3. Memoize ViewAsRoleContext value
**File:** `src/contexts/ViewAsRoleContext.jsx:313-337`
**Effort:** 15 min

### 4. Fix PackageEditorModal handleSubmit unhandled await
**File:** `src/components/Platform/PackageEditorModal.jsx:114-137`
**Effort:** 10 min
```javascript
try {
  await onSave(payload, changes);
} catch (err) {
  logger.error('Package save failed', err);
  toast.error('Could not save package. Please try again.');
} finally {
  setSaving(false);
}
```

### 5. Add /platform/* catch-all route
**File:** `src/routes/AdminRoutes.jsx` (after line 328)
**Effort:** 20 min

### 6. Fix platform_owner role home path
**File:** `src/utils/roleRouting.js:90-92`
**Effort:** 5 min
```javascript
case 'platform_owner':
case 'platform_admin':
  return '/platform';
```

### 7. Add noindex,nofollow to platform admin pages
**File:** `src/App.js` (add useEffect)
**Effort:** 20 min

### 8. Add dynamic page titles
**Effort:** 2 hours (install react-helmet-async, add to all pages)

### 9-17. Add PropTypes to all 9 Platform components
**Effort:** 1 hour total

### 18. Add confirmation dialog for bulk tenant actions
**File:** `src/components/Platform/PlatformHealthDashboard.jsx:91-112`
**Effort:** 10 min

---

## P2 — Next Sprint (75 items, top 20 shown)

| # | File | Fix | Effort |
|---|------|-----|--------|
| 1 | All Platform components | Wrap child components in React.memo | 1 hour |
| 2 | PlatformUsersPage.jsx:51-90 | Use Promise.all for parallel API calls | 20 min |
| 3 | PlatformPackagesPage.jsx:142-174 | Use Promise.all for feature updates | 20 min |
| 4 | TenantListPage.jsx:51-68 | Add debounce to search (300ms) | 15 min |
| 5 | PlatformTenantSetupPage.jsx:440,195 | Fix hardcoded routes to /platform/tenants | 10 min |
| 6 | TenantDetailPage.jsx:259-285 | Add optimistic update for feature flag toggle | 30 min |
| 7 | All Platform components | Add 401/403 auth error handling with redirect | 1 hour |
| 8 | TenantSetupWizard.jsx:43-45 | Use centralized isValidEmail validator | 10 min |
| 9 | TenantSetupWizard.jsx:363 | Add slug max length validation | 5 min |
| 10 | TenantSetupWizard.jsx:124-129 | Add logo URL validation | 10 min |
| 11 | TenantSetupWizard.jsx:370 | Make owner email required | 10 min |
| 12 | PackageEditorModal.jsx:67-77 | Add display_name/description length validation | 10 min |
| 13 | PackageEditorModal.jsx:74 | Validate tier_order is non-negative | 5 min |
| 14 | PlatformUsersPage.jsx:97-100 | Use isValidEmail instead of '@' check | 10 min |
| 15 | PlatformUsersPage.jsx:141-144 | Validate role selection in add tenant form | 10 min |
| 16 | AdminRoutes.jsx:211,286,301 | Add UUID validation on route params | 30 min |
| 17 | AdminRoutes.jsx:102-108 | Preserve query params in legacy redirects | 20 min |
| 18 | PlatformUsersPage.jsx:118-137 | Add stable toast IDs to prevent duplicates | 15 min |
| 19 | TenantSetupWizard.jsx:421,427 | Change toast.success to toast.warning for partial failure | 5 min |
| 20 | PackageEditorModal.jsx:114-137 | Clear errors on field change | 15 min |

---

## P3 — Backlog (118 items, top 15 shown)

| # | Category | Fix | Effort |
|---|----------|-----|--------|
| 1 | Performance | Migrate all Platform components to TanStack Query | 4 hours |
| 2 | Error Handling | Add inline error states with retry buttons | 2 hours |
| 3 | Forms | Add aria-invalid, aria-describedby to all form inputs | 2 hours |
| 4 | Forms | Add required field asterisks | 30 min |
| 5 | Visual | Add min-w-full to all 8 tables | 30 min |
| 6 | Visual | Add backdrop click-to-close on PackageEditorModal | 15 min |
| 7 | Visual | Replace inline styles with Tailwind classes | 30 min |
| 8 | Visual | Add responsive grid to add member form | 15 min |
| 9 | Network | Add retry logic to all API calls | 3 hours |
| 10 | Network | Use circuit breaker for critical RPC calls | 1 hour |
| 11 | Network | Add rate limiting to tenant/comment/connection ops | 2 hours |
| 12 | Routing | Add scroll restoration on route change | 20 min |
| 13 | State | Add isMounted checks to all useEffect hooks | 1 hour |
| 14 | Code Quality | Extract large components into smaller files | 4 hours |
| 15 | Code Quality | Replace duplicate utilities with centralized ones | 1 hour |

---

## P4 — Tech Debt (162 items, grouped)

| Category | Count | Effort |
|----------|-------|--------|
| JSDoc comments | 20+ | 4 hours |
| Out-of-scope file audits | 60 | N/A |
| Hardcoded strings → i18n | 5 | 2 hours |
| Remove dead code | 3 | 30 min |
| Standardize cacheControl | 6 | 30 min |
| CSS variable consistency | 5 | 1 hour |
| Remove deprecated functions | 5 | 1 hour |
| Add pagination to list endpoints | 8 | 4 hours |
| Chunked file uploads | 3 | 4 hours |
| Realtime reconnection logic | 1 | 2 hours |
| PropTypes (P1 items) | 9 | 1 hour |
| Other | 37 | — |
