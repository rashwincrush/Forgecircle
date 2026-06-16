# Gap Registry - Audit 2026-06-05

## Fixed

### Gap: Employer Dashboard - Undefined Applications Route

Severity: High  
Type: Broken navigation  
Impact: Employers clicked "View Applications" and were sent to `/employer/applications`, which is not defined in `App.js`.  
Fix: Changed dashboard quick action to "Manage Jobs" and route `/jobs`.  
Verification: `npm run build` passed.

### Gap: Admin Job Actions - Undefined Job Management Routes

Severity: High  
Type: Broken navigation  
Impact: Admin job action cards linked to `/jobs/edit` and `/jobs/manage`, neither of which is defined as a route.  
Fix: Routed both actions to `/jobs`, where job cards expose edit/manage entry points.  
Verification: `npm run build` passed.

### Gap: Cross-Feature Message URLs - Manual Query Construction

Severity: High  
Type: Navigation contract drift  
Impact: Directory, Jobs, and Mentorship callers constructed message URLs independently, increasing risk that `ChatWindow` would not read or preserve all context.  
Fix: Added `frontend/src/utils/canonicalRoutes.js` and refactored high-traffic callers to `buildMessagesPath`.  
Verification: `npm run build` passed.

### Gap: Mentorship Chat - `requestId` Context Not Reconstructed

Severity: High  
Type: State durability/context reconstruction  
Impact: Older mentorship links could send `requestId` while `ChatWindow` only read `relationshipId`, preventing mentorship banners/realtime status from loading.  
Fix: `ChatWindow` now resolves `requestId` through `mentorship_requests`, then finds the latest relationship between mentor and mentee from `mentorship_relationships`.  
Verification: `npm run build` passed.

## Open

### Gap: Swallowed Errors Remain

Severity: High  
Type: Async failure surface  
Evidence: 82 `catch (_)` patterns remain in frontend and Supabase function code.  
Action: Triage each occurrence into cleanup-safe, nonblocking telemetry, or user-visible failure.

### Gap: Manual Route Construction Remains

Severity: Medium  
Type: Navigation consistency  
Evidence: Notifications, legacy mentorship components, jobs cards, email templates, and event links still manually construct app URLs.  
Action: Continue refactor to `canonicalRoutes.js`, prioritizing active routed components over deprecated files.

### Gap: Lint/A11y Warning Debt

Severity: Medium  
Type: Quality/accessibility  
Evidence: Production build passes but emits many warnings, including hook dependency warnings and redundant/poor image alt text.  
Action: Fix warnings module by module, starting with active Jobs, Mentorship, Messages, and Auth routes.

### Gap: Full Role Journey QA Not Completed

Severity: Medium  
Type: Verification gap  
Evidence: No seeded browser walkthrough was executed for alumni/student/employer/admin/pending/blocked states.  
Action: Create test users and run route/action matrix in browser with Supabase test data.
