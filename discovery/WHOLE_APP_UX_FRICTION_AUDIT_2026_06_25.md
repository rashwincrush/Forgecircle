# Whole-App UX Friction and Intuitiveness Audit

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Evidence:** UI route crawl, UI flow/error harvest, and manual observation during Playwright runs.

---

## Summary

| Category | Friction Points | Severity |
|----------|-----------------|----------|
| Route guards | 3 | P3 |
| Feature discoverability | 2 | P2 |
| Error feedback | 2 | P1 |
| Navigation | 1 | P3 |
| Role clarity | 2 | P2 |

## Detailed Friction Points

### 1. Blocked admin routes keep the original URL but render dashboard (P3)

**Observation:** When an alumni or student visits `/admin/users` or `/admin/placement-drives`, the URL stays on the original route while the dashboard content is rendered. The user does not see an explicit access-denied message.

**Impact:** Users may be confused why they can't access the page and may think the feature is broken. The URL mismatch also breaks the browser back button and shareability.

**Recommendation:** Redirect blocked routes to `/dashboard` or `/access-denied` with a clear message. React Router `Navigate` should change the URL, not just the rendered content.

### 2. Feature Unavailable pages do not explain why (P2)

**Observation:** Alumni and student see "Feature Unavailable" for Mentorship and Groups. The message does not state whether the feature is disabled due to role, tier, or tenant configuration.

**Impact:** Users may not know if they can upgrade to access the feature or if it is permanently disabled.

**Recommendation:** Add contextual copy: "This feature is not available on your current plan" or "This feature is not available for your role."

### 3. Profile fetch console error shows no user-facing feedback (P1)

**Observation:** The console logs `Error fetching profile: TypeError: Failed to fetch` for every authenticated user. The UI may silently show stale or missing profile data without a toast or retry button.

**Impact:** If the profile fetch fails, the user may not see updated profile information or completion prompts. There is no visible error state.

**Recommendation:** Surface a toast/error boundary and retry mechanism for profile fetches.

### 4. Employer dashboard has `addNotification is not a function` page errors (P1)

**Observation:** The employer flow triggers two `pageerror` events with `addNotification is not a function`. This suggests a missing import or broken notification helper.

**Impact:** Notifications (toasts) may not appear for employer actions, leading to silent failures.

**Recommendation:** Fix the import/definition of `addNotification` in the employer dashboard module.

### 5. Employer network error on `profiles?select=company_id` returns 400 (P1)

**Observation:** The employer company page attempts to fetch `company_id` from the `profiles` table and receives HTTP 400.

**Impact:** Employer may not see their associated company, making the `/company/edit` route unreliable.

**Recommendation:** Verify the `company_id` column exists on `profiles` and that the query is correct, or use a dedicated employer/company RPC.

### 6. Admin dashboard network error on `dashboard_preferences?select=layout_json` returns 406 (P2)

**Observation:** The admin dashboard makes a request for `layout_json` from `dashboard_preferences` and receives HTTP 406.

**Impact:** Admin dashboard layout preferences may not persist or load.

**Recommendation:** Check that `layout_json` column exists and that the request uses the correct `Accept` header/PostgREST format.

### 7. Sidebar shows all navigation items regardless of role, relying on route guards to block (P3)

**Observation:** The sidebar renders many items (Directory, Groups, Mentorship, etc.) even for roles that cannot access them. Clicking them leads to "Not Available" or dashboard pages.

**Impact:** Navigation is cluttered and users see items they cannot use.

**Recommendation:** Filter sidebar items by role/permission on the client side to reduce cognitive load.

### 8. Pending/Rejected users have a clear state page but no obvious next step (P2)

**Observation:** `/pending-approval` and `/rejection` pages load correctly but lack prominent contact/admin links or estimated wait times.

**Impact:** Users in these states may feel stuck.

**Recommendation:** Add a contact admin button or support ticket creation link on these pages.

## Positive UX Observations

- Employer blocked routes show role-specific "Not Available" messages (e.g., "Groups Not Available for employer accounts").
- Dashboard has a clear profile completion guide with percentages and action buttons.
- Pending and rejected users are immediately redirected to their respective state pages rather than seeing broken app content.
- Super admin support route is clearly gated from admin users.

---

**Evidence source:** Playwright UI crawl and flow harvest outputs, plus console/network logs.
