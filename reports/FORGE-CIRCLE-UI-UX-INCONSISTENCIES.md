# ForgeCircle UI Discovery — UI/UX Inconsistencies

**Scope:** Visual and accessibility issues observed during role-based UI exploration.
**Environment:** Local dev server (http://localhost:3000)
**Generated:** 2026-07-11T17:52:48.047Z

## Global Accessibility Issue

Every probed page emits the same axe-core/React warning:

```
Fix any of the following:
  Some page content is not contained by landmarks
```

**Impact:** Screen-reader users cannot navigate by landmark regions; this likely originates from the main layout wrapper missing `<main>`, `<nav>`, `<aside>`, or aria-role landmarks.

**Evidence:** Present in console logs of all 6 role discovery runs. See screenshot evidence in `reports/tmp/discovery/screenshots/`.

## Per-Role UI/UX Findings

### super_admin (ashwinproject2024@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__dashboard.png](./tmp/discovery/screenshots/super_admin__dashboard.png)

#### Admin Worklist — `/admin/worklist`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_worklist.png](./tmp/discovery/screenshots/super_admin__admin_worklist.png)

#### Admin Users — `/admin/users`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_users.png](./tmp/discovery/screenshots/super_admin__admin_users.png)

#### Admin Analytics — `/admin/analytics`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_analytics.png](./tmp/discovery/screenshots/super_admin__admin_analytics.png)

#### Admin Invites — `/admin/invites`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_invites.png](./tmp/discovery/screenshots/super_admin__admin_invites.png)

#### Admin Activity Logs — `/admin/activity-logs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_activity_logs.png](./tmp/discovery/screenshots/super_admin__admin_activity_logs.png)

#### Admin Data Verification — `/admin/verify`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_data_verification.png](./tmp/discovery/screenshots/super_admin__admin_data_verification.png)

#### Admin Data Tools — `/admin/data-tools`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_data_tools.png](./tmp/discovery/screenshots/super_admin__admin_data_tools.png)

#### Admin CSV Import/Export — `/admin/csv`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_csv_import_export.png](./tmp/discovery/screenshots/super_admin__admin_csv_import_export.png)

#### Admin Mentor Approvals — `/admin/mentor-approvals`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_mentor_approvals.png](./tmp/discovery/screenshots/super_admin__admin_mentor_approvals.png)

#### Admin Groups — `/admin/groups`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_groups.png](./tmp/discovery/screenshots/super_admin__admin_groups.png)

#### Admin News — `/admin/news`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_news.png](./tmp/discovery/screenshots/super_admin__admin_news.png)

#### Admin Event Moderation — `/admin/events/moderation`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_event_moderation.png](./tmp/discovery/screenshots/super_admin__admin_event_moderation.png)

#### Admin Email Templates — `/admin/email-templates`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_email_templates.png](./tmp/discovery/screenshots/super_admin__admin_email_templates.png)

#### Admin Notification Analytics — `/admin/notifications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_notification_analytics.png](./tmp/discovery/screenshots/super_admin__admin_notification_analytics.png)

#### Admin Messaging — `/admin/messaging`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_messaging.png](./tmp/discovery/screenshots/super_admin__admin_messaging.png)

#### Admin Payments — `/admin/payments`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_payments.png](./tmp/discovery/screenshots/super_admin__admin_payments.png)

#### Admin Campaigns — `/admin/campaigns`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_campaigns.png](./tmp/discovery/screenshots/super_admin__admin_campaigns.png)

#### Admin Alumni Giving — `/admin/alumni-giving`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_alumni_giving.png](./tmp/discovery/screenshots/super_admin__admin_alumni_giving.png)

#### Admin Insights — `/admin/insights`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_insights.png](./tmp/discovery/screenshots/super_admin__admin_insights.png)

#### Admin Settings — `/admin/settings`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_settings.png](./tmp/discovery/screenshots/super_admin__admin_settings.png)

#### Admin Breach Report — `/admin/breach`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_breach_report.png](./tmp/discovery/screenshots/super_admin__admin_breach_report.png)

#### Admin Bugs & Issues — `/admin/support`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__admin_bugs___issues.png](./tmp/discovery/screenshots/super_admin__admin_bugs___issues.png)

#### Jobs — `/jobs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__jobs.png](./tmp/discovery/screenshots/super_admin__jobs.png)

#### Events — `/events`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__events.png](./tmp/discovery/screenshots/super_admin__events.png)

#### Directory — `/directory`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryMetricCards 
    at DirectoryMetricCards (http://localhost:3000/src/components/Directory/DirectoryMetricCards.jsx:19:33)
    at div
    at E
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryFilterPanel 
    at DirectoryFilterPanel (http://localhost:3000/src/components/Directory/DirectoryFilterPanel.jsx:22:3)
    at div
    at as
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryGrid 
    at DirectoryGrid (http://localhost:3000/src/components/Directory/DirectoryGrid.jsx:24:26)
    at section
    at div
    at div
   

**Screenshot:** [super_admin__directory.png](./tmp/discovery/screenshots/super_admin__directory.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__profile.png](./tmp/discovery/screenshots/super_admin__profile.png)

#### Notifications — `/notifications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__notifications.png](./tmp/discovery/screenshots/super_admin__notifications.png)

#### Messages — `/messages`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [super_admin__messages.png](./tmp/discovery/screenshots/super_admin__messages.png)

### admin (rashwin.kumar0120@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__dashboard.png](./tmp/discovery/screenshots/admin__dashboard.png)

#### Admin Worklist — `/admin/worklist`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_worklist.png](./tmp/discovery/screenshots/admin__admin_worklist.png)

#### Admin Users — `/admin/users`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_users.png](./tmp/discovery/screenshots/admin__admin_users.png)

#### Admin Analytics — `/admin/analytics`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_analytics.png](./tmp/discovery/screenshots/admin__admin_analytics.png)

#### Admin Invites — `/admin/invites`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_invites.png](./tmp/discovery/screenshots/admin__admin_invites.png)

#### Admin Data Verification — `/admin/verify`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_data_verification.png](./tmp/discovery/screenshots/admin__admin_data_verification.png)

#### Admin Mentor Approvals — `/admin/mentor-approvals`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_mentor_approvals.png](./tmp/discovery/screenshots/admin__admin_mentor_approvals.png)

#### Admin Event Moderation — `/admin/events/moderation`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_event_moderation.png](./tmp/discovery/screenshots/admin__admin_event_moderation.png)

#### Admin Bugs & Issues — `/admin/support`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__admin_bugs___issues.png](./tmp/discovery/screenshots/admin__admin_bugs___issues.png)

#### Jobs — `/jobs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__jobs.png](./tmp/discovery/screenshots/admin__jobs.png)

#### Post Job — `/jobs/post`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__post_job.png](./tmp/discovery/screenshots/admin__post_job.png)

#### Events — `/events`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__events.png](./tmp/discovery/screenshots/admin__events.png)

#### Directory — `/directory`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryMetricCards 
    at DirectoryMetricCards (http://localhost:3000/src/components/Directory/DirectoryMetricCards.jsx:19:33)
    at div
    at E
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryFilterPanel 
    at DirectoryFilterPanel (http://localhost:3000/src/components/Directory/DirectoryFilterPanel.jsx:22:3)
    at div
    at as
- Console warning/error: Warning: %s: Support for defaultProps will be removed from function components in a future major release. Use JavaScript default parameters instead.%s DirectoryGrid 
    at DirectoryGrid (http://localhost:3000/src/components/Directory/DirectoryGrid.jsx:24:26)
    at section
    at div
    at div
   

**Screenshot:** [admin__directory.png](./tmp/discovery/screenshots/admin__directory.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__profile.png](./tmp/discovery/screenshots/admin__profile.png)

#### Groups — `/groups`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__groups.png](./tmp/discovery/screenshots/admin__groups.png)

#### News — `/news`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [admin__news.png](./tmp/discovery/screenshots/admin__news.png)

### alumni (forgeash320@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__dashboard.png](./tmp/discovery/screenshots/alumni__dashboard.png)

#### Directory — `/directory`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__directory.png](./tmp/discovery/screenshots/alumni__directory.png)

#### Bookmarks — `/directory?view=bookmarks`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__bookmarks.png](./tmp/discovery/screenshots/alumni__bookmarks.png)

#### Connections — `/directory?view=connections`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__connections.png](./tmp/discovery/screenshots/alumni__connections.png)

#### Jobs — `/jobs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__jobs.png](./tmp/discovery/screenshots/alumni__jobs.png)

#### My Applications — `/my-applications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__my_applications.png](./tmp/discovery/screenshots/alumni__my_applications.png)

#### Job Alerts — `/jobs/alerts`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__job_alerts.png](./tmp/discovery/screenshots/alumni__job_alerts.png)

#### Post Job — `/jobs/post`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__post_job.png](./tmp/discovery/screenshots/alumni__post_job.png)

#### Manage Postings — `/jobs/manage`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__manage_postings.png](./tmp/discovery/screenshots/alumni__manage_postings.png)

#### Mentorship — `/mentorship`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__mentorship.png](./tmp/discovery/screenshots/alumni__mentorship.png)

#### Events — `/events`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__events.png](./tmp/discovery/screenshots/alumni__events.png)

#### RSVP — `/events?view=rsvp`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__rsvp.png](./tmp/discovery/screenshots/alumni__rsvp.png)

#### Groups — `/groups`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__groups.png](./tmp/discovery/screenshots/alumni__groups.png)

#### News — `/news`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__news.png](./tmp/discovery/screenshots/alumni__news.png)

#### Alumni Giving — `/alumni-giving`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__alumni_giving.png](./tmp/discovery/screenshots/alumni__alumni_giving.png)

#### My Contributions — `/alumni-giving/my-contributions`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__my_contributions.png](./tmp/discovery/screenshots/alumni__my_contributions.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__profile.png](./tmp/discovery/screenshots/alumni__profile.png)

#### Resume & Job Prefs — `/profile/resume`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__resume___job_prefs.png](./tmp/discovery/screenshots/alumni__resume___job_prefs.png)

#### Messages — `/messages`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [alumni__messages.png](./tmp/discovery/screenshots/alumni__messages.png)

### student (forgeashtech@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__dashboard.png](./tmp/discovery/screenshots/student__dashboard.png)

#### Directory — `/directory`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__directory.png](./tmp/discovery/screenshots/student__directory.png)

#### Jobs — `/jobs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__jobs.png](./tmp/discovery/screenshots/student__jobs.png)

#### My Applications — `/my-applications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__my_applications.png](./tmp/discovery/screenshots/student__my_applications.png)

#### Job Alerts — `/jobs/alerts`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__job_alerts.png](./tmp/discovery/screenshots/student__job_alerts.png)

#### Browse Drives — `/placement/drives`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__browse_drives.png](./tmp/discovery/screenshots/student__browse_drives.png)

#### Placement Profile — `/placement/profile`

**Issues:**
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.61 (foreground color: #64748b, background color: #111b2e, font size: 7.5pt (10px), font weight: normal). Expected contrast ratio of 4.5:1
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.09 (foreground color: #64748b, background color: #1b2840, font size: 6.8pt (9px), font weight: normal). Expected contrast ratio of 4.5:1
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.71 (foreground color: #0d9488, background color: #fefeff, font size: 7.5pt (10px), font weight: normal). Expected contrast ratio of 4.5:1

**Screenshot:** [student__placement_profile.png](./tmp/discovery/screenshots/student__placement_profile.png)

#### Application Status — `/placement/status`

**Issues:**
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.61 (foreground color: #64748b, background color: #111b2e, font size: 7.5pt (10px), font weight: normal). Expected contrast ratio of 4.5:1
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.09 (foreground color: #64748b, background color: #1b2840, font size: 6.8pt (9px), font weight: normal). Expected contrast ratio of 4.5:1
- Console warning/error: Fix any of the following:
  Element has insufficient color contrast of 3.71 (foreground color: #0d9488, background color: #fefeff, font size: 7.5pt (10px), font weight: normal). Expected contrast ratio of 4.5:1

**Screenshot:** [student__application_status.png](./tmp/discovery/screenshots/student__application_status.png)

#### Mentorship — `/mentorship`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__mentorship.png](./tmp/discovery/screenshots/student__mentorship.png)

#### Events — `/events`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__events.png](./tmp/discovery/screenshots/student__events.png)

#### Groups — `/groups`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__groups.png](./tmp/discovery/screenshots/student__groups.png)

#### News — `/news`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__news.png](./tmp/discovery/screenshots/student__news.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__profile.png](./tmp/discovery/screenshots/student__profile.png)

#### Resume & Job Prefs — `/profile/resume`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__resume___job_prefs.png](./tmp/discovery/screenshots/student__resume___job_prefs.png)

#### Messages — `/messages`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [student__messages.png](./tmp/discovery/screenshots/student__messages.png)

### employer (forgeash83@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__dashboard.png](./tmp/discovery/screenshots/employer__dashboard.png)

#### Company Profile — `/company`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__company_profile.png](./tmp/discovery/screenshots/employer__company_profile.png)

#### Hiring Team — `/company/team`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__hiring_team.png](./tmp/discovery/screenshots/employer__hiring_team.png)

#### Applicants Pipeline — `/jobs/applicants`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__applicants_pipeline.png](./tmp/discovery/screenshots/employer__applicants_pipeline.png)

#### Applications Tracking — `/jobs/applications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__applications_tracking.png](./tmp/discovery/screenshots/employer__applications_tracking.png)

#### Post Job — `/jobs/post`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__post_job.png](./tmp/discovery/screenshots/employer__post_job.png)

#### Manage Postings — `/jobs/manage`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__manage_postings.png](./tmp/discovery/screenshots/employer__manage_postings.png)

#### Offers — `/jobs/offers`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__offers.png](./tmp/discovery/screenshots/employer__offers.png)

#### Saved Drafts — `/jobs/drafts`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__saved_drafts.png](./tmp/discovery/screenshots/employer__saved_drafts.png)

#### Messages — `/messages`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__messages.png](./tmp/discovery/screenshots/employer__messages.png)

#### Hosted Events — `/events/hosted`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__hosted_events.png](./tmp/discovery/screenshots/employer__hosted_events.png)

#### Events Discover — `/events`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__events_discover.png](./tmp/discovery/screenshots/employer__events_discover.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__profile.png](./tmp/discovery/screenshots/employer__profile.png)

#### Notifications — `/notifications`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [employer__notifications.png](./tmp/discovery/screenshots/employer__notifications.png)

### placement_officer (forgeashtech924@gmail.com)

#### Dashboard — `/dashboard`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__dashboard.png](./tmp/discovery/screenshots/placement_officer__dashboard.png)

#### Placement Companies — `/admin/companies`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__placement_companies.png](./tmp/discovery/screenshots/placement_officer__placement_companies.png)

#### Placement Drives — `/admin/placement-drives`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__placement_drives.png](./tmp/discovery/screenshots/placement_officer__placement_drives.png)

#### Placement Reports — `/admin/outcomes`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__placement_reports.png](./tmp/discovery/screenshots/placement_officer__placement_reports.png)

#### Placement Referrals — `/admin/placement-referrals`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__placement_referrals.png](./tmp/discovery/screenshots/placement_officer__placement_referrals.png)

#### Browse Drives — `/placement/drives`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__browse_drives.png](./tmp/discovery/screenshots/placement_officer__browse_drives.png)

#### Placement Profile — `/placement/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__placement_profile.png](./tmp/discovery/screenshots/placement_officer__placement_profile.png)

#### Jobs — `/jobs`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__jobs.png](./tmp/discovery/screenshots/placement_officer__jobs.png)

#### Directory — `/directory`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__directory.png](./tmp/discovery/screenshots/placement_officer__directory.png)

#### Profile — `/profile`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__profile.png](./tmp/discovery/screenshots/placement_officer__profile.png)

#### Messages — `/messages`

**Issues:**
- axe-core accessibility error: page content is not contained by landmarks

**Screenshot:** [placement_officer__messages.png](./tmp/discovery/screenshots/placement_officer__messages.png)

## Sidebar & Navigation Inconsistencies

- **Sidebar badge numbers:** Hardcoded-looking counts (e.g., HOME 2, ALUMNI DIRECTORY 3, OPPORTUNITIES 5) appear consistently. Their source is unclear and may confuse users if not tied to live data.
- **Admin Console item count (26):** The Admin Console group shows `26` items, but the sidebar renders a large flat list that may exceed viewport height on smaller screens.
- **Mixed terminology:** `Bugs & Issues`, `Breach Report`, `Feedback Reports`, and `Support` are related concepts split across admin nav; their scopes overlap visually.
- **Feature Coverage / Packages:** Under `SELECTED ROLE` for Super Admin, `Feature Coverage` and `Packages` appear as nav-like items but do not behave as primary modules.
- **Employer sidebar split:** Employer messaging appears both inside a collapsed `Admin Tools` group and as a standalone `Messaging` leaf, creating visual duplication.
## Cross-Functional Visual Observations

- **Empty states:** Many screens (`/admin/invites`, `/alumni-giving`, `/my-applications`, `/messages`) show empty-state placeholders. Verify consistent iconography, CTA buttons, and copy tone across roles.
- **Dashboard cards:** Metric cards and action prompts are present for all roles but content/permissions differ; ensure role-specific cards do not leak admin-only actions to non-admin roles.
- **Loading states:** Some routes show spinners before rendering; the global landmark issue may cause focus loss during load.

---

## Lifecycle Testing UI/UX Findings (2026-07-12)

**Method:** Real-world lifecycle testing via Playwright — multi-step workflows with real form fills, button clicks, and toast detection across all 6 roles.

### LU-01: MUI Date Input Inconsistency — Deadline Field

**Component:** `Jobs/PostJob.js` — `input[name="deadline"]`
**Severity:** P0

The MUI TextField with `type="date"` for the Application Deadline field does not accept programmatic input via Playwright's `.fill()` method. The React state (`formData.deadline`) is not updated, causing `validateFullForm()` to fail with "Application deadline is required."

**UX Impact:** If this also affects manual user interaction (e.g., users who type the date instead of using the date picker), employers would be unable to post jobs. Need to verify with manual testing.

**Recommendation:** Verify the MUI date picker's `onChange` handler fires correctly for all input methods. Consider using `inputValue` approach or `keyboard.type()` in tests.

---

### LU-02: Profile Page — Silent Loading Failure

**Component:** `Auth/Profile.js`
**Severity:** P0

The Profile page at `/profile` loads the page shell (sidebar, header) but the form content never renders for alumni and student roles. No loading spinner, no error message, no empty state — just a blank content area. The user has no indication of what went wrong.

**UX Impact:** Users navigating to their profile see a blank page with no feedback. They cannot edit their profile information.

**Recommendation:** Add a loading state, error boundary, or permission denied message. Investigate whether the Profile component is stuck in a data-fetching loop or failing a permission check silently.

---

### LU-03: Group Creation Page — Silent Loading Failure

**Component:** `Groups/CreateGroup.js`
**Severity:** P0

Similar to LU-02, the group creation page at `/groups/create` shows only the sidebar for the alumni role. No form, no error, no loading indicator.

**UX Impact:** Alumni cannot create groups and have no indication why the form isn't appearing.

**Recommendation:** Add loading/error states. Verify the `groups_enabled` feature flag and permissions.

---

### LU-04: Mentor Registration — No Submit Feedback

**Component:** `Mentorship/MentorRegistrationForm.js`
**Severity:** P1

After clicking "Save Mentor Profile", the page redirects to the dashboard with no visible toast notification. The user has no idea whether their mentor profile was saved successfully or if an error occurred.

**UX Impact:** Users submit the form and are redirected without confirmation. This creates uncertainty and may lead to duplicate submissions.

**Recommendation:** Ensure `notification.showSuccess()` renders a visible toast. Verify the custom toast component has proper `role="status"` attributes for accessibility. Consider using standard `toast.success()` instead of `toast.custom()`.

---

### LU-05: Toast Notification Detection — Custom Toasts Lack Accessibility Attributes

**Component:** `common/NotificationCenter.js`
**Severity:** P1

The NotificationCenter uses `toast.custom()` which renders custom divs without `role="status"` attributes. Standard `react-hot-toast` calls (`toast.success()`, `toast.error()`) do include `role="status"`, but the custom notifications from NotificationCenter do not.

**UX Impact:** Screen reader users cannot detect custom toast notifications. Automated testing tools cannot detect them either.

**Evidence:** The mentor registration form uses `notification.showSuccess()` which calls `toast.custom()` — no `[role="status"]` element was detected during testing.

**Recommendation:** Add `role="status"` and `aria-live="polite"` to custom toast components in NotificationCenter.

---

### LU-06: Job Details — Inconsistent Apply Button Presence

**Component:** `Jobs/JobDetailsInApp.jsx`, `Jobs/JobListingsPage.js`
**Severity:** P1

Different jobs show different apply UI:
- In-app jobs: Show "Apply" button that opens ApplyDialog
- Quick-link jobs: Show "Apply Externally" or "View Instructions" instead
- Already-applied jobs: Apply button may be hidden

The student test clicked "View details" on a job that didn't have an Apply button, while a previous run on a different job did show the Apply button.

**UX Impact:** Students may be confused when some jobs have Apply buttons and others don't. The visual distinction between in-app and quick-link jobs isn't clear enough.

**Recommendation:** Add a clear visual indicator (badge/icon) on job cards showing whether it's an in-app application or external link. Ensure the job details page clearly explains the application method.

---

### LU-07: Event Details — RSVP Button Visibility

**Component:** `Events/EventDetail.js`
**Severity:** P1

The RSVP button (`[data-testid="event-rsvp-button"]`) was not found on the event details page for the student role. This may be because:
- The event was in the past
- The event requires registration approval
- The RSVP button is conditionally rendered based on event status

**UX Impact:** Students may not be able to RSVP to events if the button is hidden. No explanation is given for why RSVP isn't available.

**Recommendation:** If RSVP is unavailable, show a message explaining why (e.g., "This event has passed", "Registration is closed", "This event requires approval").

---

### LU-08: Messaging — No Visible Compose Entry Point

**Component:** `Messages/MessagingSystem.js`
**Severity:** P1

The messaging page loads but no "New Message" or "Compose" button is visible. The UI may require selecting from an existing conversation list or navigating to a contact's profile first.

**UX Impact:** Users cannot easily start new conversations from the messaging page. The entry point for new conversations is unclear.

**Recommendation:** Add a visible "New Message" or "Start Conversation" button. If the pattern is to select from a contact list, make that more prominent.

---

### LU-09: Alumni Directory — Search Not Loading

**Component:** `Directory/AlumniDirectory.js`
**Severity:** P1

The alumni directory at `/directory` doesn't load the search input for the student role. The page shows only the sidebar.

**UX Impact:** Students cannot search for alumni, blocking the networking lifecycle.

**Recommendation:** Verify the `directory_enabled` feature flag and data loading. Add a loading state or error message if the directory fails to load.

---

### LU-10: Admin Approval Dashboards — Empty States Need Improvement

**Components:** `Admin/UserApprovalDashboard.js`, `Mentorship/AdminMentorApprovals.js`
**Severity:** P2

When there are no pending users or mentors, the approval dashboards show no actionable content. The "No pending users" or similar empty state message may not be clear enough.

**UX Impact:** Admins may think the page is broken rather than empty.

**Recommendation:** Add clear empty-state messages with icons and explanatory text (e.g., "No pending approvals — all users are reviewed").

---

### Lifecycle Test Evidence

**Screenshots:** `reports/tmp/discovery/screenshots/` — named `{role}__{lifecycle}__{step}.png`
**Logs:** `reports/tmp/discovery/lifecycle-*.log`
**Results JSON:** `reports/tmp/discovery/lifecycle-results.json`

