# Ashwin Manual Placement Acceptance Runbook

**Date:** 2026-06-25  
**Branch:** `local-source-of-truth-2026-06-25`  
**PR #4:** https://github.com/forgeashtechnologies-wq/Alumni-Standalone/pull/4

---

## 1. Environment Checklist

Before starting, verify:

| Item | Expected |
|------|----------|
| Branch checked out | `local-source-of-truth-2026-06-25` |
| Latest commit | `da35e482948393255854d36442fdde8c964d510f` or later on same branch |
| Local frontend command | `cd frontend && npm run start` |
| Base URL | `http://localhost:3000` |
| Supabase / MCP environment | Alumni-Standalone project (`sjksibkuxvduuuvakwqx`) — canonical for DB/runtime |
| Local Supabase | Not used for validation |
| Env files | Local `.env` / `.env.local` / `.env.e2e.local` contain MCP URL and canonical test password (not printed here) |
| No secrets printed | This runbook contains only email addresses, no passwords |

### Accounts to Use (email only)

| Role | Email |
|------|-------|
| Placement Officer | `placement.officer@forgecircle.in` |
| Student | `forgeashtech@gmail.com` |
| Employer | `forgeash83@gmail.com` |
| Alumni | `forgeash320@gmail.com` |

**Password:** Use the canonical test password from your local `frontend/.env.e2e.local` or `CANONICAL_TEST_PASSWORD`. Do not share or print it.

---

## 2. Placement Officer Manual Test

### Step 1 — Login

1. Open `http://localhost:3000/login`
2. Enter `placement.officer@forgecircle.in`
3. Enter the canonical test password
4. Click **Sign In**
5. **Expected:** Redirect to `/dashboard` and see "Placement Officer Dashboard"

### Step 2 — Dashboard Load

1. Wait for dashboard to load
2. **Expected:** No "Initializing..." spinner, no blank page, no error toast

### Step 3 — Placement Navigation Visibility

1. Look at the sidebar / main navigation
2. **Expected:** Placement-specific links visible (e.g., Companies, Placement Drives)
3. **Expected:** Admin-only links (Users, Payments, Super Admin) are **not** visible

### Step 4 — Companies Page

1. Click **Companies** (or navigate to `/admin/companies`)
2. **Expected:** Page loads, see company list or empty state
3. **Expected:** No "Access denied" message

### Step 5 — Create/View Company (if safe)

1. Click **Create Company** (if available)
2. Fill name, industry, location
3. Select verification status if required
4. Click **Submit**
5. **Expected:** Detail page loads with the new company name visible

### Step 6 — Placement Drives Page

1. Click **Placement Drives** (or navigate to `/admin/placement-drives`)
2. **Expected:** Page loads, see drives list or empty state

### Step 7 — Create/View Drive (if safe)

1. Click **Create Drive** (if available)
2. Fill title, academic year, season, drive type, select company
3. Click **Submit**
4. **Expected:** Drive detail page loads

### Step 8 — Link / Create Job (if current UI supports it)

1. On drive detail page, click **Create Job**
2. Fill job title, role, location, CTC, etc.
3. Click **Submit**
4. **Expected:** Job appears in the drive jobs table

### Step 9 — Eligibility Page

1. On drive detail page, click **Add Eligibility Rule** (or navigate to `/admin/eligibility`)
2. Fill criteria (e.g., department, min CGPA)
3. Click **Submit**
4. **Expected:** Rule appears in the eligibility list

### Step 10 — Applicants Page

1. On drive detail page, click **Applicants** or navigate to `/admin/placement-drives/:id/applicants`
2. **Expected:** Applicant list loads

### Step 11 — Interviews Page

1. On applicant detail, click **Schedule Interview** or navigate to interview section
2. Fill date/time/mode
3. Click **Submit**
4. **Expected:** Interview appears in the schedule

### Step 12 — Offers Page

1. On applicant detail, click **Create Offer** or navigate to offer section
2. Fill CTC, joining date, etc.
3. Click **Submit**
4. **Expected:** Offer appears with status pending/awaiting response

### Step 13 — Reports Page (if route exists)

1. Try navigating to `/admin/placement-reports`
2. **Expected one of:**
   - Page loads with placement report UI
   - "Feature Unavailable" or "Access denied" message
   - 404 if route does not exist

### Step 14 — Logout

1. Click **Logout**
2. **Expected:** Redirect to `/login`

---

## 3. Placement Officer Negative Manual Test

While logged in as `placement.officer@forgecircle.in`, try to access:

| Route | Expected Behavior |
|-------|---------------------|
| `/admin/users` | Access denied or redirect |
| `/admin/settings` | Access denied or redirect |
| `/admin/payments` | Access denied or redirect |
| `/admin/billing` | Access denied or redirect |
| `/admin/super-admin` | Access denied or redirect |
| `/admin/csv` | Access denied or redirect |
| `/admin/activity-logs` | Access denied or redirect |
| `/admin/data-tools` | Access denied or redirect |
| `/admin/verify` | Access denied or redirect |

**Pass criteria:** At least one of the following for each route:
- Redirect to `/dashboard` or `/login`
- "Access denied" / "Unauthorized" / "Not allowed" message visible
- Feature Unavailable banner
- Route path does not match the requested admin route

---

## 4. Student Manual Test

### Step 1 — Login

1. Open `http://localhost:3000/login`
2. Enter `forgeashtech@gmail.com`
3. Enter the canonical test password
4. Click **Sign In**
5. **Expected:** Redirect to `/dashboard` and see "Welcome back, Student User!"

### Step 2 — Dashboard

1. Wait for dashboard
2. **Expected:** "Job Portal" and "My Applications" links visible in nav

### Step 3 — Jobs / Placement Path

1. Click **Job Portal** (or navigate to `/jobs`)
2. **Expected:** Job list loads
3. Click a job card
4. **Expected:** Job detail page loads with Apply button

### Step 4 — Apply to Placement / Job (if safe)

1. On job detail page, click **Apply**
2. Fill any required fields (resume, cover letter)
3. Click **Submit**
4. **Expected:** Success toast or redirect to application status

### Step 5 — View Application Status

1. Click **My Applications** (or navigate to `/my-applications`)
2. **Expected:** List shows the applied job with status (applied, under review, etc.)

### Step 6 — Accept / Reject Offer (if safe test data exists)

1. If an offer exists, click **Accept Offer** or **Reject Offer**
2. **Expected:** Status updates and success toast appears

### Step 7 — Blocked from Placement Admin Routes

1. Try navigating to `/admin/companies` and `/admin/placement-drives`
2. **Expected:** Access denied or redirect

---

## 5. Employer / Alumni / Anonymous Spot Checks

| Actor | Action | Expected |
|-------|--------|----------|
| Employer (`forgeash83@gmail.com`) | Login, navigate to `/admin/placement-drives` | Access denied or redirect |
| Alumni (`forgeash320@gmail.com`) | Login, navigate to `/jobs` | Job Portal loads (student-facing route) |
| Alumni (`forgeash320@gmail.com`) | Navigate to `/admin/companies` | Access denied or redirect |
| Anonymous | Navigate to `/admin/placement-drives` | Redirect to `/login` or access denied |
| Anonymous | Navigate to `/jobs` | May see public jobs or redirect to login (depending on config) |

---

## 6. UX Checklist

During the manual run, verify:

| Check | Pass Criteria |
|-------|---------------|
| Buttons visible | All primary action buttons are visible and clickable |
| Forms understandable | Form labels and placeholders are clear |
| Validation errors readable | Invalid input shows clear error messages |
| Success states visible | Save/apply/accept shows a success toast or status change |
| Tables readable | Data tables have clear columns and rows |
| No blank pages | Every expected page renders content |
| No confusing admin labels | Placement officer does not see "Super Admin" or "Billing" labels in their nav |
| No broken nav | Navigation links work and highlight active page |
| No console errors (if checked) | Open browser DevTools Console; no fatal errors during placement flows |

---

## 7. Manual Verdict Options

At the end of the run, choose one:

| Verdict | Meaning |
|---------|---------|
| **ACCEPT_FOR_INTERNAL_DEMO** | All critical flows work. Placement officer and student paths are usable. Suitable for internal demo. |
| **ACCEPT_WITH_P2_POLISH** | Core flows work, but minor P2 gaps (report page, filtering, mobile, toasts) should be polished before external demo. |
| **HOLD_FOR_P1_FIX** | A P1 issue blocks the demo (e.g., placement officer cannot create drive, student cannot apply). Do not demo until fixed. |
| **BLOCKED** | Cannot complete manual run due to environment, auth, or data issues. Stop and report. |

---

## No Passwords Included

This runbook contains only email addresses. The canonical test password is stored in your local env files and is not printed here.
