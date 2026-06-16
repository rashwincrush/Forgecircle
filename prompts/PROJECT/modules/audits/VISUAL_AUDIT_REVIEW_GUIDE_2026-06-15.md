# Visual Audit Review Guide
## 128 Screenshots Captured Across 5 Roles — Systematic Review Framework

**Date:** 2026-06-15
**Screenshots Location:** `docs/audits/screenshots/visual-audit/`
**Total Captured:** 128 screenshots (1 timeout on student/dashboard)
**Viewport:** Desktop Chrome 1280px width

---

## How to Use This Guide

1. Open each screenshot path listed below
2. Review against the **Persona Expectations** for that role/screen
3. Check against the **Common UI/UX Issues** checklist
4. Score each screen: **World-Class** / **Good** / **Needs Work** / **Critical**
5. Log findings in the provided template

---

## Screenshot Inventory by Role

### Public Pages (8 screenshots)
`docs/audits/screenshots/visual-audit/public/`
- `homepage.png` — Landing page
- `login.png` — Login form
- `register.png` — Registration form
- `forgot-password.png` — Password reset
- `terms.png` — Terms of Service
- `privacy.png` — Privacy Policy
- `help.png` — Help Center
- `contact.png` — Contact form

**Reviewer Persona:** First-time visitor, skeptic, mobile user
**Key Checks:**
- [ ] Hero section is compelling above the fold
- [ ] Login form has clear error states
- [ ] Registration role selection is obvious
- [ ] Footer has trust signals
- [ ] Mobile responsiveness (check at 375px)

---

### Super Admin — "Sovereign Priya" (35 screenshots)
`docs/audits/screenshots/visual-audit/super_admin/`

**Common Screens:**
| Screenshot | Persona Expectation | Key Check |
|------------|---------------------|-----------|
| `dashboard.png` | Mission control — everything at glance | System health widget, pending counts, alerts |
| `profile.png` | Same as alumni profile | Edit capability, admin badge |
| `directory.png` | Full directory with admin actions | Bulk actions visible, admin controls |
| `events-list.png` | All events with moderation tools | Edit/Delete visible on cards |
| `mentorship-hub.png` | Overview of all mentorships | Admin moderation tabs |
| `groups-list.png` | All groups with admin tools | Manage buttons visible |
| `messages.png` | Full messaging | No restrictions |
| `jobs-list.png` | All jobs with admin tools | Verify/Edit/Delete actions |
| `alumni-giving.png` | All campaigns with admin tools | Verify payments, manage campaigns |
| `news-list.png` | All news with admin tools | Edit/Delete/Schedule visible |

**Admin Console Screens:**
| Screenshot | Persona Expectation | Key Check |
|------------|---------------------|-----------|
| `admin-settings.png` | Platform controls | Feature flags, danger zone indicators |
| `admin-users.png` | User management table | Bulk actions, filters, role assignment |
| `admin-analytics.png` | Data visualization | Charts load, date ranges, exports |
| `admin-activity-logs.png` | Audit trail | Sortable, filterable, timestamp precision |
| `admin-csv.png` | Import/Export tools | File upload zone, validation feedback |
| `admin-data-tools.png` | Database utilities | Clear warnings, confirmation dialogs |
| `admin-verify.png` | Data verification queue | Progress indicators, batch actions |
| `admin-groups.png` | Group management | Member counts, activity status |
| `admin-email-templates.png` | Template editor | Preview mode, variables list |
| `admin-payments.png` | Payment verification | Receipt images, status badges |
| `admin-campaigns.png` | Campaign review | Approve/Reject with reason |
| `admin-messaging.png` | Message moderation | Reported messages, context view |
| `admin-feedback.png` | User feedback reports | Categorization, response status |
| `admin-insights.png` | Institutional analytics | Trends, comparisons, exports |
| `admin-support.png` | Ticket queue | SLA indicators, priority colors |
| `admin-mentor-approvals.png` | Mentor applications | Approve/Reject with feedback |
| `admin-events-moderation.png` | Event moderation | Flagged content, attendee lists |
| `admin-alumni-giving.png` | Giving admin | Campaign stats, donor lists |
| `admin-news.png` | News management | Draft/Published/Scheduled states |

**P0 Checks for Super Admin:**
- [ ] Dashboard shows pending approvals count prominently
- [ ] Every table has Export to CSV
- [ ] Destructive actions have confirmation dialogs
- [ ] Admin sidebar is visually distinct from user sidebar
- [ ] System health uses semantic colors (red/yellow/green)

---

### Admin — "Operational Arjun" (34 screenshots)
`docs/audits/screenshots/visual-audit/admin/`

Same routes as super_admin EXCEPT `admin-feedback.png` (super_admin only).

**Key Differentiator Checks:**
- [ ] Admin sees same UI as super_admin but without super_admin-only features
- [ ] Feedback report link is hidden or shows access denied
- [ ] Analytics are community-focused, not system-level

---

### Alumni — "Engaged Ananya" (17 screenshots)
`docs/audits/screenshots/visual-audit/alumni/`

| Screenshot | Persona Expectation | Key Check |
|------------|---------------------|-----------|
| `dashboard.png` | Personalized feed, upcoming events, messages, job alerts | Cards are rich, not just text lists |
| `profile.png` | Professional profile editor | Skills, experience, education sections |
| `profile-security.png` | Password, 2FA, sessions | Security indicators, last login |
| `directory.png` | Network discovery | Profile cards with mutual connections |
| `events-list.png` | Events I can attend | Registration CTA, my registrations |
| `mentorship-hub.png` | Find mentors + my mentorships | Tab switching is clear, mentor cards rich |
| `groups-list.png` | My groups + discover | Join buttons, member counts |
| `news-list.png` | Community news | Featured image, read time, category |
| `messages.png` | Conversations + chat | Unread badges, conversation previews |
| `jobs-list.png` | Internal job board | Company logos, apply buttons, save |
| `job-alerts.png` | Alert preferences | Frequency, criteria, delivery method |
| `my-applications.png` | Status tracking | Timeline visualization, status badges |
| `post-job.png` | Post a job for my company | Rich form, company auto-fill, preview |
| `alumni-giving.png` | Campaigns I can support | Progress bars, impact stories, donate CTA |
| `my-contributions.png` | My donation history | Tax receipts, dates, amounts, campaigns |
| `notifications-center.png` | All my notifications | Grouped by type, read/unread, actions |
| `notifications-settings.png` | Control what I receive | Granular toggles, channel selection |

**P0 Checks for Alumni:**
- [ ] Dashboard has "Getting Started" checklist for new users
- [ ] Mentorship request form has templates/goals guidance
- [ ] Job cards show company logo and key info at a glance
- [ ] Directory search has type-ahead and filters
- [ ] Messages show unread count prominently
- [ ] Alumni Giving has emotional impact imagery

---

### Student — "Aspiring Rahul" (13 screenshots)
`docs/audits/screenshots/visual-audit/student/`

| Screenshot | Persona Expectation | Key Check |
|------------|---------------------|-----------|
| `dashboard.png` | Career-focused, mentorship nudges | Recommended mentors, job alerts, events |
| `profile.png` | Student profile (less experience) | Education prominent, skills being built |
| `directory.png` | Find seniors from my major | Pre-filtered to relevant years |
| `events-list.png` | Career events, workshops | Entry-level friendly |
| `mentorship-hub.png` | Find mentors (mentee only) | "Student-friendly" filter, response times |
| `groups-list.png` | Student groups, class groups | Join friendly |
| `news-list.png` | Relevant news | Student-focused categories |
| `messages.png` | Messaging | No restrictions |
| `jobs-list.png` | Entry-level, internships | "Internship" tags prominent |
| `job-alerts.png` | Alerts for new grad roles | Criteria easy to set |
| `my-applications.png` | Application status tracker | Timeline: Applied -> Interview -> Offer |

**Key Difference from Alumni:**
- [ ] Cannot see "Post Job" — not in screenshot list (correct)
- [ ] Cannot see "Alumni Giving" — not in screenshot list (correct)
- [ ] Mentorship shows "Find Mentors" not "My Mentees" (correct)

---

### Employer — "Recruiter Sarah" (11 screenshots)
`docs/audits/screenshots/visual-audit/employer/`

| Screenshot | Persona Expectation | Key Check |
|------------|---------------------|-----------|
| `dashboard.png` | Jobs-focused, analytics | Active jobs, applications count, post CTA |
| `profile.png` | Company profile | Company info, logo, industry |
| `jobs-list.png` | Browse + manage | Post New Job CTA prominent |
| `job-alerts.png` | Manage alerts for candidates | (If applicable) |
| `post-job.png` | Create job posting | Rich text, preview, templates |
| `post-job-select.png` | Choose posting type | Clear options, guidance |
| `job-applications.png` | Review candidates | Sortable table, resume download, status |
| `edit-company.png` | Employer branding | Logo, description, website, culture |
| `messages.png` | Candidate communication | Conversation list |
| `notifications-center.png` | Application alerts | New applicant notifications |
| `pricing.png` | Plan information | (May not be relevant to employer flow) |

**Key Exclusions (Correct by Design):**
- [ ] NO `directory.png` — employer cannot access (correct)
- [ ] NO `events-list.png` — employer cannot access (correct)
- [ ] NO `mentorship-hub.png` — employer cannot access (correct)
- [ ] NO `groups-list.png` — employer cannot access (correct)
- [ ] NO `news-list.png` — employer cannot access (correct)
- [ ] NO `alumni-giving.png` — employer cannot access (correct)

**P0 Checks for Employer:**
- [ ] Dashboard is NOT cluttered with community features
- [ ] "Post a Job" is the primary CTA
- [ ] Application table has bulk actions (shortlist, reject)
- [ ] Candidate profile view is read-only

---

### Special States (5 screenshots)
`docs/audits/screenshots/visual-audit/states/`

| Screenshot | State | Key Check |
|------------|-------|-----------|
| `pending-approval.png` | User awaiting admin approval | Clear message, timeline, contact admin |
| `rejected.png` | User rejected | Explanation, appeal path, support contact |
| `employer-restricted-mentorship.png` | Employer tried /mentorship | Friendly redirect, alternative CTA (Jobs) |
| `employer-restricted-groups.png` | Employer tried /groups | Friendly redirect, alternative CTA (Events) |
| `employer-restricted-directory.png` | Employer tried /directory | Friendly redirect, explanation |

**P0 Checks:**
- [ ] Pending page does NOT show sidebar (prevents navigation to restricted areas)
- [ ] Rejected page has human-friendly explanation, not just "Access Denied"
- [ ] Employer restricted pages explain WHY with empathy ("Recruiters focus on jobs")

---

## Common UI/UX Issues Checklist (Apply to EVERY Screenshot)

### Visual Design
- [ ] **Color contrast** meets WCAG AA (4.5:1 for text, 3:1 for UI components)
- [ ] **Typography hierarchy** — H1, H2, H3 visually distinct, not just size
- [ ] **Spacing consistency** — padding, margins follow 8px grid system
- [ ] **Alignment** — elements align to invisible grid, no "almost aligned"
- [ ] **Empty states** — every list/table has designed empty state with CTA
- [ ] **Loading states** — skeletons preferred over spinners for content areas
- [ ] **Shadow/elevation** — consistent depth system (cards, modals, dropdowns)

### Navigation & Wayfinding
- [ ] **Active state** — sidebar shows WHERE user is (aria-current="page")
- [ ] **Breadcrumbs** — on nested screens (Admin console especially)
- [ ] **Back buttons** — on detail pages, modal flows
- [ ] **URL matches mental model** — `/mentorship?tab=find` vs legacy redirects

### Forms & Inputs
- [ ] **Label association** — every input has visible label
- [ ] **Placeholder vs Label** — placeholder is EXAMPLE, not label replacement
- [ ] **Error messages** — inline, specific, actionable (not just "Invalid input")
- [ ] **Required indicators** — asterisk or (required) label
- [ ] **Character counts** — on textareas with limits
- [ ] **Auto-save** — on long forms (event creation, job posting)

### Tables & Lists
- [ ] **Column alignment** — text left, numbers right, booleans center
- [ ] **Row hover** — subtle highlight on hover
- [ ] **Empty state** — designed, not just "No data"
- [ ] **Pagination** — visible, accessible, "show all" option
- [ ] **Sort indicators** — arrow icon showing current sort

### Buttons & Actions
- [ ] **Primary action** — one per screen, visually dominant
- [ ] **Destructive confirmation** — delete, reject, remove require confirmation
- [ ] **Disabled reason** — tooltip explains WHY button is disabled
- [ ] **Loading state** — button shows spinner, disabled during action
- [ ] **Success feedback** — toast or inline confirmation after action

### Accessibility
- [ ] **Focus indicators** — visible 2px outline on all interactive elements
- [ ] **Skip link** — "Skip to main content" on page load (check keyboard)
- [ ] **Alt text** — all images have meaningful alt text
- [ ] **ARIA labels** — icon buttons have aria-label
- [ ] **Color independence** — status not conveyed by color alone (icon + text)

### Responsive & Mobile
- [ ] **Touch targets** — minimum 44px on mobile screenshots
- [ ] **Text size** — readable at 320px width
- [ ] **Horizontal scroll** — NONE on any screen
- [ ] **Sidebar collapse** — mobile has hamburger menu

---

## Enterprise-Grade Red Flags

These are issues that would prevent enterprise adoption:

| Severity | Issue | Example |
|----------|-------|---------|
| **P0** | No audit trail on admin actions | Admin approves user — no log visible |
| **P0** | Bulk actions without confirmation | "Delete All" with single click |
| **P0** | PII exposed in URLs or UI | User ID in URL, email in dropdown |
| **P1** | No empty states | Blank page when no data |
| **P1** | Inconsistent button styles | Primary button different colors on different screens |
| **P1** | No loading states | Button click — nothing happens for 2 seconds |
| **P2** | Missing mobile optimization | Horizontal scroll on mobile viewport |
| **P2** | No keyboard navigation | Cannot Tab through form fields |
| **P2** | Poor error messages | "Error 500" instead of "Something went wrong, please try again" |
| **P3** | Inconsistent spacing | 16px margin on one card, 20px on another |

---

## Review Workflow for Human Reviewers

### Step 1: Role-Based Review (2 hours)
Pick one role, review all their screenshots against persona expectations.

### Step 2: Cross-Role Comparison (1 hour)
Compare the SAME screen across roles:
- `super_admin/dashboard.png` vs `alumni/dashboard.png` vs `employer/dashboard.png`
- Are they appropriately differentiated?
- Is employer dashboard stripped of community noise?

### Step 3: Admin Console Deep Dive (2 hours)
Review all 19 admin screenshots:
- Consistent layout patterns?
- Bulk actions everywhere?
- Confirmation dialogs on destructive actions?
- Audit trails visible?

### Step 4: Accessibility Audit (1 hour)
Use browser DevTools:
- Lighthouse accessibility score on each page
- Tab through entire page — can you reach everything?
- axe DevTools scan

### Step 5: Mobile Responsive Check (1 hour)
Use Playwright to re-capture at 375px and 768px viewports.

---

## Quick Wins (No New Features Needed)

Based on codebase analysis, these are likely visible issues:

1. **Sidebar active states** — Some routes don't highlight parent nav item
2. **Empty states** — Many modules may show "No data" text only
3. **Button consistency** — Different primary button colors across modules
4. **Form spacing** — Inconsistent padding between form fields
5. **Table headers** — Missing sort indicators or hover states
6. **Loading states** — Spinners instead of skeletons
7. **Error boundaries** — Generic error page, not module-specific
8. **Mobile sidebar** — Hamburger menu may not show all admin items

---

## Screenshot File Paths Reference

```
docs/audits/screenshots/visual-audit/
├── public/                    (8 screenshots)
├── super_admin/               (35 screenshots)
├── admin/                     (34 screenshots)
├── alumni/                    (17 screenshots)
├── student/                   (13 screenshots, 1 failed: dashboard)
├── employer/                  (11 screenshots)
└── states/                    (5 screenshots)
```

**Total: 128 of 129 captured successfully**

---

## Next Steps

1. **Human Review:** Use this guide to review each screenshot
2. **Score Each Screen:** World-Class / Good / Needs Work / Critical
3. **Prioritize:** Focus on P0/P1 issues first
4. **Create Issues:** Document each finding with screenshot reference
5. **Batch Fixes:** Group similar issues (e.g., "Fix all empty states")
6. **Re-capture:** After fixes, re-run this script to verify

---

*Generated: 2026-06-15*
*Methodology: Playwright automated screenshot capture + persona-based review framework*
*Coverage: 128 screenshots across 5 roles, 80+ routes, 11 modules*
