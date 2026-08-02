# Institute Owner — Admin Console

**Role:** `institute_owner`  
**Module:** `admin_console_enabled`  
**Access level:** `Full`  
**Home path:** `/super-admin-dashboard`

## Sub-modules to visit

- **Users** — `/admin/users`
- **Invite Users** — `/admin/invites`
- **Activity Logs** — `/admin/activity-logs`
- **Worklist** — `/admin/worklist`
- **Mentor Approvals** — `/admin/mentor-approvals`
- **Campaigns** — `/admin/campaigns`
- **Analytics** — `/admin/analytics`
- **Notification Analytics** — `/admin/notifications`
- **Insights** — `/admin/insights`
- **Data Verification** — `/admin/verify`
- **Data Tools** — `/admin/data-tools`
- **CSV Import/Export** — `/admin/csv`
- **Settings** — `/admin/settings`
- **Email Templates** — `/admin/email-templates`
- **Payments** — `/admin/payments`
- **Content Reports** — `/admin/reports`
- **Breach Report** — `/admin/breach`


## Live demo steps

1. Log in as `Institute Owner` (`institute_owner`).
2. Land on the role home: `/super-admin-dashboard`.
3. Navigate to `/admin/users` (via sidebar or direct URL).
4. Hold on the screen for **7 seconds** for the viewer.
5. If access level is `Full`, exercise the create / edit / manage CTA.
   If `Read`, scroll the list, use search/filters, and open a single row/detail.
6. Screenshot and record the final URL.
7. Return to the role home before the next module.


## UI/UX inspection checklist

- [ ] **Headings** — clear `h1`/`h2` hierarchy, no duplicate titles
- [ ] **Sidebar / nav** — only expected modules visible, no empty groups
- [ ] **Loading** — data appears within 3 seconds, skeleton shown if applicable
- [ ] **Empty state** — helpful message when no data exists
- [ ] **CTAs** — primary action visible, enabled, and clearly labeled
- [ ] **Forms** — inputs have labels/placeholders, validation messages work
- [ ] **Tables/cards** — data readable, sorting/pagination functional
- [ ] **Images** — have `alt` text and load without 404
- [ ] **Scroll / overflow** — no unexpected overflow at 1280×720
- [ ] **A11y** — focus states, `aria-label`, and roles present


## Console-error checkpoints

Watch the browser console and network tab while running this module:
- [ ] No `console.error` or `console.warn`
- [ ] No uncaught `pageerror` exceptions
- [ ] No HTTP 4xx/5xx responses
- [ ] No `requestfailed` events (CORS, timeout, net error)
- [ ] No `PGRST202` / `Could not find the function` errors
- [ ] No React key/re-render warnings


## Feature-catalog sub-features

- Routes: `/admin/worklist`, `/admin/analytics`, `/admin/users`, `/admin/activity-logs`, `/admin/settings` (+22 more)
- RPCs: `admin_update_profile_approval`, `admin_list_profiles_for_approval`, `admin_count_profiles_for_approval`, `admin_list_users_with_last_login`, `admin_toggle_active` (+9 more)
- Tables: `admin_actions`, `admin_analytics_audit_log`, `admin_deletion_audit_log`, `admin_impersonation_sessions`, `admin_narratives` (+5 more)



## If something breaks

1. Screenshot the broken state and copy the console stack trace.
2. Capture the failing RPC URL + HTTP status.
3. Use ForgeCircle MCP `execute_sql` to inspect the relevant table(s).
4. Check `role_permissions` for this role and the required permission.
5. If a permission is missing, prepare a migration and apply via MCP.
6. Re-run this module file's steps to verify.

