# Sentry Error Tracking Integration
**Date:** June 5, 2026  
**Time:** 12:56 AM UTC+05:30  
**Priority:** LOW (nice-to-have monitoring)

---

## Objective
Integrate Sentry for centralized error tracking and monitoring to catch production errors, monitor performance, and track issues including:
- Frontend errors
- RPC failures
- API errors
- Performance metrics

---

## Actions Taken

### 1. Initial Setup Attempt
**Command Attempted:**
```bash
cd frontend && npm install @sentry/react @sentry/tracing
```

**Result:** ❌ FAILED - Disk space error
```
npm error nospc ENOSPC: no space left on device
```

**Resolution:** Proceeded with code implementation without package installation. User will need to install packages manually when disk space is available.

---

### 2. Created Sentry Utility Module
**File:** `frontend/src/utils/sentry.js` (NEW)

**Features Implemented:**
- `initSentry()` - Initialize Sentry with DSN from environment variable
- `captureException()` - Track errors with component/action context
- `captureMessage()` - Track important events (info/warning/error)
- `setUser()` - Associate errors with users (privacy-safe, no emails)
- `startTransaction()` - Performance transaction tracking (DISABLED - version incompatibility)
- `withPerformanceTracking()` - Performance tracking wrapper (DISABLED - version incompatibility)
- `SentryErrorBoundary` - React error boundary component
- `SentryProfiler` - React profiler component
- `withProfiler` - Performance tracking HOC

**Security Features:**
- Automatic data sanitization in `beforeSend` hook
- Removes: Authorization headers, Cookies, user emails, tokens, secrets
- Redacts UUIDs, emails, sensitive parameters from query strings
- Ignores common non-actionable errors (Network Error, ResizeObserver, extensions)
- Denies URLs from extensions and known problematic sources

**Configuration:**
```javascript
- tracesSampleRate: 0.1 (configurable via VITE_SENTRY_TRACES_SAMPLE_RATE)
- Environment: production/development
- Release: VITE_APP_VERSION
- BrowserTracing integration (simplified)
- Replay integration: REMOVED by user
```

**User Modifications:**
- Removed `reactRouterV6Instrumentation` from BrowserTracing
- Removed Replay integration entirely
- Disabled `startTransaction` and `withPerformanceTracking` due to Sentry v10.x API changes
- Added warning logs for disabled features

---

### 3. Updated Logger Utility
**File:** `frontend/src/utils/logger.js` (MODIFIED)

**Initial Changes (Later Reverted by User):**
- Added Sentry import: `import { captureException, captureMessage } from './sentry'`
- Created `prodErrorHandler()` to send errors to Sentry
- Modified production logger to use `prodErrorHandler` for error method

**User Reverts:**
- Removed Sentry import
- Removed `prodErrorHandler` function
- Reverted `logger.error` to `noop` in production
- Logger now completely silent in production (original behavior)
- Updated comment: "completely silent in production"

**Final State:** Logger remains independent of Sentry. Sentry must be used explicitly via direct imports.

---

### 4. Updated Application Entry Point
**File:** `frontend/src/index.js` (MODIFIED)

**Changes Made:**
```javascript
// Added imports
import { initSentry, SentryErrorBoundary, withProfiler } from "./utils/sentry";

// Initialize Sentry before app render
initSentry();

// Wrap App with profiler
const SentryApp = withProfiler(App);

// Wrap render with error boundary
root.render(
  <React.StrictMode>
    <SentryErrorBoundary fallback={<div>Error loading application. Please refresh.</div>}>
      <MobileNavProvider>
        <SentryApp />
      </MobileNavProvider>
    </SentryErrorBoundary>
  </React.StrictMode>,
);
```

**User Modifications:** None - kept as implemented

---

### 5. Build Verification
**Command:**
```bash
cd frontend && npm run build
```

**Result:** ✅ SUCCESS - No errors related to Sentry integration

---

## Remaining Setup Required (User Action Needed)

### 1. Install Sentry Packages
```bash
cd frontend
npm install @sentry/react @sentry/tracing
```
**Note:** Blocked by disk space error during implementation

### 2. Configure Environment Variables
Create or update `frontend/.env`:
```bash
VITE_SENTRY_DSN=https://your-dsn-here.sentry.io/project-id
VITE_SENTRY_TRACES_SAMPLE_RATE=0.1
VITE_SENTRY_ENABLED_IN_DEV=false  # Optional: enable in dev for testing
VITE_APP_VERSION=1.0.0  # Optional: for release tracking
```

### 3. Create Sentry Account
1. Go to https://sentry.io
2. Create account and new project
3. Select "React" as platform
4. Copy the DSN and add to `.env`

---

## Usage Examples

### Automatic Error Tracking
```javascript
// Any unhandled errors in React components will be caught by SentryErrorBoundary
// No code changes needed for automatic capture
```

### Manual Error Capture
```javascript
import { captureException } from './utils/sentry';

try {
  await supabase.rpc('my_function', { param: 'value' });
} catch (error) {
  captureException(error, {
    component: 'JobApplicationStatus',
    action: 'submit_application',
    extra: { jobId: '123' }
  });
}
```

### Manual Message Capture
```javascript
import { captureMessage } from './utils/sentry';

captureMessage('User completed onboarding', 'info', {
  component: 'OnboardingForm',
  action: 'completion'
});
```

### User Context
```javascript
import { setUser } from './utils/sentry';

// When user logs in
setUser({
  id: user.id,
  role: user.role,
  // Email is NOT sent for privacy
});

// When user logs out
setUser(null);
```

---

## Testing Checklist
- [ ] Install Sentry packages when disk space available
- [ ] Create Sentry account and project
- [ ] Add DSN to `.env` file
- [ ] Intentionally trigger an error to verify capture
- [ ] Verify error appears in Sentry dashboard
- [ ] Verify stack trace shows source code
- [ ] Verify performance metrics are tracked
- [ ] Verify release tracking works with VITE_APP_VERSION

---

## Security Considerations

### Data Sanitization
- **Redacted from Sentry:**
  - Authorization headers
  - Cookies
  - User emails
  - UUIDs
  - Passwords, tokens, secrets, keys
  - Sensitive query parameters

### Error Filtering
- **Ignored Errors:**
  - Network errors (Network Error, Failed to fetch)
  - React internal errors (ResizeObserver loop)
  - Browser extension errors
  - Aborted requests

### URL Denylist
- Extension URLs (chrome-extension://, moz-extension://)
- Internal browser URLs (chrome://)

---

## Architecture Decisions

### Logger Independence
**Decision:** Keep logger.js independent of Sentry
**Rationale:** 
- User reverted automatic Sentry integration in logger
- Allows explicit control over what gets sent to Sentry
- Prevents accidental data leakage
- Cleaner separation of concerns

### Performance Tracking Disabled
**Decision:** Disable `startTransaction` and `withPerformanceTracking`
**Rationale:**
- Sentry v10.x API changes broke these functions
- BrowserTracing integration still provides basic performance data
- Can be re-enabled with newer Sentry version

### Replay Integration Removed
**Decision:** Remove Sentry Replay
**Rationale:**
- User preference for simpler implementation
- Reduces bundle size
- Privacy concerns with session replay

---

## Files Modified Summary

| File | Action | Lines Changed |
|------|--------|---------------|
| `frontend/src/utils/sentry.js` | CREATED | 300 lines |
| `frontend/src/utils/logger.js` | MODIFIED (reverted) | ~15 lines added, then reverted |
| `frontend/src/index.js` | MODIFIED | ~15 lines added |

---

## Notes

- Disk space issue prevented package installation during implementation
- User made deliberate simplifications to Sentry configuration
- Build successful despite missing packages (Sentry only initializes if DSN is present)
- No runtime errors expected in production without DSN (Sentry gracefully degrades)
- All error tracking is opt-in via explicit imports (no automatic capture from logger)

---

## Related Documentation

- Sentry React Documentation: https://docs.sentry.io/platforms/javascript/guides/react/
- Sentry Performance Monitoring: https://docs.sentry.io/platforms/javascript/guides/react/performance/
- Supabase RLS policies: See `docs/GAP_REGISTRY_20260604.md`
- Logger utility: `frontend/src/utils/logger.js`

---

**End of Activity Log**
