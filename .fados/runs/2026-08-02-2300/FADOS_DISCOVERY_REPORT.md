# FADOS Discovery Report — P3 Sidebar Permission Hardening (CIRCLE-1265)

## Target
Replace `access:all` in sidebar navigation with granular canonical permission strings.

## Current State

### `access:all` Legacy Mapping
`access:all` maps to 6 canonical permissions:
- `admin.console.access`
- `admin.console.manage_settings`
- `platform.tenants.manage`
- `tenant.settings.manage`
- `tenant.members.manage`
- `tenant.placement.manage`

### Files Using `access:all` (45 matches across 7 files)

| File | Matches | Purpose |
|---|---|---|
| `sidebarNav.js` | 21 | Sidebar navigation items |
| `authUtils.js` | 8 | Role-to-permission helper functions |
| `AdminSettings.js` | 5 | Settings tab permissions |
| `ProtectedRoute.js` | 3 | Route guard fallback |
| `roles.test.js` | 5 | Test assertions |
| `legacyPermissionAdapter.js` | 1 | Legacy mapping definition |
| `EventsRoutes.jsx` | 1 | Route guard |
| `DashboardRoutes.jsx` | 1 | Comment |

### Sidebar Items Using `access:all` (21 items)

| # | Route | Label | Recommended Permission |
|---|---|---|---|
| 1 | /admin/users | Users | `tenant.members.manage` |
| 2 | /admin/invites | Invite Users | `tenant.members.manage` |
| 3 | /admin/activity-logs | Activity Logs | `admin.console.access` |
| 4 | /admin/worklist | Worklist | `tenant.content.moderate` |
| 5 | /admin/mentor-approvals | Mentor Approvals | `tenant.content.moderate` |
| 6 | /admin/groups | Group Moderation | `tenant.content.moderate` |
| 7 | /admin/news | News | `tenant.content.moderate` |
| 8 | /admin/events/moderation | Event Moderation | `tenant.content.moderate` |
| 9 | /admin/campaigns | Campaigns | `tenant.content.moderate` |
| 10 | /admin/alumni-giving | Contribution Reports | `tenant.content.moderate` |
| 11 | /admin/analytics | Analytics | `admin.console.access` |
| 12 | /admin/notifications | Notification Analytics | `admin.console.access` |
| 13 | /admin/insights | Insights | `admin.console.access` |
| 14 | /admin/verify | Data Verification | `admin.console.access` |
| 15 | /admin/data-tools | Data Tools | `admin.console.access` |
| 16 | /admin/csv | CSV Import/Export | `admin.console.access` |
| 17 | /admin/settings | Settings | `admin.console.manage_settings` |
| 18 | /admin/email-templates | Email Templates | `admin.console.manage_settings` |
| 19 | /admin/payments | Payments | `tenant.settings.manage` |
| 20 | /admin/reports | Content Reports | `tenant.content.moderate` |
| 21 | /admin/breach | Breach Report | `admin.console.access` |

### AdminSettings.js Tabs Using `access:all` (3 tabs)

| # | Tab | Recommended Permission |
|---|---|---|
| 1 | Email | `admin.console.manage_settings` |
| 2 | Mentors | `tenant.content.moderate` |
| 3 | Reports | `admin.console.access` |

## Risk Assessment
- **P0:** None
- **P1:** None (permission checks are additive — more granular = more restrictive)
- **P2:** None (all current users with `access:all` have all 6 canonical permissions)
- **P3:** Sidebar items may become invisible if a user has some but not all of the 6 permissions (unlikely for admin roles)

## Approach
1. Replace each `access:all` in `sidebarNav.js` with the specific permission from the table above
2. Replace each `access:all` in `AdminSettings.js` with the specific permission
3. Replace `access:all` in `EventsRoutes.jsx` with `tenant.content.moderate`
4. Keep `access:all` in `legacyPermissionAdapter.js` (it's the mapping definition)
5. Keep `access:all` in `ProtectedRoute.js` (it's a fallback check)
6. Keep `access:all` in `authUtils.js` (role helper functions)
7. Keep `access:all` in `roles.test.js` (test assertions)
