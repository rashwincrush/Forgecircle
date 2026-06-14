# Groups/Chapters: Complete UI-to-Code Logic Map
**FADOS Stage 3.5 — Reverse Engineering Deep Dive**
**Date:** 2026-06-14

---

## How to Read This Document
Each section maps a **UI element** → **Frontend code** → **API/RPC** → **Database enforcement** → **Role behavior** for **Public vs Private** groups.

**Legend:**
- `SA` = Site Admin (admin/super_admin)
- `GA` = Group Admin (creator or promoted admin of THIS group)
- `M` = Group Member
- `NM` = Non-Member (authenticated but not in group)
- `UA` = Unapproved User (profile pending)
- `EMP` = Employer
- `ANON` = Anonymous (not logged in)

---

## 1. CREATE GROUP PAGE (`/groups/new`)

### 1.1 Route Access
| Check | Code | DB | Result |
|-------|------|-----|--------|
| Route guard | `App.js:425` → `ProtectedRoute` with `allowRoles=['student','alumni','admin','super_admin']`, `requiredPermission="access:groups"` | Feature flag `groups_enabled` | EMP → redirect to `/events`; ANON → `/login` |
| Create permission | `GroupsPage.js:17` → `can('groups:create', userRole)` | — | Only `alumni`, `admin`, `super_admin` |

### 1.2 Form Fields & Validation
| Field | Frontend Validation | Backend RPC | DB |
|-------|---------------------|-------------|-----|
| Group Name | Required (`!name.trim()` → toast error) | Trimmed, checked for uniqueness (`23505` → duplicate error) | `uq_groups_name_norm_active` constraint |
| Description | Optional, trimmed | Trimmed, coalesced to `''` | `groups.description` |
| Category | Dropdown: Batch Chapter, Location Chapter, Interest Group, Department, Professional Network, Social & Cultural | Passed as param but **RPC does NOT accept it** | Updated separately via `.update({ category })` |
| Admin-only Posts | Checkbox toggle | `setAdminOnlyPosts()` RPC after creation | `groups.is_admin_only_posts` |
| Tags | Comma-separated, split + filter | `group_tags` text[] | `groups.tags` |
| Privacy | Toggle (Public/Private) | `group_is_private` boolean | `groups.is_private` |
| Avatar | Client: JPEG/PNG only, max **2MB** (label says 5MB — **BUG**) | Upload to `group_avatars` bucket | `groups.group_avatar_url` |

### 1.3 Create Flow
```
User clicks "Create Group/Chapter"
  → `handleSubmit()` (CreateGroup.js:31)
    → `createGroup({name, description, category, isPrivate, tags})` (groups.js:4)
      → RPC `create_group_and_add_admin`
        → Rate limit: 5/day per user
        → Role check: alumni/admin only (students/employers blocked)
        → `fc_is_fully_approved()` check
        → INSERT `groups` (pending state: `is_approved=false`, `approval_status='pending'`)
        → NOTIFY all site admins
        → INSERT `group_members` (creator as admin, active)
        → RETURN group_id
    → If admin-only-posts requested → `setAdminOnlyPosts(id, true)` RPC
    → If avatar file → upload to storage → `updateGroupAvatarRpc()`
    → Navigate to `/groups/{id}/manage`
```

### 1.4 Public vs Private at Creation
| Aspect | Public | Private |
|--------|--------|---------|
| `is_private` flag | `false` | `true` |
| Visibility | Anyone can see, join freely | Members-only view; join requires approval/invite |
| Approval flow | Same: always starts `pending` | Same: always starts `pending` |
| Creator membership | `active` admin | `active` admin |

---

## 2. GROUP LIST PAGE (`/groups`)

### 2.1 Route Access
Same route guard as `/groups/new` but with broader `allowRoles` (includes `student`).

### 2.2 Card CTA Logic (GroupsList.js:26-95)
| User State | Group Type | CTA | Backend Call |
|------------|-----------|-----|-------------|
| Is member | Any | "Manage" (if admin) or "Joined" (plain member) | None |
| Blocked | Any | "Account restricted" (disabled) | None |
| Unapproved | Any | "Approval required" (disabled) | None |
| Has pending request | Any | "Request pending" (disabled) | None |
| Can't join (archived/rejected) | Any | Reason from `canJoinGroup()` | None |
| Can join | **Public** | "Join" → active member | `joinGroupRpc()` → `join_group` RPC |
| Can join | **Private** | "Request to Join" → pending | `joinGroupRpc()` → `join_group` RPC |

### 2.3 `canJoinGroup()` Logic (acl.js:41-54)
```js
if (isMember) → blocked
if (isEmployer) → blocked  
if (group.is_archived) → blocked
if (group.approval_status === 'rejected') → blocked
if (!group.is_approved) → blocked
if (group.alumni_only && role === 'student') → blocked
→ allowed
```

### 2.4 Group Card Badges
| Badge | Condition |
|-------|-----------|
| Public/Private | `group.is_private` |
| Admin Posts | `group.is_admin_only_posts` |
| Archived | `group.is_archived` |
| Alumni Only | `group.alumni_only === true` OR tag `'alumni-only'` |
| Joined | `isMember && !isAdmin` |

---

## 3. GROUP DETAIL PAGE (`/groups/:id`)

### 3.1 Route Access
- Authenticated required (GroupsPage.js:42)
- No role restriction beyond auth

### 3.2 Data Loading (`loadGroupData`)
```
fetchGroupDetails(id, { includeMembers: false })  // Group metadata
  → supabase.from('groups').select('*').eq('id', id).single()

Parallel queries:
  1. Member count: `group_members` count (head-only)
  2. Membership presence: `checkMemberPresence(supabase, id, userId)`
  3. My role: `getMyMembership(supabase, id)` → `group_members.role`
  4. Pending request: `group_memberships` (LEGACY TABLE — G-SEC-01 BUG)
     → queries `status='pending'` in `group_memberships`
     → Should query `group_members` with `status='pending'` instead
```

### 3.3 Header Buttons
| Button | Visibility | Backend |
|--------|-----------|---------|
| Member | `isMember` | None (status badge) |
| Manage Group | `isGroupAdmin || isSiteAdmin` | Navigate to `/groups/:id/manage` |
| Delete Group | `isGroupAdmin || isSiteAdmin` | `deleteGroupRpc(id)` → hard delete with cascade |

### 3.4 Tabs Visibility
| Tab | Visible To | Data Source |
|-----|-----------|-------------|
| Posts | All authenticated | `group_posts` table |
| Announcements | All authenticated | `news` table WHERE `group_id = id` |
| Members | All authenticated | `group_members` + `profiles` join |
| About | All authenticated | `groups` table metadata |
| Polls | All authenticated | `group_polls` + `group_poll_options` |
| Resources | All authenticated | `group_resources` |
| Campaigns | All authenticated (if `group_campaigns_enabled` flag) | `campaigns` table |

### 3.5 Post Composer Visibility
```js
canPostToGroup(group, isSiteAdmin, myMembership)
  → if (group.is_archived) → false
  → if (group.is_admin_only_posts) → only SA or GA
  → else → any member
```

### 3.6 Comment Visibility (CommentsThread.jsx)
```js
canComment = !isEmployer(userRole) && isApproved && isMember && canCommentOnGroup(group, userRole, isMember)
```
- Employers: blocked
- Non-members: blocked (regardless of public/private)
- Archived groups: read-only

---

## 4. GROUP MANAGE PAGE (`/groups/:id/manage`)

### 4.1 Route Guard
- `ProtectedRoute` (alumni/admin/super_admin)
- `RequireGroupAdmin` — checks `isSiteAdmin || group_members.role === 'admin'`
- Unauthorized → redirect to `/groups/:id`

### 4.2 Authorization Loading
```js
load() →
  fetchGroupDetails(id)
  getMyGroupMembership(id) → { isSiteAdmin, isGroupAdmin, authorized }
```

### 4.3 Header — Site Admin Actions
| Element | Visibility | Action |
|---------|-----------|--------|
| "Site Admin" badge | `isSiteAdmin` | Visual only |
| "Group Admin" badge | `isGroupAdmin && !isSiteAdmin` | Visual only |
| Approve button | `isSiteAdmin && approvalStatus !== 'approved'` | `approveGroupRpc(id)` |
| Reject button | `isSiteAdmin && approvalStatus !== 'rejected'` | `rejectGroupRpc(id, reason)` |

### 4.4 Settings — Basic Information
| Field | Editable By | Backend | DB |
|-------|------------|---------|-----|
| Group Name | GA or SA | `updateGroupDetails(id, { name })` | `groups.name` |
| Description | GA or SA | `updateGroupDetails(id, { description })` | `groups.description` |
| Tags | GA or SA | `updateGroupDetails(id, { tags })` | `groups.tags` |
| Save Changes | GA or SA | `guardEmployers()` + direct UPDATE | `g_update_admin` RLS policy |

### 4.5 Privacy & Restrictions
| Element | Behavior | Backend |
|---------|----------|---------|
| Private Group toggle | Toggles `isPrivate`; auto-saves | `savePrivacy(next)` → `updateGroupDetails(id, { is_private: next })` |
| Label (Public) | "Anyone can discover and view this group. Members can join freely." | — |
| Label (Private) | "Only members can view group content. New members must be approved or invited." | — |

**Note:** Changing privacy does NOT affect existing members. It only changes the join behavior for new members.

### 4.6 Members Section

#### 4.6.1 Pending Join Requests (collapsible)
| Element | Visibility | Backend |
|---------|-----------|---------|
| Section | `isSiteAdmin || isGroupAdmin` | `listPendingMembers(id)` RPC |
| Empty state | When `pending.length === 0` | "All Caught Up! No pending requests" |
| Approve button | Per pending member | `approveGroupMember(groupId, userId)` |
| Reject button | Per pending member | `rejectGroupMember(groupId, userId)` |

#### 4.6.2 Invite New Member
| Element | Behavior | Backend |
|---------|----------|---------|
| Email input | Validates format client-side (`/^[^\s@]+@[^\s@]+\.[^\s@]+$/`) | — |
| Enter key | Triggers Send Invite if valid | — |
| Send Invite button | Disabled if invalid email or archived | `inviteMemberByEmail(id, email)` RPC |
| Hint | "They'll receive a notification to join. Private group invites bypass approval." | — |

**RPC `invite_member_by_email` enforces:**
- Rate limit (5/day)
- Cannot invite to archived group
- Cannot invite to unapproved group
- Cannot invite employers
- Cannot invite students to alumni-only groups
- Cannot invite existing members

#### 4.6.3 Member Directory
| Element | Behavior |
|---------|----------|
| Search | Filters by `full_name` or `email` |
| Filter dropdown | All Members / Admins Only / Members Only |
| Showing X of Y | Client-side filter count |
| Load More | Increases `displayLimit` by 20 |

#### 4.6.4 Admin Card
| Element | Visibility | Action |
|---------|------------|--------|
| Admin badge | Always on admin cards | Visual |
| Demote button | On admin cards (except maybe self?) | `setMemberRoleRpc(id, userId, 'member')` → `set_member_role` RPC |
| Remove button | NOT shown on admin cards | — |

#### 4.6.5 Member Card
| Element | Visibility | Action |
|---------|------------|--------|
| Promote button | On member cards | `setMemberRoleRpc(id, userId, 'admin')` |
| Remove button | On member cards | `removeMemberRpc(id, userId)` → `remove_member` RPC |

**RPC `set_member_role` enforces:**
- Only group admin or site admin can change roles

**RPC `remove_member` enforces:**
- Only group admin or site admin can remove
- Cannot remove the last admin (orphan group protection)

### 4.7 Danger Zone

#### 4.7.1 Archive Group
| Element | Behavior | Backend |
|---------|----------|---------|
| Red "Archive Group" button | Click → archive | `archiveGroupRpc(id)` → `archive_group` RPC |
| Effect | Disables new posts, hides from listings | `groups.is_archived = true` |
| Reversible? | Yes — "can be reversed by a site administrator" | — |

**RPC `archive_group` enforces:**
- Group admin or site admin only

#### 4.7.2 Leave Group
| Element | Behavior | Backend |
|---------|----------|---------|
| "Leave Group" button | Disabled if sole admin | `leaveGroupRpc(id)` → `leave_group` RPC |
| Warning | "You cannot leave as the only admin" | — |
| Confirmation | `LeaveConfirmationDialog` modal | — |

**RPC `leave_group` enforces:**
- Cannot leave if you are the only admin
- Removes `group_members` row

---

## 5. POSTS TAB (`GroupDetail.js` → Posts section)

### 5.1 Post Creation
| Element | Visibility | Backend |
|---------|------------|---------|
| "Create a Post" composer | `canPostToGroup()` | `createPost(groupId, content, userId)` |
| Image attachment | Optional file picker | `uploadPostImage()` → storage |
| Post button | Submit form | `group_posts` INSERT |

**RLS `gp_insert` enforces:**
- Must be member (or admin if `is_admin_only_posts`)
- Group must not be archived

### 5.2 Post Actions (per post)
| Action | Visible To | Backend |
|--------|------------|---------|
| Edit | Post author OR admin | `updatePost(postId, content)` |
| Delete | Post author OR admin | `deletePost(postId)` |
| Report | Anyone | `reportGroupPost(postId)` |

### 5.3 Comments (CommentsThread.jsx)
| Element | Visibility | Backend |
|---------|------------|---------|
| Comment composer | `canComment` (member, not employer, not archived) | `addComment(postId, content, groupId)` |
| Realtime updates | All viewers | Supabase channel `gc:{postId}:{timestamp}` |
| Edit comment | Comment author | `editComment(id, content)` |
| Optimistic UI | Immediate | Rollback on error |

---

## 6. ANNOUNCEMENTS TAB (`GroupAnnouncementsTab.jsx`)

### 6.1 Data
- Source: `news` table WHERE `group_id = groupId` AND `status = 'published'`
- **Note:** This pollutes the global news table with group-scoped content

### 6.2 CRUD
| Action | Visible To | Backend |
|--------|------------|---------|
| Create | `isAdmin` | `news` INSERT |
| Edit | Admin OR author | `news` UPDATE |
| Delete | Admin OR author | `news` DELETE |
| View | Members + admins | `news` SELECT |

### 6.3 Image Upload
- Bucket: `news-images`
- Max: 5MB client-side
- **No server-side validation** — G-SEC-06 gap

---

## 7. POLLS TAB (`GroupPollsTab.jsx`)

### 7.1 Data
- `group_polls` + `group_poll_options` + `group_poll_votes`

### 7.2 CRUD
| Action | Visible To | Backend |
|--------|------------|---------|
| Create poll | `isAdmin` | `group_polls` INSERT (RLS: admin/owner only) |
| Vote | `isMember` | `group_poll_votes` INSERT |
| Close poll | `isAdmin` or creator | `group_polls` UPDATE |
| Delete poll | `isAdmin` or creator | `group_polls` DELETE |

### 7.3 Security Gap
- **UPDATE/DELETE RLS missing** — only INSERT was hardened (2024-06-10)
- Any authenticated user might be able to UPDATE/DELETE polls via default policies

---

## 8. RESOURCES TAB (`GroupResourcesTab.jsx`)

### 8.1 Data
- `group_resources` table

### 8.2 CRUD
| Action | Visible To | Backend |
|--------|------------|---------|
| Add resource | `isAdmin` | `group_resources` INSERT (RLS: admin/owner only) |
| Pin/Unpin | Admin OR uploader | `group_resources` UPDATE |
| Delete | Admin OR uploader | `group_resources` DELETE |
| Download | `isMember` | Opens URL; increments `download_count` |

### 8.3 Security Gap
- **UPDATE/DELETE RLS missing** — same as polls
- Download count has read-modify-write race condition

---

## 9. CAMPAIGNS TAB (`GroupCampaignsTab.jsx`)

### 9.1 Feature Flag
- `featureFlags?.group_campaigns_enabled` — if false, shows lock icon

### 9.2 CRUD
| Action | Visible To | Backend |
|--------|------------|---------|
| Create campaign | `isAdmin` | `useCreateCampaign()` mutation |
| View | Members (admin sees all; others see active/completed) | `useGroupCampaigns(groupId)` |

### 9.3 Alumni Giving Bridge
- Campaign creation → `ensureAlumniGivingItemForGroupCampaign(data.id)`
- Bridges to Alumni Giving hub (non-blocking)

---

## 10. ADMIN GROUPS PAGE (`/admin/groups`)

### 10.1 Route Access
- `admin` or `super_admin` + `access:all` permission

### 10.2 Data Loading
```js
supabase.from('groups').select('..., group_members(count)').order('created_at', { ascending: false })
```
**GAP (G-SEC-04):** Uses direct query, NOT `fetchGroupsRpc()`. Missing employer filtering and role-aware logic.

### 10.3 Actions
| Action | Backend |
|--------|---------|
| Approve | `approveGroupRpc(groupId)` |
| Reject | `rejectGroupRpc(groupId, reason)` |
| Archive | `archiveGroupRpc(groupId)` |
| Delete | `deleteGroupRpc(groupId)` |

---

## 11. PUBLIC vs PRIVATE GROUP BEHAVIOR MATRIX

| Feature | Public Group | Private Group |
|---------|-------------|---------------|
| **Visible in listing** | Yes (if approved) | Yes (if approved) |
| **Content visible to non-members** | Yes (posts, members count, about) | No (members-only) |
| **Join behavior** | Auto-join (active) | Request → pending |
| **Join approval needed** | No | Yes (admin approval) |
| **Invite bypasses approval** | N/A | Yes |
| **Comments by non-members** | No (membership required) | No |
| **Posts by non-members** | No (membership required) | No |
| **Admin-only-posts** | Optional | Optional |
| **Archive effect** | Hidden from listings | Hidden from listings |

---

## 12. RLS ENFORCEMENT SUMMARY

| Table | SELECT | INSERT | UPDATE | DELETE |
|-------|--------|--------|--------|--------|
| `groups` | Non-employer + non-rejected | Creator (pending) | Admin/owner | Super-admin only |
| `group_members` | Self + group admin | Self (public) / Admin | — | Self-leave / Admin |
| `group_posts` | Members + public viewers | Members (respect admin-only) | Own/admin | Own/admin |
| `group_comments` | Members + public viewers | Members | Own/admin | Own/admin |
| `group_polls` | Members | Admin/owner | **??? (GAP)** | **??? (GAP)** |
| `group_resources` | Members | Admin/owner | **??? (GAP)** | **??? (GAP)** |
| `group_poll_votes` | — | Members (once) | — | — |

---

*This logic map is evidence for FADOS Stage 3 (Reverse Engineering). Use it during Fix Mode and E2E test design.*
