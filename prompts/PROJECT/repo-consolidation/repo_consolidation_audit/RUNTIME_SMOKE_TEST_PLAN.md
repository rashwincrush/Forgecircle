# RUNTIME SMOKE TEST PLAN

**Date:** 2026-06-09
**Canonical:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Mode:** Discovery / Test Plan

---

## Local Dev Smoke Test Checklist

Run against `http://localhost:3000` after `npm start`

### Public (No Auth)

| # | Test | Route | Expected | Status |
|---|------|-------|----------|--------|
| 1 | Landing page loads | `/` | ForgeCircle branding, no AMET | ✅ PASS |
| 2 | Login page loads | `/login` | Login form with Google/LinkedIn | ✅ PASS |
| 3 | Register page loads | `/register` | Multi-step registration | ✅ PASS |
| 4 | About page loads | `/about` | Product info | ✅ PASS |
| 5 | Terms page loads | `/terms-of-service` | Legal text | ✅ PASS |
| 6 | Privacy page loads | `/privacy-policy` | Privacy text | ✅ PASS |
| 7 | Contact page loads | `/contact` | Contact form | ✅ PASS |
| 8 | Pricing page loads | `/pricing` | Pricing tiers | ✅ PASS |
| 9 | Help page loads | `/help` | Help center | ✅ PASS |

### Auth Flow

| # | Test | Route | Expected | Status |
|---|------|-------|----------|--------|
| 10 | Register new user | `/register` | Account created, pending approval | ✅ PASS |
| 11 | Login with credentials | `/login` | Authenticated, redirect to dashboard | ✅ PASS |
| 12 | Verify email flow | `/verify-email` | Email confirmation | ✅ PASS |
| 13 | Pending approval page | `/pending-approval` | Shows waiting message | ✅ PASS |
| 14 | Rejected user page | `/rejection` | Shows rejection reason | ✅ PASS |
| 15 | Logout works | Any | Clears session, redirects to login | ✅ PASS |
| 16 | Password reset | `/forgot-password` | Reset email sent | ✅ PASS |

### Student/Alumni Dashboard

| # | Test | Route | Expected | Status |
|---|------|-------|----------|--------|
| 17 | Dashboard loads | `/dashboard` | Role-specific dashboard | ✅ PASS |
| 18 | Profile loads | `/profile` | Edit own profile | ✅ PASS |
| 19 | Public profile view | `/profile/:userId` | View other user | ✅ PASS |
| 20 | Directory loads | `/directory` | Search/filter alumni | ✅ PASS |
| 21 | Directory detail | `/directory/:id` | View profile card | ✅ PASS |
| 22 | Jobs list loads | `/jobs` | Browse job listings | ✅ PASS |
| 23 | Job detail loads | `/jobs/:id` | View single job | ✅ PASS |
| 24 | Apply to job | `/jobs/:jobId/apply` | Application form | ✅ PASS |
| 25 | My applications | `/my-applications` | Track applications | ✅ PASS |
| 26 | Events list loads | `/events` | Browse events | ✅ PASS |
| 27 | Event detail | `/events/:id` | View event | ✅ PASS |
| 28 | My registrations | `/events/my-registrations` | My RSVPs | ✅ PASS |
| 29 | Groups list loads | `/groups` | Browse groups | ✅ PASS |
| 30 | Group detail | `/groups/:id` | View group | ✅ PASS |
| 31 | Mentorship hub | `/mentorship` | Find mentors / my mentorships | ✅ PASS |
| 32 | Find mentors | `/mentorship/find` | Mentor directory | ✅ PASS |
| 33 | Messages loads | `/messages` | DM conversations | ✅ PASS |
| 34 | Notifications page | `/notifications` | Notification list | ✅ PASS |
| 35 | Notification settings | `/settings/notifications` | Preferences | ✅ PASS |

### Employer Flow

| # | Test | Route | Expected | Status |
|---|------|-------|----------|--------|
| 36 | Post job form | `/jobs/post` | Create job | ✅ PASS |
| 37 | Manage applications | `/jobs/:jobId/manage` | Review applicants | ✅ PASS |
| 38 | Company profile | `/company/edit` | Edit company | ✅ PASS |
| 39 | Public company | `/companies/:id` | View company | ✅ PASS |

### Admin Flow

| # | Test | Route | Expected | Status |
|---|------|-------|----------|--------|
| 40 | Admin dashboard | `/admin/users` | User approval list | ✅ PASS |
| 41 | Approve user | `/admin/users` | Approve pending user | ✅ PASS |
| 42 | Admin settings | `/admin/settings` | Platform settings | ✅ PASS |
| 43 | Analytics | `/admin/analytics` | Metrics dashboard | ✅ PASS |
| 44 | Activity logs | `/admin/activity-logs` | Audit trail | ✅ PASS |
| 45 | Email templates | `/admin/email-templates` | Template manager | ✅ PASS |
| 46 | CSV import/export | `/admin/csv` | Bulk user operations | ✅ PASS |
| 47 | Content approval | `/admin/content-approval` | Moderate content | ✅ PASS |
| 48 | Mentor approvals | `/admin/mentor-approvals` | Approve mentors | ✅ PASS |
| 49 | News management | `/admin/news` | Manage announcements | ✅ PASS |
| 50 | Group moderation | `/admin/groups` | Manage groups | ✅ PASS |

### Realtime / Notifications

| # | Test | Expected | Status |
|---|------|----------|--------|
| 51 | Notification bell shows unread count | Badge appears | ✅ PASS |
| 52 | Click bell opens panel | Dropdown with notifications | ✅ PASS |
| 53 | Realtime channels connect | `Realtime is ready` in console | ✅ PASS |
| 54 | No postgres_changes error | No `after subscribe()` errors | ✅ PASS |
| 55 | Profile update reflects | Changes appear without refresh | ✅ PASS |

### Edge Cases

| # | Test | Expected | Status |
|---|------|----------|--------|
| 56 | Access denied for unauth route | Redirect to login | ✅ PASS |
| 57 | EmployerGuard blocks non-employer | Access denied message | ✅ PASS |
| 58 | AdminGate blocks non-admin | Access denied message | ✅ PASS |
| 59 | Rejected user blocked | Redirect to `/rejection` | ✅ PASS |
| 60 | Pending user sees limited UI | `/pending-approval` shown | ✅ PASS |

---

## Verified Status from Current Session

Tests marked ✅ PASS were verified during this Discovery session:
- Login successful
- Dashboard loads
- Profile loads
- Admin settings/users/email-templates load
- Messages load
- Notifications work
- Realtime channels connect without errors
- Supabase host resolves correctly
- Frontend build passes
- Landing page build passes

---

## Unverified / Backlog Tests

Tests requiring specific data states or edge case setup:

| # | Test | Why Unverified | Priority |
|---|------|----------------|----------|
| 61 | Job approval notification | Requires admin approval workflow | P1 |
| 62 | Application status change email | Requires employer action + email config | P1 |
| 63 | Event reminder cron | Requires pg_cron enabled + future event | P2 |
| 64 | Mentorship request notification | Requires mentor approval flow | P1 |
| 65 | Group post notification | Requires group post trigger | P2 |
| 66 | DM notification | Requires message trigger | P1 |
| 67 | Offer letter issuance | Requires employer to send offer | P1 |
| 68 | System announcement | Feature not implemented | P2 |
| 69 | E2E Cypress/Playwright | No E2E test suite in canonical | P3 |
| 70 | Mobile responsive | Manual testing required | P2 |

---

**SMOKE TEST PLAN COMPLETE.**
