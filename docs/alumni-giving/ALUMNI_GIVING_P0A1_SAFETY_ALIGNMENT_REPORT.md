# ALUMNI GIVING HUB — P0A.1 SAFETY ALIGNMENT REPORT

**Repository:** `/Users/ashwin/Desktop/AI Projects/Alumni-Standalone-CLEAN-RESCUE`
**Date:** 2026-06-12
**Phase:** P0A.1 — Role Eligibility Tightening
**Mode:** FIX MODE
**Business Lock:** Default contributor eligibility = approved alumni only. No admin/mentor contribution by default.

---

## 1. Executive Summary

P0A created the Alumni Giving hub tables, RPCs, and legacy security patches. However, the P0A report noted that legacy patched RPCs allowed `admin`, `super_admin`, and `mentor` roles to contribute by default. This is wider than the business lock, which states:

- Default contributor eligibility: **approved alumni only**.
- Admin/super_admin may **verify/confirm/reject** through admin-only RPCs, but should **not contribute** through their admin role by default.
- Mentor should **not** be a contributor by default unless they hold an approved alumni profile.
- Students may be supported later **only** through an item-level eligibility flag (`allow_students`).
- Employer, guest, rejected, pending, blocked users must remain blocked.

P0A.1 tightens all role checks to match the business lock. No new tables, no UI changes, no data migration.

---

## 2. Files Changed

| File | Status | Changes |
|------|--------|---------|
| `supabase/migrations/20260612_alumni_giving_legacy_security_patch.sql` | **Edited** (untracked) | 4 RPC patches tightened to alumni-only default |
| `supabase/migrations/20260612_alumni_giving_hub_rpc.sql` | **Edited** (untracked) | `can_user_contribute_to_item` admin/mentor block removed |

No frontend files modified in P0A.1. No FADOS files touched. No env/secrets touched.

---

## 3. RPCs Changed — Before / After

### 3.1 `assert_approved_alumni_or_eligible_role(uuid)`
**Location:** `20260612_alumni_giving_legacy_security_patch.sql`

| Aspect | Before (P0A) | After (P0A.1) |
|--------|-------------|---------------|
| Role check | `role IN ('alumni', 'admin', 'super_admin', 'mentor')` | `role = 'alumni'` |
| Allowed roles | alumni, admin, super_admin, mentor | alumni **only** |
| Error message | "Your role (%) is not eligible by default." | "Your role (%) is not eligible by default." (same) |

**Rationale:** This helper was named `assert_approved_alumni_or_eligible_role` but the "eligible" part was too broad. It now strictly asserts approved alumni.

---

### 3.2 `get_event_payment_info(p_event_id uuid)`
**Location:** `20260612_alumni_giving_legacy_security_patch.sql`

| Aspect | Before (P0A) | After (P0A.1) |
|--------|-------------|---------------|
| Blocked check | `is_user_blocked()` | Kept |
| Profile check | None | Added: profile exists, `approval_status = approved`, `role = alumni` |
| Rejected check | None | Added: raises exception |
| Pending check | None | Added: raises exception |
| Role check | None | `role != 'alumni'` raises exception |

**Rationale:** Previously, rejected/pending/non-alumni users could still read payment instructions. Now aligned with submission eligibility.

---

### 3.3 `submit_event_payment(...)`
**Location:** `20260612_alumni_giving_legacy_security_patch.sql`

| Aspect | Before (P0A) | After (P0A.1) |
|--------|-------------|---------------|
| Blocked check | `is_user_blocked()` | Kept |
| Rejected check | `approval_status = 'rejected'` | Kept |
| Pending check | `approval_status = 'pending'` | Kept |
| Role check | `role IN ('alumni', 'admin', 'super_admin', 'mentor')` | `role = 'alumni'` |

**Rationale:** Event payment submission is a contributor action, not an admin action. Admin verification is handled by `verify_event_payment`.

---

### 3.4 `submit_campaign_contribution(...)`
**Location:** `20260612_alumni_giving_legacy_security_patch.sql`

| Aspect | Before (P0A) | After (P0A.1) |
|--------|-------------|---------------|
| Blocked check | `is_user_blocked()` | Kept |
| Rejected check | `approval_status = 'rejected'` | Kept |
| Pending check | `approval_status = 'pending'` | Kept |
| Role check | `role IN ('alumni', 'admin', 'super_admin', 'mentor')` | `role = 'alumni'` |
| Group membership check | `NOT v_is_member AND NOT app_is_admin_of()` (admin bypass) | `NOT v_is_member` (no admin bypass) |

**Rationale:** Group campaign contributions are contributor actions. The admin membership bypass allowed admins to contribute without being group members. Removed to enforce the business lock.

---

### 3.5 `can_user_contribute_to_item(p_user_id, p_item_id)`
**Location:** `20260612_alumni_giving_hub_rpc.sql`

| Aspect | Before (P0A) | After (P0A.1) |
|--------|-------------|---------------|
| Alumni check | `role = 'alumni'` | Kept |
| Student check | `allow_students = true` | Kept (item-level override) |
| Employer check | `allow_employers = true` | Kept (item-level override) |
| Admin/super_admin/mentor block | Unconditionally `RETURN true` | **Removed** — falls through to `RETURN false` |

**Rationale:** This is the hub's canonical eligibility gate. Admin/super_admin/mentor roles were given blanket contribution access. They now follow the same rule as everyone else: approved alumni only, unless the specific item allows students or employers.

---

## 4. Admin Verification RPCs — Untouched

The following admin-only RPCs remain fully operational and are **not affected** by P0A.1:

| RPC | Access Control | Status |
|-----|----------------|--------|
| `verify_event_payment` | `app_is_admin_of(auth.uid())` | Unchanged |
| `confirm_event_payment` | `app_is_admin_of(auth.uid())` | Unchanged |
| `verify_alumni_giving_contribution` | `app_is_admin_of(auth.uid())` | Unchanged |
| `confirm_alumni_giving_contribution` | `app_is_admin_of(auth.uid())` | Unchanged |
| `create_alumni_giving_item` | `app_is_admin_of(auth.uid())` | Unchanged |
| `get_alumni_giving_admin_queue` | `app_is_admin_of(auth.uid())` | Unchanged |

Self-verify/self-confirm blocks are also intact in both legacy and hub RPCs.

---

## 5. Item-Level Eligibility Flags Verified

| Flag | Table / Migration | Default | Purpose |
|------|-------------------|---------|---------|
| `allow_students` | `alumni_giving_items` — `20260612_alumni_giving_hub_tables.sql` | `false` | Future item-level student eligibility. Not enabled by default. |
| `allow_employers` | `alumni_giving_items` — `20260612_alumni_giving_hub_tables.sql` | `false` | Future item-level employer eligibility. Not enabled by default. |
| `allow_anonymous` | `alumni_giving_items` — `20260612_alumni_giving_hub_tables.sql` | `false` | Anonymous contribution flag. Not enabled by default. |

No `allow_admin`, `allow_super_admin`, or `allow_mentor` flags exist. These roles cannot contribute by default.

---

## 6. Eligibility Matrix (After P0A.1)

| User State | Can View Payment Info | Can Submit Event Payment | Can Submit Campaign Contribution | Can Submit Hub Contribution | Can Admin Verify |
|-----------|----------------------|-------------------------|----------------------------------|----------------------------|------------------|
| Approved alumni | Yes | Yes | Yes (if group member) | Yes (if item active) | No |
| Approved student | No | No | No | No (unless `allow_students=true`) | No |
| Approved employer | No | No | No | No (unless `allow_employers=true`) | No |
| Approved mentor | No | No | No | No | No |
| Admin / super_admin | No | No | No | No | Yes |
| Pending | No | No | No | No | No |
| Rejected | No | No | No | No | No |
| Blocked / inactive | No | No | No | No | No |
| Guest / unauthenticated | No | No | No | No | No |

---

## 7. Build / Validation Output

### Frontend Build
```
> npm run build
Compiled with warnings.
Build output: frontend/build/
Exit code: 0
```
**Status: SUCCESS.** All warnings are pre-existing (unused variables, react-hooks/exhaustive-deps). No new warnings introduced.

### Grep Checks
| Check | Scope | Result |
|-------|-------|--------|
| Payment provider SDKs | `supabase/migrations/20260612_*` | **0 matches** |
| Commission / fee logic | `supabase/migrations/20260612_*` | **0 matches** |
| Public donor / crowdfunding | `supabase/migrations/20260612_*` | **0 matches** |
| `service_role` in new migrations | `supabase/migrations/20260612_*` | **0 matches** |
| Secrets / env keys in new files | `supabase/migrations/20260612_*` | **0 matches** |
| FADOS files touched | `prompts/FADOS_V4/`, `.devin/rules/` | **0 changes in P0A.1** |

---

## 8. Remaining Risks

| Risk | Level | Mitigation | Timeline |
|------|-------|-----------|----------|
| Admin test flows broken | Low | Admins who previously tested contributions with their admin account must now use a seeded approved-alumni test account. Admin verification RPCs are unaffected. | Ongoing |
| Legacy `donor_note` column name | Low | Frontend maps `contributorNote` -> `p_donor_note`. Column rename deferred to P1. | P1 |
| Hub pages are placeholders | Low | No broken links; routes protected with "Coming soon" messages. | P0B |
| No data migrated | Medium | Legacy tables untouched. Dual-write planned for P0B. | P0B |
| Feature flags default false | Low | Must be explicitly enabled by admin. | Ongoing |

---

## 9. Is P0B Safe to Start?

**Yes — with one condition.**

P0B can safely begin the hub integration (dual-write, migrate event payment settings to hub items, migrate group campaigns to hub items) because:

1. The foundation tables are stable.
2. The eligibility gate (`can_user_contribute_to_item`) is now correctly locked to approved alumni only.
3. Admin verification paths are intact and independent.
4. No legacy data has been modified or deleted.

**Condition:** Before any admin manual testing of contribution flows in P0B, ensure a **seeded approved-alumni test account** is available. Admin/super_admin accounts cannot contribute after P0A.1. This is the intended business lock.

---

## 10. Test Account Recommendation

To prevent breaking existing admin manual test flows, create a dedicated test account:

| Field | Value |
|-------|-------|
| `role` | `alumni` |
| `approval_status` | `approved` |
| `is_active` | `true` |
| `email` | `test-alumni@example.edu` (or seeded test domain) |
| Purpose | Contribution submission testing across events, groups, and hub |

This account should be excluded from production analytics and flagged as `is_test = true` if such a field exists.
