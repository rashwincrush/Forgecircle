# GROUPS & CHAPTERS MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Groups & Chapters module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Live DB verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @ProductManager + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | 3 tiers (Starter/Free, Alumni Plus/$9, Enterprise/Custom) — all UI-only marketing. Zero backend enforcement. |
| **Feature Flags** | 3 flags actively gate the module. 1 zombie flag (`group_posts_enabled`) exists in DB but is never checked in frontend. |
| **Site Roles** | 5 roles (alumni, student, employer, admin, super_admin) govern group access. |
| **Group Roles (DB)** | **ONLY 2 roles** in the active `group_members` table: `admin`, `member`. `moderator` does NOT exist in DB — it is phantom code in `GroupDetail.js` (always false). |
| **Group Roles (Legacy)** | Legacy `group_memberships` table uses enum `group_member_role_enum` with `owner`, `admin`, `member`. The `owner` role FAILS sync to `group_members` due to CHECK constraint mismatch. |
| **Sub-modules** | 4 major sub-modules with 40+ distinct features. |
| **Hard Limits** | Daily creation rate limits (5 users, 50 admins). No per-user caps. |
| **Key Bug** | `isModerator` state in `GroupDetail.js` is always false because DB `group_members.role` CHECK constraint only accepts `'admin'` or `'member'`. All moderator UI paths are dead code. |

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

### 2.1 Groups-Related Feature Flags (Actively Used)

| Flag Name | Default | Gated Element | Frontend Usage | Files |
|-----------|---------|---------------|----------------|-------|
| `groups_enabled` | `true` | Entire `/groups/*` route + nav | `App.js:417`, `Navigation.js:54` | App.js, Navigation.js |
| `group_campaigns_enabled` | `false` | Campaigns tab + create UI | `GroupCampaignsTab.jsx:30` | GroupCampaignsTab.jsx |
| `alumni_giving_enabled` | `false` | Giving Hub bridge in campaigns | `GroupCampaignsTab.jsx:33` | GroupCampaignsTab.jsx |

### 2.2 Zombie Flag (Exists in DB, Never Checked)

| Flag Name | Default | Status | Evidence |
|-----------|---------|--------|----------|
| `group_posts_enabled` | `true` | **ZOMBIE** | Exists in migration `20260610_add_module_feature_flags.sql:24`. NEVER referenced in any Groups frontend component. Posts are always available when `groups_enabled` is true. |

### 2.3 How Flags Work

```
feature_flags table (DB)
  -> get_feature_flags() RPC (SECURITY DEFINER)
    -> useFeatureFlags() hook (React Query, 2-min cache)
      -> useFeatureFlag(flagName) hook (fail-closed)
        -> UI gating (routes, nav, tabs)
```

### 2.4 Admin Toggle Settings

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

### 3.2 Group Roles — ACTIVE TABLE: `group_members` (THE TRUTH)

**CRITICAL FINDING:** The active membership table `group_members` has a CHECK constraint that ONLY allows `'admin'` or `'member'`:

```sql
CONSTRAINT "group_members_role_check" CHECK (
  ("role" = ANY (ARRAY['admin'::"text", 'member'::"text"]))
)
```

**Source:** `schema.sql` lines 25666-25676

| Role | DB Valid? | Description |
|------|-----------|-------------|
| `admin` | YES | Group admin (creator or promoted). Can manage settings, members, posts. |
| `member` | YES | Standard member. Can post (if allowed), comment, react. |
| `moderator` | **NO** | **Does NOT exist in DB.** Frontend `GroupDetail.js` checks `role === 'moderator'` (21 references), but this condition is **always false**. All moderator UI paths are dead code. |
| `pending` | **NO** | `pending` is a **STATUS**, not a ROLE. Stored in `group_members.status`. |

### 3.3 Group Roles — LEGACY TABLE: `group_memberships` (DRIFT RISK)

The legacy `group_memberships` table uses `group_member_role_enum` with values `'owner'`, `'admin'`, `'member'`:

```sql
CREATE TYPE "public"."group_member_role_enum" AS ENUM (
    'owner',
    'admin',
    'member'
);
```

**BUT:** When the sync trigger copies approved memberships from `group_memberships` to `group_members`:
```sql
insert into public.group_members (group_id, user_id, role, status)
values (new.group_id, new.user_id, new.role::text, 'active')
```

If `new.role` is `'owner'`, this **violates** the `group_members_role_check` constraint (which only allows `admin`/`member`). This is a **schema drift bug**.

**Source:** `schema.sql` lines 20645-20647 (trigger), 25674 (constraint)

### 3.4 Complete Permission Matrix By Site Role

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

### 3.5 Group Role Permission Matrix (Within Group) — CORRECTED

| Action | Member | Admin |
|--------|--------|-------|
| View Group | Yes | Yes |
| Post | Yes (if not admin-only) | Yes |
| Delete ANY Post | No | Yes |
| Manage Members | No | Yes |
| Promote/Demote | No | Yes |
| Archive Group | No | Yes |
| Edit Group Settings | No | Yes |
| Manage Pending | No | Yes |
| Invite by Email | No | Yes |
| Create Poll | No | Yes |
| Add Resource | No | Yes |
| Create Announcement | No | Yes |
| Create Campaign | No | Yes |

**Note:** `moderator` is NOT a valid group role in the active `group_members` table. The `GroupDetail.js` component references `isModerator` extensively (21 matches), but because `group_members.role` CHECK constraint rejects `'moderator'`, `isModerator` is **always false** and all moderator-specific UI paths are unreachable dead code.

---

## 4. MODULE -> SUB-MODULE -> FEATURE -> SUB-FEATURE TREE

```
MODULE: Groups & Chapters
|
|- SUB-MODULE 1: Group Discovery
|  |- FEATURE 1.1: Group Listing
|  |  |- SUB: Paginated list (20 items/batch)
|  |  |- SUB: Role-aware visibility (RLS-enforced)
|  |  |- SUB: Group cards (avatar, name, description, tags, member count)
|  |  |- SUB: Responsive grid
|  |- FEATURE 1.2: Search & Filtering
|  |  |- SUB: Text search (client-side)
|  |  |- SUB: Status filter (All/Approved/Pending/Rejected/Archived)
|  |  |- SUB: Privacy filter (All/Public/Private)
|  |  |- SUB: Tag display (up to 3 tags)
|  |- FEATURE 1.3: Group Creation
|     |- SUB: Create form (name, description, category, privacy, tags, avatar)
|     |- SUB: Permission check (alumni/admin only; students blocked)
|     |- SUB: Rate limit (5/day users, 50/day admins)
|     |- SUB: Approval workflow (starts pending)
|     |- SUB: Creator auto-admin (inserted as 'admin' role in group_members)
|     |- SUB: Avatar upload (JPG/PNG, 2MB max)
|     |- SUB: Admin-only posts toggle
|     |- SUB: Duplicate name check (uq_groups_name_norm_active constraint)
|
|- SUB-MODULE 2: Group Detail
|  |- FEATURE 2.1: Group Overview
|  |  |- SUB: Group header (name, avatar, description, tags)
|  |  |- SUB: Membership status badge
|  |  |- SUB: Statistics (member/admin/pending counts) [moderator count is phantom]
|  |  |- SUB: Approval status alert
|  |  |- SUB: Privacy indicator
|  |  |- SUB: Alumni-only badge
|  |- FEATURE 2.2: Posts & Discussions
|  |  |- SUB: Post feed (cursor-based, 10/page, infinite scroll)
|  |  |- SUB: Create post (text + optional image, 5MB)
|  |  |- SUB: Edit post (author or admin)
|  |  |- SUB: Delete post (author or admin) [moderator path is dead code]
|  |  |- SUB: Report post (5 categories + detail)
|  |  |- SUB: Emoji reactions (5 types, persisted to DB)
|  |- FEATURE 2.3: Comments Thread
|  |  |- SUB: Add comment (optimistic update)
|  |  |- SUB: Edit comment (author only)
|  |  |- SUB: Delete comment (author or admin) [moderator path is dead code]
|  |  |- SUB: Realtime updates (Supabase channel)
|  |  |- SUB: Comment avatars
|  |- FEATURE 2.4: Members Tab
|  |  |- SUB: Members list (avatar, name, role, join date)
|  |  |- SUB: Member search (real-time filter)
|  |  |- SUB: Role filter (All/Admin/Member) [Moderator filter is dead code]
|  |  |- SUB: Promote/demote (admin only)
|  |  |- SUB: Remove member (admin only) [moderator path is dead code]
|  |  |- SUB: Admin count warning
|  |- FEATURE 2.5: Pending Members
|  |  |- SUB: Pending requests list
|  |  |- SUB: Approve request (admin only) [moderator path is dead code]
|  |  |- SUB: Reject request (admin only) [moderator path is dead code]
|  |  |- SUB: Invite by email (5/day limit, admin only) [moderator path is dead code]
|  |- FEATURE 2.6: Polls Tab
|  |  |- SUB: Poll list
|  |  |- SUB: Create poll (question, options, multiple choice, end date)
|  |  |- SUB: Vote on poll (one per user)
|  |  |- SUB: Close poll (admin only) [moderator path is dead code]
|  |  |- SUB: Delete poll (admin only) [moderator path is dead code]
|  |- FEATURE 2.7: Resources Tab
|  |  |- SUB: Resource list (title, type, uploader, downloads)
|  |  |- SUB: Add resource (title, description, type, URL/file)
|  |  |- SUB: Pin/unpin resource (admin only) [moderator path is dead code]
|  |  |- SUB: Download resource
|  |  |- SUB: Delete resource (admin only) [moderator path is dead code]
|  |- FEATURE 2.8: Announcements Tab
|  |  |- SUB: Announcement list (image, title, excerpt, author, date)
|  |  |- SUB: Create announcement (title, excerpt, rich text, image)
|  |  |- SUB: Edit announcement (author or admin)
|  |  |- SUB: Delete announcement (author or admin)
|  |  |- SUB: Featured announcements (pinned)
|  |  |- SUB: Read tracking ("New" badge)
|  |  |- SUB: View count tracking
|  |- FEATURE 2.9: Campaigns Tab
|     |- SUB: Campaign list (title, goal, status, dates)
|     |- SUB: Create campaign (title, description, goal amount, dates, anonymous)
|     |- SUB: Campaign status (draft/active/completed/cancelled)
|     |- SUB: Campaign detail page
|     |- SUB: Alumni Giving Hub integration (gated by alumni_giving_enabled)
|
|- SUB-MODULE 3: Group Management
|  |- FEATURE 3.1: Group Settings
|  |  |- SUB: Edit basics (name, description, tags)
|  |  |- SUB: Privacy toggle (public/private)
|  |  |- SUB: Admin-only posts toggle
|  |  |- SUB: Alumni-only toggle
|  |  |- SUB: Group avatar upload/change
|  |- FEATURE 3.2: Member Management
|  |  |- SUB: View all members
|  |  |- SUB: Promote to admin (admin only)
|  |  |- SUB: Demote to member (admin only)
|  |  |- SUB: Remove member (admin only)
|  |  |- SUB: Invite by email (admin only)
|  |- FEATURE 3.3: Pending Management
|  |  |- SUB: View pending requests
|  |  |- SUB: Approve pending (admin only)
|  |  |- SUB: Reject pending (admin only)
|  |- FEATURE 3.4: Advanced Actions
|  |  |- SUB: Archive group (30-day TTL, auto-delete)
|  |  |- SUB: Unarchive group (site admin only)
|  |  |- SUB: Leave group (if not last admin)
|  |  |- SUB: View approval status
|  |- FEATURE 3.5: Statistics & Insights
|     |- SUB: Member count
|     |- SUB: Admin count
|     |- SUB: Pending count
|     |- SUB: Created date
|
|- SUB-MODULE 4: Admin Group Console
   |- FEATURE 4.1: Group Approval Workflow
   |  |- SUB: Pending groups list
   |  |- SUB: Approve group
   |  |- SUB: Reject group (with reason)
   |- FEATURE 4.2: Group Status Management
   |  |- SUB: Status filter
   |  |- SUB: Privacy filter
   |  |- SUB: Status badges (color-coded)
   |- FEATURE 4.3: Search & Discovery
   |  |- SUB: Text search (client-side)
   |- FEATURE 4.4: Archive Management
   |  |- SUB: Archive group (soft-delete)
   |  |- SUB: Unarchive group
   |- FEATURE 4.5: Group Deletion
   |  |- SUB: Delete group (hard delete, cascading)
   |- FEATURE 4.6: Statistics Dashboard
      |- SUB: Total groups count
      |- SUB: Approved count
      |- SUB: Pending count
      |- SUB: Rejected count
      |- SUB: Archived count
      |- SUB: Members per group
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
| `group_posts` | 6 | select member, insert member, update own, update admin, delete own, delete admin |
| `group_comments` | 6 | select member, insert member, update own, update admin, delete own, delete admin |
| `group_post_reactions` | 3 | insert self, delete self, select visible |
| `group_post_reports` | 2 | insert self+approved, select self or admin |

---

## 8. DATABASE SCHEMA: `group_members` vs `group_memberships` (DUAL TABLE ISSUE)

### 8.1 Active Table: `group_members` (Canonical)

**Source:** `schema.sql` lines 25666-25676

```sql
CREATE TABLE IF NOT EXISTS "public"."group_members" (
    "group_id" "uuid" NOT NULL,
    "user_id" "uuid" NOT NULL,
    "role" "text" DEFAULT 'member'::"text" NOT NULL,
    "joined_at" timestamp with time zone DEFAULT "now"(),
    "created_at" timestamp with time zone GENERATED ALWAYS AS ("joined_at") STORED,
    "status" "text" DEFAULT 'active'::"text",
    "updated_at" timestamp with time zone DEFAULT "now"() NOT NULL,
    CONSTRAINT "group_members_role_check" CHECK (("role" = ANY (ARRAY['admin'::"text", 'member'::"text"]))),
    CONSTRAINT "group_members_status_check" CHECK (("status" = ANY (ARRAY['active'::"text", 'pending'::"text", 'left'::"text", 'removed'::"text"])))
);
```

**Characteristics:**
- NO primary key column; uses composite `(group_id, user_id)`
- `role` is plain `text`, NOT the enum
- CHECK constraint ONLY allows `'admin'` or `'member'`
- `status` includes `'active'`, `'pending'`, `'left'`, `'removed'`
- Has `FORCE ROW LEVEL SECURITY`
- Frontend queries this table for live membership data

### 8.2 Legacy Table: `group_memberships` (Deprecated but Synced)

**Source:** `schema.sql` lines 25704-25715

```sql
CREATE TABLE IF NOT EXISTS "public"."group_memberships" (
    "id" "uuid" DEFAULT "gen_random_uuid"() NOT NULL,
    "group_id" "uuid" NOT NULL,
    "user_id" "uuid" DEFAULT "auth"."uid"() NOT NULL,
    "role" "public"."group_member_role_enum" DEFAULT 'member'::"public"."group_member_role_enum" NOT NULL,
    "status" "public"."membership_status_enum" DEFAULT 'pending'::"public"."membership_status_enum" NOT NULL,
    "created_at" timestamp with time zone DEFAULT "now"() NOT NULL
);
```

**Characteristics:**
- Has `id` UUID primary key
- `role` uses `group_member_role_enum`: `'owner'`, `'admin'`, `'member'`
- `status` uses `membership_status_enum`: `'pending'`, `'approved'`, `'rejected'`
- Trigger syncs approved rows to `group_members`
- **BUG:** If `role='owner'`, sync to `group_members` violates CHECK constraint

### 8.3 Schema Drift Summary

| Aspect | group_members (Active) | group_memberships (Legacy) | Impact |
|--------|----------------------|--------------------------|--------|
| Role values | `admin`, `member` | `owner`, `admin`, `member` | `owner` fails sync |
| Role type | plain `text` | `group_member_role_enum` | Type mismatch |
| Status values | `active`, `pending`, `left`, `removed` | `pending`, `approved`, `rejected` | Semantic mismatch |
| PK | None (composite) | `id` UUID | — |
| Frontend source | YES (canonical) | NO (legacy) | — |

---

## 9. GROUP LIFECYCLE STATES

| State | `is_approved` | `is_rejected` | `is_archived` | `archived_at` | Visible To |
|-------|--------------|---------------|---------------|---------------|-----------|
| Pending | false | false | false | null | Creator + site admins |
| Approved | true | false | false | null | All (if public) |
| Rejected | false | true | false | null | Creator + site admins |
| Archived | true | false | true | timestamp | Members (read-only) |
| Deleted | — | — | — | — | Nobody |

**Auto-delete:** Archived groups deleted after `archive_ttl_days` (default 30) via cron job at 2 AM UTC.

---

## 10. APPROVAL STATUS GATES

| User Status | View Groups? | Join? | Create? | Post? |
|-------------|-------------|-------|---------|-------|
| `approved` | Yes | Yes | Yes | Yes |
| `pending` | Yes (list only) | No | No | No |
| `rejected` | No | No | No | No |
| `blocked` | No | No | No | No |

---

## 11. KNOWN BUGS & DRIFT

### 11.1 P1 — Phantom `moderator` Role in Frontend

**File:** `frontend/src/components/Groups/GroupDetail.js` (21 matches)
**Evidence:**
- Line 93: `const [isModerator, setIsModerator] = useState(false);`
- Line 229: `const isModeratorRole = results[2]?.role === 'moderator';`
- Line 246: `setIsModerator(results[2]?.role === 'moderator');`
- Lines 1125, 1700, 1737, 1797, 1891, 1978, 2019, etc.: Moderator-gated UI paths

**Root Cause:** `group_members.role` CHECK constraint only accepts `'admin'` or `'member'`. `'moderator'` is rejected at the DB level.

**Impact:** `isModerator` is **always false**. All UI paths that check `isModerator` are dead code. The intended "moderator" functionality (managing pending members, deleting posts, etc.) is effectively disabled.

**Fix Required:** Either:
1. Add `'moderator'` to the `group_members_role_check` constraint, OR
2. Remove all `isModerator` references from frontend to clean up dead code.

### 11.2 P2 — `owner` Role Sync Failure

**Evidence:** `schema.sql` lines 20645-20647 (trigger), 25674 (constraint)

The `group_memberships` table allows `'owner'` role. When the sync trigger copies to `group_members`, the CHECK constraint rejects it. This means:
- Any membership created as `'owner'` in the legacy table will fail to sync
- The `add_creator_to_group_members()` trigger sets the creator as `'admin'` (not `'owner'`) in `group_members`, which works
- But legacy data or direct inserts with `'owner'` will cause sync failures

### 11.3 P2 — Zombie `group_posts_enabled` Feature Flag

**Evidence:** Migration `20260610_add_module_feature_flags.sql:24` inserts `'group_posts_enabled', true`.
**Zero frontend references** to this flag in any Groups component.

Posts are always available when `groups_enabled` is true. The flag serves no purpose and should be removed or wired up.

### 11.4 P3 — Dual Table Query Drift

Some frontend code may query `group_memberships` (legacy) instead of `group_members` (canonical). The `GROUPS_LOGIC_MAP.md` documents this as bug **G-SEC-01**:
> "Pending request: `group_memberships` (LEGACY TABLE — G-SEC-01 BUG) -> queries `status='pending'` in `group_memberships` -> Should query `group_members` with `status='pending'` instead"

---

## 12. KEY SOURCE FILES

### Frontend
- `frontend/src/App.js:417-449` — Route definitions
- `frontend/src/components/Layout/Navigation.js:44-77` — Nav gating
- `frontend/src/pages/PricingPage.js:7-58` — Tier definitions (UI-only)
- `frontend/src/pages/GroupManage.jsx` — Group management UI
- `frontend/src/pages/AdminGroupsPage.jsx` — Site admin console
- `frontend/src/components/Groups/GroupsList.js` — Discovery
- `frontend/src/components/Groups/CreateGroup.js` — Creation
- `frontend/src/components/Groups/GroupDetail.js` — Detail + posts (contains phantom moderator code)
- `frontend/src/api/groups.js` — 42 API functions
- `frontend/src/hooks/useGroupManage.js` — State management
- `frontend/src/utils/acl.js` — Permission checks

### Backend
- `supabase/migrations/20241209_groups_clean_slate_rls.sql` — RLS policies
- `supabase/migrations/20241211_groups_rate_limits_and_rpcs.sql` — RPCs + rate limits
- `supabase/migrations/20260615_group_moderator_archive_autodelete.sql` — Moderator + archive TTL
- `schema.sql:25666-25676` — `group_members` table definition
- `schema.sql:25704-25715` — `group_memberships` legacy table definition
- `schema.sql:20645-20647` — Sync trigger (owner role bug)

---

## 13. CLAIMSAFETY CHECKPOINT

```
Status:         proven (5 site roles, 2 valid group roles, 3 active feature flags)
                proven (tiers are UI-only, no backend enforcement)
                proven (moderator is phantom code — 21 refs in GroupDetail.js, always false)
                proven (group_posts_enabled is zombie flag — 0 frontend refs)
                proven (group_members vs group_memberships schema drift)
                assumed (no runtime feature flag management UI exists)
                unknown (whether role_permissions junction table is populated)
                unknown (full list of RPCs that gate on group-related feature flags)

Allowed claim:  The Groups module has 2 valid group roles (admin, member) in the
                active DB table. Moderator references in frontend are dead code.
                3 feature flags actively gate the module. Tiers have zero enforcement.

Forbidden claim: The module supports 4 group roles including moderator.
                The group_posts_enabled flag controls post visibility.
                There is a working subscription/tier system for groups.

Next action:    1. Fix or remove phantom moderator code in GroupDetail.js
                2. Fix owner role sync between group_memberships -> group_members
                3. Remove or wire up zombie group_posts_enabled flag
```
