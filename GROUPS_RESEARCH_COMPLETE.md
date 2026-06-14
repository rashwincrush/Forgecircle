# GROUPS & CHAPTERS MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Groups & Chapters module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Live DB verification

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | 3 tiers (Starter/Free, Alumni Plus/$9, Enterprise/Custom) — all UI-only marketing. Zero backend enforcement. |
| **Feature Flags** | 4 flags gate the module. Fetched via `get_feature_flags()` RPC. Fail-closed. |
| **Site Roles** | 5 roles (alumni, student, employer, admin, super_admin) govern group access. |
| **Group Roles** | 4 roles (admin, moderator, member, pending) govern in-group actions. |
| **Sub-modules** | 4 major sub-modules with 40+ distinct features. |
| **Hard Limits** | Only daily creation rate limits (5 users, 50 admins). No per-user caps. |

---

## 1. TIERS & PRICING MATRIX (UI-ONLY)

### 1.1 Tier Definitions

**Source:** `frontend/src/pages/PricingPage.js` (lines 7–58)

| Tier | Price | Marketing Claim for Groups | Actual Enforcement |
|------|-------|---------------------------|--------------------|
| **Starter** | Free | "Group participation" | None. Role-based only. |
| **Alumni Plus** | $9/mo | Same + mentorship | None. No tier checks in DB. |
| **Enterprise** | Custom | Same + admin analytics | None. Admin is role-based. |

### 1.2 Evidence: No Backend Tier Enforcement

- `profiles` table has NO `tier`, `plan`, `subscription`, or `billing_status` columns
- ZERO RPCs check user tier before group actions
- ZERO RLS policies reference `profiles.tier`
- `PlanUpgradePage.jsx` is a MOCK — `handleUpgrade()` just sleeps 1.5s and shows a toast

### 1.3 What Actually Controls Access

```
User tries to create group
  -> Frontend: canCreateGroup(userRole) — checks 'alumni'|'admin'|'super_admin'
  -> Route: ProtectedRoute allowRoles=[...]
  -> RPC: create_group_and_add_admin() — checks app_role_of() + fc_is_fully_approved()
  -> RLS: g_insert_creator — checks auth.uid() = created_by
  -> Result: NO TIER CHECK ANYWHERE
```

---

## 2. FEATURE FLAGS INVENTORY

### 2.1 Groups-Related Feature Flags

| Flag Name | Default | Gated Element | Frontend Usage | Files |
|-----------|---------|---------------|----------------|-------|
| `groups_enabled` | `true` | Entire `/groups/*` route + nav | `App.js:417`, `Navigation.js:54` | App.js, Navigation.js |
| `group_campaigns_enabled` | `false` | Campaigns tab + create UI | `GroupCampaignsTab.jsx:30` | GroupCampaignsTab.jsx |
| `alumni_giving_enabled` | `false` | Giving Hub bridge | `GroupCampaignsTab.jsx:33` | GroupCampaignsTab.jsx |
| `group_posts_enabled` | `true` | Post creation/viewing | Referenced in docs | GroupDetail.js |

### 2.2 How Flags Work

```
feature_flags table (DB)
  -> get_feature_flags() RPC (SECURITY DEFINER)
    -> useFeatureFlags() hook (React Query, 2-min cache)
      -> useFeatureFlag(flagName) hook (fail-closed)
        -> UI gating (routes, nav, tabs)
```

### 2.3 Admin Toggle Settings

**Status: NO ADMIN UI EXISTS for toggling feature flags.** Admins must edit DB directly:
```sql
UPDATE public.feature_flags SET enabled = true WHERE key = 'group_campaigns_enabled';
```

---

## 3. ROLES & PERMISSIONS MATRIX

### 3.1 Site Roles (Platform-Wide)

| Role | Access Groups? | Create Groups? | Manage Any Group? |
|------|---------------|---------------|-----------------|
| `alumni` | Yes | Yes | Only own |
| `student` | Yes | No | No |
| `employer` | **BLOCKED** | No | No |
| `admin` | Yes | Yes | Yes (all) |
| `super_admin` | Yes | Yes | Yes (all) |

### 3.2 Group Roles (Within Group)

| Action | Member | Moderator | Admin |
|--------|--------|-----------|-------|
| View Group | Yes | Yes | Yes |
| Post | Yes (if not admin-only) | Yes | Yes |
| Delete ANY Post | No | Yes | Yes |
| Manage Members | No | Limited | Full |
| Promote/Demote | No | No | Yes |
| Archive Group | No | No | Yes |
| Edit Group Settings | No | No | Yes |

### 3.3 Complete Permission Matrix By Site Role

| Action | Alumni | Student | Employer | Admin | Super_Admin |
|--------|--------|---------|----------|-------|-------------|
| Create Group | Yes | No | No | Yes | Yes |
| View Groups | Yes | Yes | **No** | Yes | Yes |
| Join Public | Yes | Yes | No | Yes | Yes |
| Post (if member) | Yes | Yes | No | Yes | Yes |
| Comment | Yes | Yes | No | Yes | Yes |
| Edit Own Post | Yes | Yes | No | Yes | Yes |
| Delete Own Post | Yes | Yes | No | Yes | Yes |
| Delete ANY Post | No | No | No | Yes | Yes |
| Manage Members | No | No | No | Yes | Yes |
| Promote/Demote | No | No | No | Yes | Yes |
| Archive Group | No | No | No | Yes | Yes |
| Delete Group | No | No | No | No | **Yes** |
| Approve Group (site) | No | No | No | Yes | Yes |
| Invite by Email | No | No | No | Yes | Yes |
| Leave Group | Yes | Yes | No | Yes | Yes |
| React to Post | Yes | Yes | No | Yes | Yes |
| Report Post | Yes | Yes | No | Yes | Yes |
| Create Poll | No | No | No | Yes | Yes |
| Add Resource | No | No | No | Yes | Yes |
| Create Announcement | No | No | No | Yes | Yes |
| Create Campaign | No | No | No | Yes | Yes |

---

## 4. MODULE → SUB-MODULE → FEATURE → SUB-FEATURE TREE

```
MODULE: Groups & Chapters
|
├─ SUB-MODULE 1: Group Discovery
│  ├─ FEATURE 1.1: Group Listing
│  │  ├─ SUB: Paginated list (20 items/batch)
│  │  ├─ SUB: Role-aware visibility (RLS-enforced)
│  │  ├─ SUB: Group cards (avatar, name, description, tags, member count)
│  │  └─ SUB: Responsive grid
│  ├─ FEATURE 1.2: Search & Filtering
│  │  ├─ SUB: Text search (client-side)
│  │  ├─ SUB: Status filter (All/Approved/Pending/Rejected/Archived)
│  │  ├─ SUB: Privacy filter (All/Public/Private)
│  │  └─ SUB: Tag display (up to 3 tags)
│  └─ FEATURE 1.3: Group Creation
│     ├─ SUB: Create form (name, description, category, privacy, tags, avatar)
│     ├─ SUB: Permission check (alumni/admin only)
│     ├─ SUB: Rate limit (5/day users, 50/day admins)
│     ├─ SUB: Approval workflow (starts pending)
│     ├─ SUB: Creator auto-admin
│     ├─ SUB: Avatar upload (JPG/PNG, 2MB max)
│     ├─ SUB: Admin-only posts toggle
│     └─ SUB: Duplicate name check
│
├─ SUB-MODULE 2: Group Detail
│  ├─ FEATURE 2.1: Group Overview
│  │  ├─ SUB: Group header (name, avatar, description, tags)
│  │  ├─ SUB: Membership status badge
│  │  ├─ SUB: Statistics (member/admin/moderator/pending counts)
│  │  ├─ SUB: Approval status alert
│  │  ├─ SUB: Privacy indicator
│  │  └─ SUB: Alumni-only badge
│  ├─ FEATURE 2.2: Posts & Discussions
│  │  ├─ SUB: Post feed (cursor-based, 10/page, infinite scroll)
│  │  ├─ SUB: Create post (text + optional image, 5MB)
│  │  ├─ SUB: Edit post (author or admin)
│  │  ├─ SUB: Delete post (author or admin)
│  │  ├─ SUB: Report post (5 categories + detail)
│  │  └─ SUB: Emoji reactions (5 types, persisted to DB)
│  ├─ FEATURE 2.3: Comments Thread
│  │  ├─ SUB: Add comment (optimistic update)
│  │  ├─ SUB: Edit comment (author only)
│  │  ├─ SUB: Delete comment (author or admin/moderator)
│  │  ├─ SUB: Realtime updates (Supabase channel)
│  │  └─ SUB: Comment avatars
│  ├─ FEATURE 2.4: Members Tab
│  │  ├─ SUB: Members list (avatar, name, role, join date)
│  │  ├─ SUB: Member search (real-time filter)
│  │  ├─ SUB: Role filter (All/Admin/Moderator/Member)
│  │  ├─ SUB: Promote/demote (admin only)
│  │  ├─ SUB: Remove member (admin/moderator)
│  │  └─ SUB: Admin count warning
│  ├─ FEATURE 2.5: Pending Members
│  │  ├─ SUB: Pending requests list
│  │  ├─ SUB: Approve request
│  │  ├─ SUB: Reject request
│  │  └─ SUB: Invite by email (5/day limit)
│  ├─ FEATURE 2.6: Polls Tab
│  │  ├─ SUB: Poll list
│  │  ├─ SUB: Create poll (question, options, multiple choice, end date)
│  │  ├─ SUB: Vote on poll (one per user)
│  │  ├─ SUB: Close poll (admin/moderator)
│  │  └─ SUB: Delete poll (admin/moderator)
│  ├─ FEATURE 2.7: Resources Tab
│  │  ├─ SUB: Resource list (title, type, uploader, downloads)
│  │  ├─ SUB: Add resource (title, description, type, URL/file)
│  │  ├─ SUB: Pin/unpin resource (admin/moderator)
│  │  ├─ SUB: Download resource
│  │  └─ SUB: Delete resource (admin/moderator)
│  ├─ FEATURE 2.8: Announcements Tab
│  │  ├─ SUB: Announcement list (image, title, excerpt, author, date)
│  │  ├─ SUB: Create announcement (title, excerpt, rich text, image)
│  │  ├─ SUB: Edit announcement (author or admin)
│  │  ├─ SUB: Delete announcement (author or admin)
│  │  ├─ SUB: Featured announcements (pinned)
│  │  ├─ SUB: Read tracking ("New" badge)
│  │  └─ SUB: View count tracking
│  └─ FEATURE 2.9: Campaigns Tab
│     ├─ SUB: Campaign list (title, goal, status, dates)
│     ├─ SUB: Create campaign (title, description, goal amount, dates, anonymous)
│     ├─ SUB: Campaign status (draft/active/completed/cancelled)
│     ├─ SUB: Campaign detail page
│     └─ SUB: Alumni Giving Hub integration
│
├─ SUB-MODULE 3: Group Management
│  ├─ FEATURE 3.1: Group Settings
│  │  ├─ SUB: Edit basics (name, description, tags)
│  │  ├─ SUB: Privacy toggle
│  │  ├─ SUB: Admin-only posts toggle
│  │  ├─ SUB: Alumni-only toggle
│  │  └─ SUB: Group avatar upload/change
│  ├─ FEATURE 3.2: Member Management
│  │  ├─ SUB: View all members
│  │  ├─ SUB: Promote to moderator/admin
│  │  ├─ SUB: Demote to member
│  │  ├─ SUB: Remove member
│  │  └─ SUB: Invite by email
│  ├─ FEATURE 3.3: Pending Management
│  │  ├─ SUB: View pending requests
│  │  ├─ SUB: Approve pending
│  │  └─ SUB: Reject pending
│  ├─ FEATURE 3.4: Advanced Actions
│  │  ├─ SUB: Archive group (30-day TTL, auto-delete)
│  │  ├─ SUB: Unarchive group
│  │  ├─ SUB: Leave group (if not last admin)
│  │  └─ SUB: View approval status
│  └─ FEATURE 3.5: Statistics & Insights
│     ├─ SUB: Member count
│     ├─ SUB: Admin count
│     ├─ SUB: Moderator count
│     ├─ SUB: Pending count
│     └─ SUB: Created date
│
└─ SUB-MODULE 4: Admin Group Console
   ├─ FEATURE 4.1: Group Approval Workflow
   │  ├─ SUB: Pending groups list
   │  ├─ SUB: Approve group
   │  └─ SUB: Reject group (with reason)
   ├─ FEATURE 4.2: Group Status Management
   │  ├─ SUB: Status filter
   │  ├─ SUB: Privacy filter
   │  └─ SUB: Status badges (color-coded)
   ├─ FEATURE 4.3: Search & Discovery
   │  └─ SUB: Text search (client-side)
   ├─ FEATURE 4.4: Archive Management
   │  ├─ SUB: Archive group (soft-delete)
   │  └─ SUB: Unarchive group
   ├─ FEATURE 4.5: Group Deletion
   │  └─ SUB: Delete group (hard delete, cascading)
   └─ FEATURE 4.6: Statistics Dashboard
      ├─ SUB: Total groups count
      ├─ SUB: Approved count
      ├─ SUB: Pending count
      ├─ SUB: Rejected count
      ├─ SUB: Archived count
      └─ SUB: Members per group
```

---

## 5. HARD LIMITS & QUOTAS

### 5.1 Enforced Limits (Backend)

| Limit | Value | Applies To | Enforced By |
|-------|-------|-----------|------------|
| Daily group creation | 5 | Alumni, Students | RPC rate limit |
| Daily group creation | 50 | Admins, Super_Admins | RPC rate limit |
| Daily join requests | 5 | All users | RPC rate limit |
| Daily invites | 5 | All users | RPC rate limit |
| Daily reports | 10 | All users | RPC rate limit |
| Group name length | 100 chars | All users | Frontend validation |
| Avatar file size | 2 MB | All users | Frontend validation |
| Avatar file types | JPEG, PNG | All users | Frontend validation |
| Post image size | 5 MB | All users | Frontend validation |

### 5.2 Missing Limits (Not Enforced)

| Limit | Risk |
|-------|------|
| Max groups per user (total) | Power user could create unlimited groups |
| Max members per group | Large groups could impact performance |
| Max posts per group | Unlimited storage growth |
| Max comments per post | Unlimited storage growth |
| Max polls/resources/campaigns/announcements per group | — |

---

## 6. ROUTE ACCESS MATRIX

| Route | Path | Site Roles | Group Role | Permission | Feature Flag |
|-------|------|-----------|------------|-----------|-------------|
| Groups List | `/groups` | student, alumni, admin, super_admin | None | `access:groups` | `groups_enabled` |
| Create Group | `/groups/new` | alumni, admin, super_admin | None | `access:groups` | `groups_enabled` |
| Group Detail | `/groups/:id` | student, alumni, admin, super_admin | None | `access:groups` | `groups_enabled` |
| Group Manage | `/groups/:id/manage` | alumni, admin, super_admin | **admin** | `access:groups` | `groups_enabled` |
| Campaign Detail | `/groups/:groupId/campaigns/:campaignId` | authenticated | None | None | `groups_enabled` |
| Admin Groups | `/admin/groups` | admin, super_admin | None | `access:all` | `admin_console_enabled` |

---

## 7. BACKEND ENFORCEMENT MAP

### 7.1 RPC Functions

| RPC | Auth Check | Rate Limit |
|-----|-----------|-----------|
| `create_group_and_add_admin` | app_role_of() in (alumni, admin, super_admin) + fc_is_fully_approved() | 5/day (users), 50/day (admins) |
| `join_group` | Not employer + fully approved + not archived | 5/day |
| `invite_member_by_email` | is_group_admin() OR is_platform_admin() | 5/day |
| `approve_group_member` | is_group_admin() OR is_platform_admin() | None |
| `reject_group_member` | is_group_admin() OR is_platform_admin() | None |
| `set_member_role` | is_group_admin() OR is_platform_admin() + last-admin guard | None |
| `remove_member` | is_group_admin() OR is_platform_admin() | None |
| `leave_group` | Self-only (auth.uid()) | None |
| `archive_group` | is_platform_admin() OR is_group_admin() + TTL tracking | None |
| `approve_group` | is_platform_admin() only | None |
| `reject_group` | is_platform_admin() only | None |
| `delete_group` | is_platform_admin() only (super_admin) | None |
| `report_group_post` | Authenticated + not employer + fully approved | 10/day |

### 7.2 RLS Policies Summary

| Table | Policy Count | Key Rules |
|-------|-------------|-----------|
| `groups` | 5 | block rejected, select non-employer, insert creator, update admin, delete super_admin |
| `group_members` | 7 | self-view, admin-view, self-join public, admin-insert, self-leave, admin-delete |
| `group_posts` | 6 | select member, insert member, update own, update admin, delete own, delete admin/moderator |
| `group_comments` | 6 | select member, insert member, update own, update admin, delete own, delete admin/moderator |
| `group_post_reactions` | 3 | insert self, delete self, select visible |
| `group_post_reports` | 2 | insert self+approved, select self or admin |

---

## 8. GROUP LIFECYCLE STATES

| State | `is_approved` | `is_rejected` | `is_archived` | `archived_at` | Visible To |
|-------|--------------|---------------|---------------|---------------|-----------|
| Pending | false | false | false | null | Creator + site admins |
| Approved | true | false | false | null | All (if public) |
| Rejected | false | true | false | null | Creator + site admins |
| Archived | true | false | true | timestamp | Members (read-only) |
| Deleted | — | — | — | — | Nobody |

**Auto-delete:** Archived groups deleted after `archive_ttl_days` (default 30) via cron job at 2 AM UTC.

---

## 9. APPROVAL STATUS GATES

| User Status | View Groups? | Join? | Create? | Post? |
|-------------|-------------|-------|---------|-------|
| `approved` | Yes | Yes | Yes | Yes |
| `pending` | Yes (list only) | No | No | No |
| `rejected` | No | No | No | No |
| `blocked` | No | No | No | No |

---

## 10. KEY SOURCE FILES

### Frontend
- `frontend/src/App.js:417-449` — Route definitions
- `frontend/src/components/Layout/Navigation.js:44-77` — Nav gating
- `frontend/src/pages/PricingPage.js:7-58` — Tier definitions (UI-only)
- `frontend/src/pages/GroupManage.jsx` — Group management UI
- `frontend/src/pages/AdminGroupsPage.jsx` — Site admin console
- `frontend/src/components/Groups/GroupsList.js` — Discovery
- `frontend/src/components/Groups/CreateGroup.js` — Creation
- `frontend/src/components/Groups/GroupDetail.js` — Detail + posts
- `frontend/src/api/groups.js` — 42 API functions
- `frontend/src/hooks/useGroupManage.js` — State management
- `frontend/src/utils/acl.js` — Permission checks

### Backend
- `supabase/migrations/20241209_groups_clean_slate_rls.sql` — RLS policies
- `supabase/migrations/20241211_groups_rate_limits_and_rpcs.sql` — RPCs + rate limits
- `supabase/migrations/20260615_group_moderator_archive_autodelete.sql` — Moderator + archive TTL
