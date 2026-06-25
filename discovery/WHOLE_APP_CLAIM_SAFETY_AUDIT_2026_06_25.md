# Whole-App ClaimSafety Final Audit

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Audit Scope:** Bottom-up AI-first product completeness audit across all phases (0–9).

---

## Claim Safety Matrix

| Claim | Status | Evidence | Notes |
|-------|--------|----------|-------|
| **Auth & Roles** |
| Anonymous users can reach public routes | Proven | UI route crawl: 13/13 passed; anonymous test passed | |
| Authenticated users can log in and reach role-allowed routes | Proven | UI route crawl for alumni, student, employer, admin, placement_officer, super_admin, pending, rejected | |
| Pending users are redirected to `/pending-approval` | Proven | UI route crawl and UI flow test passed | |
| Rejected users are redirected to `/rejection` | Proven | UI route crawl and UI flow test passed | |
| Super admin can access `/admin/support` and `/admin/super-admin` | Proven | UI route crawl and API black-box tests passed | |
| Admin is blocked from `/admin/support` | Proven | UI route crawl and API tests passed | |
| `fc_is_super_admin` correctly identifies only super_admins | Not proven | Function body reveals it delegates to `is_site_admin()`, which returns true for admin too | **Gap P1.7** |
| **API Security** |
| Placement admin RPCs are blocked for non-placement roles | Proven | API black-box test: student/alumni/employer blocked | |
| Public job RPCs work for anonymous and authenticated users | Proven | API black-box test passed | |
| Mentorship request creation is restricted to alumni/student | Not proven | Employer can invoke `mentorship_request_create` | **Gap P1.2** |
| Groups list is restricted to alumni/student | Not proven | Employer can invoke `list_groups_for_current_user` | **Gap P1.3** |
| Alumni giving list is restricted to alumni/admin | Not proven | Student and employer can invoke `list_active_alumni_giving_items_with_stats` | **Gap P1.4** |
| Support ticket admin RPC is restricted to admins | Proven | API black-box test: non-admins blocked from `admin_list_support_tickets` | |
| Admin user management RPCs are restricted to admins | Proven | API black-box test passed | |
| **UI Functionality** |
| Dashboard loads for all roles | Proven | UI route crawl and UI flow tests passed | |
| Profile page loads | Proven | UI flow tests passed | |
| Profile data fetch works without runtime errors | Not proven | Console error `Failed to fetch` appears for every role | **Gap P1.1** |
| Directory loads and search is usable | Proven | UI flow test passed | |
| Jobs page loads for all allowed roles | Proven | UI route crawl and UI flow tests passed | |
| Employer `/company/edit` loads without runtime errors | Not proven | `addNotification is not a function` page errors + 400 on `company_id` | **Gaps P1.5, P1.6** |
| Admin `/admin/users` and `/admin/settings` load | Proven | UI route crawl and UI flow tests passed | |
| Admin dashboard layout preferences load | Not proven | 406 error on `dashboard_preferences?select=layout_json` | **Gap P2.1** |
| **Console & Network** |
| No critical JS exceptions | Not proven | Employer flow has `addNotification is not a function` | **Gap P1.5** |
| No failing network calls for core flows | Not proven | Profile fetch, company_id, and layout_json calls fail | **Gaps P1.1, P1.6, P2.1** |
| **UX** |
| Blocked routes show clear access-denied state | Partially proven | Employer shows role-specific messages; alumni/student/admin routes render dashboard without URL change | **Gap P3.1** |
| Feature-unavailable pages explain why | Not proven | Generic "Feature Unavailable" banner | **Gap P2.2** |
| Sidebar is filtered by role | Not proven | Sidebar shows all items regardless of role | **Gap P2.3** |

---

## Proven Claims (12)

1. Anonymous public routes work.
2. Authenticated login and role-based route access works.
3. Pending/rejected user redirection works.
4. Super admin access to super-admin routes works.
5. Admin block from super-admin support route works.
6. Placement admin RPCs are role-gated.
7. Public job RPCs work for anonymous and authenticated users.
8. Support ticket admin RPC is role-gated.
9. Admin user management RPCs are role-gated.
10. Dashboard loads for all roles.
11. Directory and Jobs pages load for allowed roles.
12. Admin user/settings pages load.

## Not Proven / Unsafe Claims (9)

1. `fc_is_super_admin` correctly identifies only super_admins (P1.7).
2. Mentorship RPC is role-restricted (P1.2).
3. Groups RPC is role-restricted (P1.3).
4. Alumni giving RPC is role-restricted (P1.4).
5. Profile data fetch is error-free (P1.1).
6. Employer dashboard is error-free (P1.5, P1.6).
7. Admin dashboard layout preferences load correctly (P2.1).
8. Blocked routes show clear access-denied state (P3.1).
9. Feature-unavailable pages explain why (P2.2).

## Assumptions / Out of Scope

- **Payment/billing flows:** Not tested in this audit.
- **Email delivery:** Not tested (registration, notifications, etc.).
- **Storage/image uploads:** Not tested.
- **Real-time features (chat, notifications):** Not tested beyond UI route crawl.
- **Mobile responsiveness:** Not tested (only Chromium desktop).+
- **Production deployment / CI/CD:** Not tested.
- **Performance/load:** Not tested.
- **Data privacy/RLS deep audit:** Not tested beyond black-box API calls.

---

## Final Confidence Statement

> The app has **working core role routing and many role-gated RPCs**, but this audit found **7 P1 issues** that prevent claiming the app is production-ready or fully secure. The most pervasive issue is the profile fetch failure, which affects every authenticated user. The backend role checks for mentorship, groups, and alumni giving are missing. These must be fixed before any enterprise/security readiness claim.

**Unsafe claims to avoid until fixed:**
- "All role-based API access is enforced."
- "Super admin permissions are distinct from admin."
- "The app runs without runtime errors."
- "Feature-gated pages explain their state."

---

**Evidence source:** All preceding discovery and audit reports in `discovery/` plus 45 passing Playwright tests (with logged errors documented).
