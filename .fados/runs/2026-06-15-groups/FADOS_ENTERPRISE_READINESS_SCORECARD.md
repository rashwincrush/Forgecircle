# FADOS Enterprise Readiness Scorecard — Groups & Chapters Module

**Module:** Groups & Chapters  
**Audit Date:** 2026-06-15  
**Auditor:** FADOS V4 Discovery + Fix Mode  
**Branch:** `14th-June-9PM`

---

## Executive Summary

| Dimension | Score | Weight | Weighted |
|-----------|-------|--------|----------|
| **Functionality** | 95 | 0.20 | 19.0 |
| **Security** | 80 | 0.20 | 16.0 |
| **Data Integrity** | 75 | 0.15 | 11.25 |
| **UX / Accessibility** | 70 | 0.10 | 7.0 |
| **Observability** | 60 | 0.10 | 6.0 |
| **Resilience** | 70 | 0.10 | 7.0 |
| **Release Readiness** | 85 | 0.10 | 8.5 |
| **Enterprise Compliance** | 55 | 0.05 | 2.75 |
| **TOTAL** | — | **1.00** | **77.5** |

**Capped Score:** **78/100**

---

## 1. Functionality (95/100)

### What Works
- Full CRUD for groups (create, read, update, archive)
- Membership lifecycle (join, approve, reject, invite, leave, remove)
- Posts & comments with realtime updates
- Polls, resources, announcements, campaigns (feature-flagged)
- Admin queue for group approval
- E2E suite: **14/14 pass** (100%)

### Gaps
- **P2:** No server-side pagination on group list (client-side only, breaks at >100 groups)
- **P3:** Campaigns tab is gated by `group_campaigns_enabled` (false by default) with no admin UI to toggle
- **P3:** Alumni Giving Hub integration for campaigns is mock/stub level

### Evidence
- `tests/e2e/groups-deep.spec.ts` — 7 deep tests all green
- `tests/e2e/groups-lifecycle.spec.ts` — 5 lifecycle tests all green
- `tests/e2e/groups-posts-comments.spec.ts` — 2 tests all green

---

## 2. Security (80/100)

### What Works
- Row Level Security (RLS) enabled on all groups tables (`groups`, `group_members`, `group_posts`, etc.)
- RPCs are `SECURITY DEFINER` with proper auth checks (`auth.uid()`, `app_role_of()`)
- Rate limits: 5/day for users, 50/day for admins on group creation; 20/day on invites
- Employer role is blocked from all group mutations (`guardEmployers()`)
- Feature flags are fail-closed (`useFeatureFlag` hook defaults to false)
- Group admin approval workflow prevents unauthorized public groups

### Gaps
- **P1:** `sync_membership_to_members` trigger maps legacy `group_memberships.role` directly to `group_members.role`. If legacy role is `'owner'`, it violates the `group_members_role_check` constraint. **Migration created to fix.**
- **P2:** No audit trail for group setting changes (name, privacy, admin-only posts). Only membership changes are audited.
- **P2:** `group_posts` and `group_comments` soft-delete exists but no hard-delete TTL for reported/abusive content.
- **P3:** No rate limit on post creation (only group creation and invites are rate-limited).

### Evidence
- `schema.sql` lines 33235-33277 — RLS policies on `group_members`
- `schema.sql` lines 4987-5078 — `create_group_and_add_admin` SECURITY DEFINER RPC
- `supabase/migrations/20260615_fix_group_membership_sync_owner.sql` — schema drift fix

---

## 3. Data Integrity (75/100)

### What Works
- `uq_groups_name_norm_active` prevents duplicate active group names
- `group_members` has composite PK `(group_id, user_id)`
- `prevent_last_admin` trigger ensures at least one admin per group
- Archive/unarchive preserves TTL and tracks `archived_at`/`unarchived_at`

### Gaps
- **P1:** Legacy `group_memberships` table still exists and has a sync trigger. Two sources of truth = drift risk.
- **P2:** No foreign-key cascade from `profiles` → `group_members`. If a user is deleted, their membership rows may orphan.
- **P2:** `group_posts` has `author:profiles` relationship but no `ON DELETE SET NULL` or cascade.
- **P3:** `group_members` `status` defaults to `'active'` but the sync trigger from `group_memberships` only fires on `status = 'approved'`. Pending legacy memberships are silently ignored.

---

## 4. UX / Accessibility (70/100)

### What Works
- Responsive grid for group cards
- Tab-based navigation on group detail and manage pages
- Loading states and empty states on all tabs
- Toast notifications for success/error
- Mobile tab bar on manage page

### Gaps
- **P2:** `text-ocean-600` color contrast fails WCAG AA (3.91:1, needs 4.5:1). Affects 217 files globally.
- **P2:** No `aria-live` region for realtime comment updates.
- **P3:** Poll creation form has no keyboard-accessible date picker.
- **P3:** Resource download links may not have clear accessible names.

---

## 5. Observability (60/100)

### What Works
- `logger` utility used in group API functions
- `log_group_action` RPC for membership audit trail
- `group_membership_audit` table records promote/demote/remove actions

### Gaps
- **P2:** No structured logging for group creation failures (rate limits, duplicate names).
- **P2:** No metrics on group engagement (post frequency, member growth).
- **P3:** No error boundary on GroupDetail — a render crash takes down the whole page.

---

## 6. Resilience (70/100)

### What Works
- Rate limits on creation and invites prevent abuse
- `last-admin` guard prevents admin removal from orphaning a group
- Archive/unarchive with 30-day TTL auto-cleanup function exists
- `ensureValidSession()` guards all mutations

### Gaps
- **P1:** No circuit breaker on avatar upload failures. A storage outage breaks group creation.
- **P2:** `createGroup` in `api/groups.js` does a direct `.update()` on `groups` table AFTER the RPC. If this fails, the group exists but has no category.
- **P2:** No retry logic on Supabase realtime channel disconnects for comments.
- **P3:** `group_rate_limits` table has no cleanup for expired windows. Table will grow indefinitely.

---

## 7. Release Readiness (85/100)

### What Works
- E2E suite: **14/14 pass** (100%)
- Build: Clean (0 compile errors)
- Feature flags gate incomplete sub-modules (campaigns)
- Migration files are idempotent (`IF EXISTS` / `IF NOT EXISTS`)

### Gaps
- **P2:** No Groups-specific DB RLS policy verification test (like mentorship has).
- **P3:** No load test for group post feed at scale.

---

## 8. Enterprise Compliance (55/100)

### What Works
- GDPR-style deletion: archive + TTL for groups
- Role-based access control (site roles + group roles)
- Feature flags allow gradual rollout

### Gaps
- **P0:** No data retention policy for `group_posts` content. Posts persist forever unless manually deleted.
- **P1:** No encryption at rest for sensitive group resources (uploaded files in Supabase Storage).
- **P2:** No audit log for group setting changes (privacy toggle, admin-only posts).
- **P2:** No export functionality for group data (GDPR right to portability).
- **P3:** Tier enforcement is UI-only; no backend validation.

---

## P0-P3 Remediation Tracker

| Priority | Item | Status | Evidence |
|----------|------|--------|----------|
| P0 | Data retention policy for group posts | OPEN | No TTL on `group_posts` |
| P1 | `sync_membership_to_members` maps `owner` → `admin` | **FIXED** | `20260615_fix_group_membership_sync_owner.sql` |
| P1 | Encryption at rest for group resources | OPEN | Storage bucket `group_resources` has no encryption config |
| P2 | Server-side pagination on group list | OPEN | `fetchGroups()` loads all rows client-side |
| P2 | Audit log for group setting changes | OPEN | No table tracks name/privacy changes |
| P2 | Avatar upload circuit breaker | OPEN | `CreateGroup.js` blocks on upload failure |
| P2 | Color contrast WCAG AA | OPEN | 217 files use `text-ocean-600` |
| P3 | Admin UI for feature flags | OPEN | Must edit DB directly |
| P3 | Rate limit on post creation | OPEN | Only group creation and invites are rate-limited |

---

## Path to 85+

1. Apply `20260615_fix_group_membership_sync_owner.sql` migration to production DB
2. Add server-side pagination to group list (replace `fetchGroups()` with `fetchGroupsPagedRpc()`)
3. Add audit logging for group setting changes
4. Fix `text-ocean-600` → `text-ocean-700` in global link styles
5. Add DB RLS policy verification test for Groups
6. Implement data retention TTL for `group_posts` (auto-archive after N days)

## Path to 90+

7. Add encryption at rest for Supabase Storage buckets
8. Add circuit breaker / graceful degradation for avatar upload
9. Add structured error logging for group mutations
10. Implement GDPR data export for group members

---

*Scorecard generated by FADOS V4 — Groups & Chapters Module Audit*  
*Commit: `139b4be` — groups(e2e): Fix E2E suite — port 3001→3000, tab navigation, rate-limit resilience*
