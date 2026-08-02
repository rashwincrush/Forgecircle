# FADOS Release Evidence Packet — P3 Sidebar Permission Hardening

## Session: 2026-08-02 2300
## Epic: CIRCLE-1265 — Sidebar IA Permission Hardening
## Status: COMPLETE

---

## Summary

Replaced legacy `access:all` permission string with granular canonical permissions across 25 UI surfaces.

## Changes Applied

### sidebarNav.js — 21 items
| Permission | Items |
|---|---|
| `tenant.members.manage` | Users, Invite Users |
| `tenant.content.moderate` | Worklist, Mentor Approvals, Group Moderation, News, Event Moderation, Campaigns, Contribution Reports, Content Reports |
| `admin.console.access` | Activity Logs, Analytics, Notification Analytics, Insights, Data Verification, Data Tools, CSV Import/Export, Breach Report |
| `admin.console.manage_settings` | Settings, Email Templates |
| `tenant.settings.manage` | Payments |

### AdminSettings.js — 3 tabs
| Tab | Permission |
|---|---|
| Email | `admin.console.manage_settings` |
| Mentors | `tenant.content.moderate` |
| Reports | `admin.console.access` |

### EventsRoutes.jsx — 1 route
| Route | Permission |
|---|---|
| Event Moderation | `tenant.content.moderate` |

### Intentionally Kept (infrastructure, not UI)
- `legacyPermissionAdapter.js` — mapping definition
- `ProtectedRoute.js` — fallback check
- `authUtils.js` — role helper functions
- `roles.test.js` — test assertions

## Verification Results

| Check | Result |
|---|---|
| Lint | 0 errors, 38 warnings (all pre-existing) |
| Build | SUCCESS (17061 modules, 45s) |
| Platform-admin inspector | PASS (0 JS exceptions) |
| Admin inspector | PASS (0 JS exceptions, 37 sidebar items visible) |
| SSOT lint | PASS |

## Commits
| Commit | Description |
|---|---|
| `7cd22740` | fix(permissions): replace access:all with granular canonical permissions |

## Verdict: GO

All permission changes verified — no regressions in sidebar visibility or route access.
