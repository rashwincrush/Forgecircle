# Stage 2: DISCOVERY — Groups/Chapters Module
**Personas:** @DebugDeep, @DatabaseRLS, @SaaSArchitect

## Frontend Inventory
### Pages & Routes
| Route | Component | Guard |
|-------|-----------|-------|
| `/groups` | `GroupsPage` → `GroupsList` | `groups_enabled`, not employer, `access:groups` |
| `/groups/new` | `GroupsPage` → `CreateGroup` | Same + `groups:create` (alumni/admin) |
| `/groups/:id` | `GroupsPage` → `GroupDetail` | Authenticated |
| `/groups/:id/manage` | `GroupManage` | `RequireGroupAdmin` (site admin or group admin) |
| `/admin/groups` | `AdminGroupsPage` | admin/super_admin + `access:all` |

### Components
- `GroupsList.js` — Card grid, search, filters, join/leave CTAs, pagination (RPC paged)
- `GroupDetail.js` — Header, avatar, tabs (Posts, Members, Announcements, Polls, Resources, Campaigns)
- `CreateGroup.js` — Form with name, desc, category, tags, privacy, admin-only-posts, avatar
- `GroupManage.jsx` — Settings, member list, pending approvals, invite by email, danger zone
- `AdminGroupsPage.jsx` — Review queue (approve, reject, archive, delete), stats, filters
- Tab components: `GroupAnnouncementsTab`, `GroupPollsTab`, `GroupResourcesTab`, `GroupCampaignsTab`
- `CommentsThread.jsx` — Realtime comments with optimistic updates
- `MyGroupsWidget.jsx` — Dashboard widget

### API Layer
- `frontend/src/api/groups.js` — JS version, used by build
- `frontend/src/api/groups.ts` — TS version, has `guardEmployers()`, divergent implementations

## Backend Inventory
### Tables (9)
`groups`, `group_members`, `group_memberships`, `group_posts`, `group_comments`, `group_polls`, `group_poll_options`, `group_poll_votes`, `group_resources`, `group_rate_limits`

### RPCs (15+)
See FADOS_GROUPS_FULL_READINESS.md for full list.

### RLS Policies (28 across 5 core tables)
See `supabase/migrations/20241209_groups_clean_slate_rls.sql` for canonical state.

## State & Auth
- `useAuth` → `{ user, profile, userRole }`
- `useApproval` → `{ isApproved }`
- ACL: `canCreateGroup`, `canJoinGroup`, `canManageGroup`, `canPostToGroup`, `canCommentOnGroup`
- Feature flag: `groups_enabled`
