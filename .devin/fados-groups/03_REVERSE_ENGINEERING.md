# Stage 3: REVERSE ENGINEERING — Groups/Chapters Module
**Personas:** @SaaSArchitect, @DebugDeep, @DatabaseRLS

## How It Actually Works

### Group Creation Flow
1. `CreateGroup.js` form → `createGroup()` in API → `create_group_and_add_admin` RPC
2. RPC enforces: auth, rate limit (5/day), role (alumni/admin), approval status
3. Group created in `pending` state; creator added to `group_members` as `admin`/`active`
4. Admins notified via `create_group_notification_once`
5. Optional avatar upload to `group_avatars` bucket

### Membership Flow
1. `joinGroupRpc()` → `join_group` RPC
2. Public groups: immediate `active` member
3. Private groups: `pending` status; admin approves via `approve_group_member` RPC
4. Admin can invite by email (`invite_member_by_email`)
5. Member can leave (`leave_group`); admin can remove (`remove_member`)
6. Admin can promote/demote (`set_member_role`)

### Content Flow
1. **Posts**: `createPost()` → `group_posts` INSERT; RLS enforces membership/admin-only-posts
2. **Comments**: `addComment()` → `group_comments` INSERT; `CommentsThread.jsx` subscribes to realtime channel per post
3. **Polls**: Admin-only INSERT into `group_polls`; members vote via `group_poll_votes`
4. **Resources**: Admin-only INSERT into `group_resources`; members view/download
5. **Announcements**: Admin CRUD on `news` table filtered by `group_id`
6. **Campaigns**: Feature-flagged; admin creates campaign; bridges to Alumni Giving hub

## Contradictions & Anomalies
1. **Dual membership tables**: `group_members` (canonical) vs `group_memberships` (legacy). `GroupDetail.js:186-191` queries the latter for pending status.
2. **Dual API files**: `groups.js` is the build default; `groups.ts` has newer guards (`guardEmployers`) but may not be the file actually imported.
3. **AdminGroupsPage bypass**: Uses direct `.from('groups')` query instead of secure RPC, missing some filters.
4. **Poll/Resource UPDATE/DELETE gap**: Only INSERT policies were hardened on 2024-06-10.
5. **Posts pagination fake**: `hasMore` state exists but no actual pagination parameters are passed.
