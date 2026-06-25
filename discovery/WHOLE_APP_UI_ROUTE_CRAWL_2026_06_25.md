# Whole-App UI Route Crawl

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**Commit:** `616c55ae789affeadf7c6bec8701d8db9574287b`  
**Test File:** `frontend/tests/e2e/whole-app-ui-route-crawl.spec.ts`  
**Execution Command:** `cd frontend && npx playwright test tests/e2e/whole-app-ui-route-crawl.spec.ts --reporter=line`  
**Result:** 13/13 passed (1.7m)  

---

## Summary

| Persona | Routes Tested | Allowed Routes | Blocked Routes | Notes |
|---------|---------------|----------------|----------------|-------|
| Anonymous | 5 | `/`, `/login`, `/register`, `/about` | `/dashboard` | Redirected to `/login` or `/` from `/dashboard` |
| Alumni | 6 | `/dashboard`, `/directory`, `/jobs`, `/profile`, `/mentorship`, `/groups` | `/admin/users`, `/admin/companies` | Mentorship/Groups show "Feature Unavailable" (tier-gated) |
| Student | 7 | `/dashboard`, `/directory`, `/jobs`, `/profile`, `/mentorship`, `/groups`, `/placement/drives` | `/jobs/post`, `/admin/placement-drives` | Mentorship/Groups show "Feature Unavailable"; Placement shows content |
| Employer | 7 | `/dashboard`, `/jobs`, `/company/edit` | `/directory`, `/groups`, `/mentorship` | Employer sees role-specific "Not Available" messages for blocked routes |
| Admin | 5 | `/dashboard`, `/admin/users`, `/admin/settings`, `/admin/worklist`, `/admin/messaging` | `/admin/support` | Super-admin-only support route blocked |
| Super Admin | 2 | `/admin/support`, `/admin/super-admin` | None | Full access confirmed |
| Placement Officer | 3 | `/dashboard`, `/admin/companies`, `/admin/placement-drives` | `/admin/users`, `/admin/settings` | Placement dashboard loads with role-specific content |
| Pending User | 2 | `/pending-approval` | `/jobs` | Redirected to pending-approval |
| Rejected User | 1 | `/rejection` | All | Redirected to rejection page |

## Detailed Crawl Findings

### Allowed Routes (Content Verified)

| Persona | Route | Visible Content |
|---------|-------|-----------------|
| Alumni | `/dashboard` | Welcome, jobs, events, profile completion guide, groups, messages |
| Alumni | `/directory` | Alumni directory, search, total alumni count |
| Alumni | `/jobs` | Job listings, opportunities, search |
| Alumni | `/profile` | Profile settings, personal info |
| Alumni | `/mentorship` | "Feature Unavailable" banner (tier-gated) |
| Alumni | `/groups` | "Feature Unavailable" banner (tier-gated) |
| Student | `/dashboard` | Welcome, dashboard |
| Student | `/directory` | Directory |
| Student | `/jobs` | Jobs |
| Student | `/profile` | Profile settings |
| Student | `/placement/drives` | Placement drives content |
| Employer | `/dashboard` | Dashboard, post job button |
| Employer | `/jobs` | Job listings |
| Employer | `/company/edit` | Company edit page or dashboard redirect |
| Admin | `/dashboard` | Admin dashboard, metrics, users |
| Admin | `/admin/users` | User management, pending approvals |
| Admin | `/admin/settings` | Admin settings |
| Admin | `/admin/worklist` | Worklist tasks |
| Admin | `/admin/messaging` | Messaging moderation |
| Super Admin | `/admin/support` | Support tickets, bugs & issues |
| Super Admin | `/admin/super-admin` | Super admin panel, impersonation |
| Placement Officer | `/dashboard` | Placement dashboard, companies, drives, reports |
| Placement Officer | `/admin/companies` | Companies CRM, add company |
| Placement Officer | `/admin/placement-drives` | Placement drives, new drive |

### Blocked Routes (Behavior Verified)

| Persona | Route | Observed Behavior |
|---------|-------|-------------------|
| Alumni | `/admin/users` | Dashboard content rendered; URL stays `/admin/users` (no redirect) |
| Alumni | `/admin/companies` | Dashboard content rendered; URL stays `/admin/companies` (no redirect) |
| Student | `/jobs/post` | Dashboard or feature-unavailable content |
| Student | `/admin/placement-drives` | Dashboard content rendered; URL stays on route |
| Employer | `/directory` | "Not Available for employer accounts" message |
| Employer | `/groups` | "Groups Not Available" message |
| Employer | `/mentorship` | "Feature Unavailable" or "Not Available" message |
| Admin | `/admin/support` | Redirected to `/dashboard` or access-denied |
| Placement Officer | `/admin/users` | "Feature Unavailable" banner; URL stays on route |
| Placement Officer | `/admin/settings` | "Feature Unavailable" banner; URL stays on route |
| Pending User | `/jobs` | Redirected to `/pending-approval` |
| Rejected User | `/dashboard` | Redirected to `/rejection` |

## UX/Route Guard Observations

| Observation | Severity | Notes |
|-------------|----------|-------|
| Blocked admin routes stay on original URL but render dashboard | P3 | User may not understand why they can't access the page; URL should change to `/dashboard` or `/access-denied` |
| Feature-unavailable routes stay on original URL | P3 | Better than redirect, but message should be clearer about why (tier vs role) |
| Alumni/Student mentorship/groups show "Feature Unavailable" | P2 | These features are tier-gated; unclear if this is expected for free-tier accounts or a configuration issue |
| Employer blocked routes show role-specific messages | Good | Clear UX for employer restrictions |
| Pending/Rejected users properly redirected | Good | Clear state pages |

---

**Evidence source:** Playwright UI route crawl with visible body assertions. No MCP SQL used as product proof.
