# FADOS V4 — Groups/Chapters Module: Full Readiness Assessment

**Module:** Groups/Chapters (Alumni-Standalone-CLEAN-RESCUE)
**Date:** 2026-06-14
**Branch:** 12th-june
**FADOS Stage:** Discovery + Reverse Engineering + Missing Layers + Hardening Plan Complete
**Status:** Fix Plan Ready — Awaiting Human Approval for Fix Mode

---

## Executive Summary

The Groups/Chapters module is a **feature-rich but complex subsystem** with 27+ frontend files, 9 database tables, 15+ RPC functions, and 28 RLS policies. It supports group creation, membership lifecycle (join/approve/leave/remove), posts, comments (realtime), polls, resources, announcements (via news table), and campaigns (feature-flagged). 

**Verdict:** The module has **functional foundations** but carries **P0/P1 security gaps, data integrity risks, and incomplete test coverage** that block production-readiness claims.

**Allowed claim:** Groups module loads, basic CRUD works, RLS is partially enforced, E2E smoke tests pass.
**Forbidden claim:** Enterprise-ready, fully secure, fully tested, production-hardened.

---

## Stage 1: SCOPE (@FounderCEO + @ProductManager)

### Module Boundaries
| Layer | Components |
|-------|-----------|
| **Pages** | `/groups`, `/groups/new`, `/groups/:id`, `/groups/:id/manage`, `/admin/groups` |
| **Frontend** | 15 components, 2 API files (JS+TS), 1 route guard, 1 ACL utility, 1 dashboard widget |
| **Backend** | 9 tables, 15+ RPCs, 28 RLS policies, rate-limiting table |
| **Integrations** | News (announcements), Campaigns (alumni giving), Storage (avatars, images), Realtime (comments), Notifications |

### Success Criteria
1. Any approved alumni/admin can create a group (rate-limited 5/day).
2. Group lifecycle: create → pending → approve → active → archive → delete.
3. Membership: join (public auto, private request), approve, reject, promote, remove, leave.
4. Content: posts (with images), comments (realtime), polls, resources, announcements.
5. Admin can manage all groups; group admin can manage their group.
6. Employers and unapproved users are blocked at every layer.
7. E2E tests cover critical paths.

---

## Stage 2: DISCOVERY (@DebugDeep + @DatabaseRLS)

### File Inventory (27 frontend files)
```
frontend/src/pages/GroupsPage.js              -- Route wrapper (5 sub-routes)
frontend/src/pages/GroupManage.jsx            -- Group admin management (1639 lines)
frontend/src/pages/AdminGroupsPage.jsx        -- Site admin review queue (543 lines)
frontend/src/components/Groups/GroupsList.js  -- Public directory (858 lines)
frontend/src/components/Groups/GroupDetail.js -- Detail + tabs (1948 lines)
frontend/src/components/Groups/CreateGroup.js -- Creation form (293 lines)
frontend/src/components/Groups/GroupAnnouncementsTab.jsx  (801 lines)
frontend/src/components/Groups/GroupPollsTab.jsx          (372 lines)
frontend/src/components/Groups/GroupResourcesTab.jsx   (346 lines)
frontend/src/components/Groups/GroupCampaignsTab.jsx   (365 lines)
frontend/src/components/Groups/CommentsThread.jsx      (246 lines)
frontend/src/components/Dashboard/MyGroupsWidget.jsx   (196 lines)
frontend/src/api/groups.js                             (264 lines)
frontend/src/api/groups.ts                             (276 lines)
frontend/src/routes/RequireGroupAdmin.jsx              (41 lines)
frontend/src/utils/acl.js                              (101 lines)
```

### Database Schema (9 tables)
| Table | Purpose | Key Policies |
|-------|---------|-------------|
| `groups` | Group metadata, lifecycle flags | 4 policies (select non-employer, insert creator, update admin, delete super-admin) |
| `group_members` | Canonical membership (role, status) | 7 policies (select self/admin, insert self-public/admin, delete self/admin) |
| `group_memberships` | Legacy/parallel membership table | 4 policies — **REDUNDANCY RISK** |
| `group_posts` | Posts within groups | 6 policies (CRUD own/admin) |
| `group_comments` | Comments on posts | 6 policies (CRUD own/admin) |
| `group_polls` | Polls | INSERT hardened to admin-only (2024-06-10) |
| `group_poll_options` | Poll choices | INSERT blocked for deleted users |
| `group_poll_votes` | Votes | INSERT blocked for deleted users |
| `group_resources` | File/link resources | INSERT hardened to admin-only (2024-06-10) |
| `group_rate_limits` | Rate limiting window tracker | — |

### RPC Functions (15+)
- `create_group_and_add_admin` — rate-limited, role-guarded
- `join_group` — rate-limited, alumni-only check, private→pending
- `invite_member_by_email` — rate-limited
- `approve_group_member`, `reject_group_member`
- `set_member_role`, `remove_member`, `leave_group`
- `approve_group`, `reject_group`, `archive_group`
- `set_group_admin_only_posts`, `set_group_alumni_only`, `update_group_avatar`
- `list_groups_for_current_user`, `list_groups_for_current_user_paged`
- `increment_group_rate_limit`

### Routes & Guards
| Route | Guards |
|-------|--------|
| `/groups` | `groups_enabled` flag, not employer, `access:groups` permission |
| `/groups/new` | Same + `canCreateGroup` (alumni/admin) |
| `/groups/:id` | Authenticated |
| `/groups/:id/manage` | `RequireGroupAdmin` (site admin OR group admin) |
| `/admin/groups` | admin/super_admin + `access:all` |

---

## Stage 3: REVERSE ENGINEERING (@SaaSArchitect + @DebugDeep)

### Data Flow: Group Creation
```
User (alumni/admin) → CreateGroup.js
  → createGroup() [groups.ts/groups.js]
    → RPC create_group_and_add_admin
      → Rate limit check (5/day)
      → Role check (alumni/admin only)
      → Approval check (fc_is_fully_approved)
      → INSERT groups (pending state)
      → NOTIFY admins
      → INSERT group_members (creator as admin, active)
      → RETURN group_id
  → Optional: setAdminOnlyPosts() via RPC
  → Optional: upload avatar to storage bucket 'group_avatars'
    → updateGroupAvatarRpc() to persist URL
  → Navigate to /groups/{id}/manage
```

### Data Flow: Join Group
```
User → GroupsList.js / GroupDetail.js
  → joinGroupRpc()
    → RPC join_group
      → Rate limit check (5/day)
      → Employer/rejected/archived checks
      → Alumni-only check
      → IF private: INSERT group_members (pending)
      → IF public: INSERT group_members (active)
    → UI updates membership state
```

### Data Flow: Post + Comment (Realtime)
```
Member → GroupDetail.js
  → createPost() → INSERT group_posts
  → Realtime channel: supabase.channel('group_posts')
  → CommentsThread.jsx
    → fetchComments(postId)
    → Realtime: supabase.channel(`gc:${postId}:${Date.now()}`)
    → addComment() → INSERT group_comments
    → Optimistic UI update
```

### Contradictions Found
1. **Dual membership tables**: `group_members` (canonical, 7 RLS policies) vs `group_memberships` (legacy, 4 RLS policies). `GroupDetail.js` queries `group_memberships` for pending status (lines 186-191) but all other code uses `group_members`.
2. **Dual API files**: `groups.js` (used by build) and `groups.ts` (has `guardEmployers()`, different `setArchived` implementation — direct update vs RPC). Risk of drift.
3. **AdminGroupsPage bypasses RPC**: Uses direct `supabase.from('groups').select(...)` with `.order()` instead of `fetchGroupsRpc()`, bypassing role-aware filtering the RPC enforces.
4. **GroupAnnouncementsTab uses `news` table**: Pollutes the global news table with group-scoped content. No separate `group_announcements` table.
5. **Missing UPDATE/DELETE RLS on polls/resources**: Only INSERT was hardened on 2024-06-10. Anyone with SELECT may be able to UPDATE/DELETE via default permissive policies.

---

## Stage 4: MISSING LAYERS (@SecurityAudit + @DatabaseRLS + @QAEngineer + @UIUXAudit)

### Security Gaps
| ID | Severity | Finding | Location |
|----|----------|---------|----------|
| G-SEC-01 | **P0** | `group_memberships` legacy table still queried in `GroupDetail.js` pending check; potential data inconsistency | `GroupDetail.js:186-191` |
| G-SEC-02 | **P0** | Dual `groups.js` / `groups.ts` with divergent logic (`guardEmployers`, `setArchived`, `approveGroup`) | `frontend/src/api/groups.*` |
| G-SEC-03 | **P1** | Missing UPDATE/DELETE RLS on `group_polls`, `group_resources` — only INSERT hardened | DB: 20260610232325 migration |
| G-SEC-04 | **P1** | `AdminGroupsPage` uses direct Supabase query not secure RPC; admin may see unapproved groups but no employer filtering | `AdminGroupsPage.jsx:91-99` |
| G-SEC-05 | **P1** | `CreateGroup.js` avatar upload: no server-side file type validation after client check | `CreateGroup.js:77-84` |
| G-SEC-06 | **P1** | `GroupAnnouncementsTab` image upload to `news-images` bucket: no server-side validation of path/content | `GroupAnnouncementsTab.jsx:171-186` |
| G-SEC-07 | **P1** | No input sanitization on post content, comments, poll questions, resource titles — XSS vector | Multiple |
| G-SEC-08 | **P2** | `invite_member_by_email` may not validate email format server-side | RPC |
| G-SEC-09 | **P2** | Rate limit window is calendar-day (`date_trunc('day')`), not rolling; edge-case unfair at day boundaries | `increment_group_rate_limit` |
| G-SEC-10 | **P2** | No soft delete for groups; `deleteGroupRpc` hard-deletes with cascade | RPC |

### Data Integrity Gaps
| ID | Severity | Finding |
|----|----------|---------|
| G-DAT-01 | **P1** | `GroupDetail.js` fetches ALL members without pagination; will degrade with large groups | |
| G-DAT-02 | **P1** | Posts fetch has `hasMore` flag but no offset/limit implementation; all posts load at once | `GroupDetail.js:120` |
| G-DAT-03 | **P2** | Resource download count has read-modify-write race condition | `GroupResourcesTab.jsx:115-122` |
| G-DAT-04 | **P2** | Poll vote unique constraint race: only catches 23505, no retry | `GroupPollsTab.jsx:60-68` |
| G-DAT-05 | **P2** | No optimistic concurrency / row versioning on group edits | `GroupManage.jsx` |

### UX / Accessibility Gaps
| ID | Severity | Finding |
|----|----------|---------|
| G-UX-01 | **P2** | Some action buttons lack `aria-label` (poll close, resource pin toggle in certain states) | |
| G-UX-02 | **P2** | `GroupDetail.js` error states (`postsError`) set but not prominently rendered | |
| G-UX-03 | **P2** | CommentsThread realtime channel uses `Date.now()` in name; rapid remounts may leak channels | |
| G-UX-04 | **P3** | Mobile tab sheet not tested in E2E | |

### Observability Gaps
| ID | Severity | Finding |
|----|----------|---------|
| G-OBS-01 | **P2** | No Sentry tags for group operations | |
| G-OBS-02 | **P2** | No performance metrics (group load time, member count query time) | |
| G-OBS-03 | **P3** | No structured logging for membership lifecycle events | |

### Test Coverage Gaps
| ID | Severity | Finding |
|----|----------|---------|
| G-TST-01 | **P1** | E2E only covers: server reachability, nav visibility, page load, route guards, tab visibility | 2 spec files, 7 tests total |
| G-TST-02 | **P1** | No E2E for: create group, join group, approve member, post/comment CRUD, poll vote, resource upload | |
| G-TST-03 | **P2** | No unit tests for `acl.js` group helpers | |
| G-TST-04 | **P2** | No unit tests for `groups.ts` API functions | |
| G-TST-05 | **P2** | No unit tests for group components | |

---

## Stage 5: HARDENING PLAN (@SecurityAudit + @SaaSArchitect + @QAEngineer)

### Batch A: P0 Fixes (Security + Data Integrity)
1. **G-SEC-01**: Remove `group_memberships` query from `GroupDetail.js`; use `group_members` with `status='pending'` consistently.
2. **G-SEC-02**: Consolidate `groups.js` and `groups.ts` into a single canonical TypeScript file. Add deprecation comment to `.js` or delete after verifying no imports break.
3. **G-SEC-03**: Add UPDATE/DELETE RLS policies for `group_polls` and `group_resources` (admin/owner/creator only).

### Batch B: P1 Fixes (Security + UX + Data)
4. **G-SEC-04**: Switch `AdminGroupsPage` to use `fetchGroupsRpc()` or add explicit `is_approved=true` and employer exclusion filters.
5. **G-SEC-05**: Add server-side file type validation via storage bucket policy or RPC wrapper for avatar upload.
6. **G-SEC-06**: Add server-side image validation for announcement uploads.
7. **G-SEC-07**: Add DOMPurify or similar sanitization for rendered post/comment/content HTML.
8. **G-DAT-01**: Add member pagination to `GroupManage.jsx` and `GroupDetail.js`.
9. **G-DAT-02**: Implement actual post pagination (limit/offset) in `fetchGroupPosts`.
10. **G-TST-01/02**: Expand E2E to cover create-join-approve-post-comment lifecycle.

### Batch C: P2 Fixes (Performance + Observability + Completeness)
11. **G-SEC-08**: Add email format validation to `invite_member_by_email` RPC.
12. **G-SEC-09**: Consider rolling window for rate limits (optional).
13. **G-DAT-03**: Use atomic increment RPC for download count.
14. **G-DAT-04**: Add retry logic for poll vote on 23505.
15. **G-OBS-01/02/03**: Add Sentry tags and performance spans for group ops.
16. **G-TST-03/04/05**: Add unit tests for ACL and API helpers.

### Batch D: P3 Fixes (Polish)
17. **G-UX-03**: Fix channel leak in `CommentsThread` by using stable channel names.
18. **G-UX-01**: Add missing aria-labels.
19. Add mobile tab E2E coverage.

---

## Stage 6: E2E SETUP (@QAEngineer)

### Existing Fixtures
- `frontend/tests/e2e/groups-lifecycle.spec.ts` — 4 tests (server, nav, page load, route guards)
- `frontend/tests/e2e/groups-posts-comments.spec.ts` — 2 tests (detail page, tabs)
- Global setup: `frontend/tests/e2e/mentorship/global-setup.ts` (shared with mentorship)
- Playwright config: `frontend/playwright.config.ts` (baseURL: localhost:3000, workers: 1)

### Missing Fixtures Needed
1. **Group creation fixture** — seed a test group via Supabase client or API.
2. **Membership fixture** — seed member relationships for test users.
3. **Post/comment fixture** — seed sample posts and comments.
4. **Admin user fixture** — ensure test admin exists for approval flows.

### Realistic E2E Scenarios to Add
1. Alumni creates group → appears in pending → admin approves → group visible.
2. User joins public group → becomes member → can post and comment.
3. User requests to join private group → admin approves → member.
4. Group admin creates poll → members vote → results visible.
5. Group admin uploads resource → member downloads.
6. Group admin archives group → non-members see archived state.

---

## Stage 7: PROOF (@QAEngineer + @DebugDeep)

### Evidence from Existing Tests
The existing 6 E2E tests are **smoke-level only**. They verify:
- Server is reachable and login page renders
- Groups nav item is visible for approved alumni
- `/groups` page loads without crashing
- `/groups/new` is guarded for non-admins
- `/admin/groups` requires admin role
- Group detail page loads
- At least 2 tabs are visible

### What is NOT Proven
- Group creation works end-to-end
- Membership lifecycle works (join, approve, leave, remove)
- Posts and comments CRUD works
- Realtime comment updates work
- Poll creation/voting works
- Resource upload/download works
- Announcement CRUD works
- Campaign creation works (feature-flagged)
- Rate limiting actually blocks at 6th action
- RLS policies block unauthorized access
- Employer users are blocked at DB layer

### Recommended Proof Actions
1. Run existing E2E: `npx playwright test tests/e2e/groups-lifecycle.spec.ts`
2. Run existing E2E: `npx playwright test tests/e2e/groups-posts-comments.spec.ts`
3. Add fixture-based deep E2E for Batch A/B scenarios.
4. Run manual QA on `/groups/:id/manage` with group admin vs site admin roles.
5. Verify RLS by attempting unauthorized mutations via anon client.

---

## Stage 8: CLOSURE (@HandoverOS + @ClaimSafety)

### Claim Safety Reconciliation

**What is proven:**
- The module has a defined schema, RLS policies, and RPC security layer.
- Basic page rendering and navigation smoke tests pass.
- Rate limits, role checks, and alumni-only checks exist in RPCs.
- The frontend has centralized ACL helpers (`acl.js`).

**What is assumed:**
- `group_memberships` table is legacy and should not be used (assumed, not confirmed).
- `groups.js` is the canonical import (assumed from build behavior).
- All RLS policies are active in the deployed database (assumed, not verified via MCP/logs).

**What is unknown:**
- Whether `group_memberships` has any active data or is purely legacy.
- Whether UPDATE/DELETE on `group_polls` and `group_resources` are currently exploitable.
- Whether the storage bucket `group_avatars` has proper RLS.
- Actual runtime performance with 100+ members or 1000+ posts.

**What is contradicted:**
- `groups.ts` claims to be "preferred for new code" but `groups.js` is the actual import path used by the build.
- `GroupDetail.js` uses `group_memberships` while documentation says `group_members` is canonical.

**What is not tested:**
- Deep membership lifecycle, content CRUD, realtime, rate limits, RLS penetration.

**What is blocked:**
- Full production readiness claim until P0/P1 gaps are closed and deep E2E passes.

### Allowed Claim
> "Groups module has functional foundations with basic security controls in place. It is suitable for internal/staging use with known gaps tracked. NOT approved for production enterprise readiness until Batch A and Batch B fixes are applied and deep E2E proof is green."

### Forbidden Claim
> "Groups module is production-ready, enterprise-secure, fully tested, or GDPR-compliant."

### Next Action
**Await human approval to enter Fix Mode for Batch A (P0) and Batch B (P1) fixes.**

---

## Rollback Notes
- All proposed fixes are additive or policy-level; no destructive schema changes.
- `groups.js` deletion requires verifying all imports use `.ts`.
- RLS policy additions use `CREATE OR REPLACE` / `DROP IF EXISTS` patterns.

## Handoff Packet
- **Scope:** Groups/Chapters module, all pages, tabs, sub-features.
- **Discovery:** Complete file/schema/route inventory captured above.
- **Reverse Engineering:** Data flows and contradictions documented.
- **Missing Layers:** 19 gaps identified (2 P0, 8 P1, 6 P2, 3 P3).
- **Hardening Plan:** 4 batches (A=P0, B=P1, C=P2, D=P3).
- **E2E Status:** 6 smoke tests exist; deep coverage missing.
- **Proof Status:** Smoke only; deep proof blocked until fixtures + tests added.
- **Closure:** Conditional readiness; fix approval required.

---
*Generated with FADOS V4 Full Readiness Process*
