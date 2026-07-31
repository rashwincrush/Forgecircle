# Audit 1: Performance — 50 Findings

## P2 (11 findings)

### PERF-001: StatCard not memoized
**File:** `PlatformDashboard.jsx:39-52`
**Issue:** StatCard component not wrapped in React.memo, re-renders on every parent state change
**Fix:** `const StatCard = React.memo(function StatCard(...) { ... });`

### PERF-002: PackageBar not memoized
**File:** `PlatformDashboard.jsx:54-84`
**Fix:** Wrap in React.memo

### PERF-005: Sequential API calls (waterfall) in PlatformUsersPage
**File:** `PlatformUsersPage.jsx:51-90`
**Issue:** users → tenants → memberships fetched sequentially
**Fix:** Use `Promise.all` for independent calls

### PERF-006: membershipsForUser not memoized
**File:** `PlatformUsersPage.jsx:174`
**Issue:** O(n) filter runs for every user row on every render
**Fix:** `const membershipsForUser = useCallback((userId) => memberships.filter(...), [memberships]);`

### PERF-008: PackageCard not memoized
**File:** `PlatformPackagesPage.jsx:33-110`
**Fix:** Wrap in React.memo

### PERF-009: Sequential feature mapping updates in loop
**File:** `PlatformPackagesPage.jsx:142-174`
**Issue:** Each `await` in for loop waits for previous
**Fix:** Use `Promise.all` for parallel updates

### PERF-011: TenantCard not memoized
**File:** `TenantListPage.jsx:16-42`
**Fix:** Wrap in React.memo

### PERF-014: Step1InstitutionDetails not memoized
**File:** `TenantSetupWizard.jsx:64-132`
**Fix:** Wrap in React.memo

### PERF-015: Step2PackageSelection not memoized
**File:** `TenantSetupWizard.jsx:134-208`
**Fix:** Wrap in React.memo

### PERF-016: slugify/validateEmail recreated every render
**File:** `TenantSetupWizard.jsx:35-45`
**Fix:** Move outside component or use useCallback

### PERF-040: Search triggers API call on every keystroke
**File:** `TenantListPage.jsx:51-68`
**Issue:** No debounce on search input
**Fix:** `const debouncedQuery = useDebounce(query, 300);`

## P3 (21 findings)

### PERF-003, 004, 007, 010, 012, 013, 021: useState+useEffect instead of TanStack Query
**Files:** PlatformDashboard, PlatformHealthDashboard, PlatformUsersPage, PlatformPackagesPage, TenantListPage, TenantDetailPage, TemplateStudio
**Fix:** Migrate to `useQuery` with proper query keys and staleTime

### PERF-017-020: TemplateStudio tab components not memoized
**Files:** DisciplinesTab, PacksTab, ModulesTab, FieldsTab
**Fix:** Wrap each in React.memo

### PERF-022: PackageEditorModal not memoized
**Fix:** `export default React.memo(function PackageEditorModal(...) { ... });`

### PERF-030: N+1 query pattern in PlatformUsersPage
**Fix:** Create single RPC `get_admin_users_with_memberships()`

### PERF-036-045: useCallback dependency issues
**Files:** All Platform components
**Issue:** fetchCallbacks with no/stale deps cause unnecessary refetches
**Fix:** Simplify deps or use TanStack Query

## P4 (18 findings)

### PERF-023-029: Direct supabase client import instead of API layer
**Files:** All Platform components
**Fix:** Use centralized API functions from `api/` directory

### PERF-032-035: Inline style objects in JSX
**Fix:** Extract to className or constants

### PERF-046-048: CSS imports without code splitting
**Fix:** Consider CSS modules

### PERF-049-050: Table rows not virtualized
**Fix:** Consider react-window for 100+ row tables
