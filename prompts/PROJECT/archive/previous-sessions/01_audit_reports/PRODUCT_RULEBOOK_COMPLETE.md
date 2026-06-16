# Product Rulebook - ForgeCircle Alumni Platform

Date: 2026-06-05  
Source: Code audit of `frontend/src`, `schema.sql`, and Supabase migrations.

## Canonical Roles

The app role source of truth is `profiles.role`, normalized by `frontend/src/utils/roles.js` and `frontend/src/contexts/AuthContext.js`.

| Role | Display | Core Capabilities |
|---|---|---|
| `alumni` | Alumni | Dashboard, jobs, events, alumni directory, mentorship, groups, messages, profile settings |
| `student` | Student | Dashboard, jobs, events, alumni directory, mentorship, groups, messages, profile settings |
| `employer` | Employer | Dashboard, jobs, job posting, job management, company profile, events, messages, profile settings |
| `admin` | Admin | Admin dashboard/settings, event creation, broad management access |
| `super_admin` | Super Admin | Admin access plus elevated platform controls |

## Approval Rules

- Admin and super admin bypass approval gating.
- Rejected users receive no derived permissions and are redirected to rejection UI.
- Fully approved users receive their role's full base permissions.
- Pending alumni/student users retain read-only dashboard, profile settings, jobs/events browsing, and directory browsing.
- Pending employers retain dashboard, job/event browsing, and profile settings.
- Read-only or blocked accounts must not perform new write actions.

## Navigation Contracts

All new cross-feature routes should use `frontend/src/utils/canonicalRoutes.js`.

| Intent | Builder | Contract |
|---|---|---|
| Open messages | `buildMessagesPath` | `/messages` with optional `peer`, `thread`, `conversationId`, `source`, `relationshipId`, `requestId`, `job`, `event`, `tab` |
| View user profile | `buildProfilePath` | `/profile/:userId` |
| View directory profile | `buildDirectoryProfilePath` | `/directory/:userId` |
| View company | `buildCompanyPath` | `/companies/:id` |
| View job | `buildJobPath` | `/jobs/:id` |
| Manage job | `buildJobManagePath` | `/jobs/:id/manage` |
| View mentorship hub | `buildMentorshipPath` | `/mentorship` with query params |
| View mentor profile | `buildMentorProfilePath` | `/mentorship/mentor/:id` |

Rule: URL params are navigation metadata. Feature state and permissions must be reconstructed from DB/RPC responses.

## Messaging Rules

- DM threads are fetched from `v_my_dm_threads`.
- Messages are sent through `send_dm_message` via `frontend/src/api/dm.js`.
- Thread creation is handled by `ensure_dm_thread_with`.
- Backend remains the security source of truth for participants, approval, and connection status.
- Message UI must show loading, send progress, upload progress, and visible errors.
- Mentorship chat uses `mentorship_open_chat` and `mentorship_relationships.dm_thread_id` as canonical relationship context.

## Mentorship Rules

- Requests are stored in `mentorship_requests`.
- Accepted relationships are stored in `mentorship_relationships`.
- The canonical chat open path is `useOpenMentorshipChat`, which calls `mentorship_open_chat`.
- Legacy `requestId` message links must resolve the active relationship from DB rows before showing relationship banners.
- Ended/completed mentorships remain readable but messaging affordances must reflect inactive status.

## Jobs Rules

- Job browsing is available to approved users and pending users with read-only permissions.
- Employers can post/manage jobs only after employer approval.
- Job application management is job-scoped through `/jobs/:id/manage` or `/jobs/:id/applications`.
- Generic employer job management entry points should route to `/jobs`.

## Admin Rules

- Admin and super admin users use `access:all` protected routes for broad management pages.
- Admin job-management shortcuts must route only to defined app routes.
- Super admin has the highest permission tier but must still preserve platform safety invariants such as "do not delete the last super admin."

## Remaining Rulebook Gaps

- RLS policies were not exhaustively reconciled against frontend permissions in this pass.
- Notifications still have several hand-built route contracts.
- Legacy mentorship components remain present and should not be used for new routes.
