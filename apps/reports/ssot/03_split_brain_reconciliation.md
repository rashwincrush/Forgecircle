# Split-Brain Role Reconciliation Decision Table

**Generated:** 2026-07-26 (live DB verification — corrected per Ashwin's audit)
**Purpose:** Resolve the 25 active mismatched membership rows where `profiles.role` disagrees with `tenant_memberships.tenant_role`. Per Ashwin's Decision 3: resolve ambiguous **tenant memberships**, not the legacy global role column. Do not use `profiles.role` as a reconciliation target.

## The problem

The backend (RLS, helpers, `get_my_permissions`) reads `tenant_memberships.tenant_role` — the V2 source of truth.
The frontend (`AuthContext`, `derivePermissions`, route guards) reads `profiles.role` — the legacy column.
There is no `sync_profile_role()` function or trigger to keep them aligned.

**Result:** 25 users see a different role in the UI than what the backend enforces.

## Verified live data (corrected)

**Precise counts:**
- **25 active mismatched membership rows**
- **25 unique users** (1:1 — no user has more than one mismatched membership)
- **1 tenant affected** (`00000000-0000-0000-0000-000000000001`)

| `profiles.role` | `tenant_memberships.tenant_role` | Rows | Unique users |
|---|---|---|---|
| alumni | viewer | 7 | 7 |
| student | viewer | 7 | 7 |
| alumni | employer | 4 | 4 |
| student | employer | 2 | 2 |
| employer | viewer | 2 | 2 |
| placement_officer | viewer | 2 | 2 |
| alumni | placement_officer | 1 | 1 |
| **Total** | | **25** | **25** |

## Founder decision (recorded 2026-07-26)

**Do not update `profiles.role` to match `tenant_role`.** `profiles.role` is a legacy field that will not exist in the SSOT target. The reconciliation target is `tenant_memberships.tenant_role` — resolve ambiguous tenant memberships, not the legacy global role column.

## Case-by-case adjudication

### Case A: `profiles.role = 'alumni'`, `tenant_role = 'viewer'` (7 users)

**Users:**
- al1.test@forgecircle.in
- arjun.mehta@forgecircle.edu
- priya.sharma@forgecircle.edu
- vikram.nair@forgecircle.edu
- rohan.gupta@forgecircle.edu
- al2.test@forgecircle.in
- ananya.reddy@forgecircle.edu

**Interpretation:** These users have an alumni identity but their tenant membership says `viewer`. They may have been downgraded to viewer (lost alumni privileges in this tenant) or were added as viewers but their profile was created as alumni.

**Reconciliation target:** `tenant_memberships.tenant_role` — review each membership. Should they be `alumni` (restore alumni privileges) or `viewer` (confirm the downgrade)?

**Action:** Add to migration exception register. Owner review required per membership.

### Case B: `profiles.role = 'student'`, `tenant_role = 'viewer'` (7 users)

**Users:**
- ishita.bose@student.forgecircle.edu
- karthik.iyer@student.forgecircle.edu
- sneha.patel@student.forgecircle.edu
- aditya.verma@student.forgecircle.edu
- rahul.singh@student.forgecircle.edu
- st1.test@forgecircle.in
- st2.test@forgecircle.in

**Interpretation:** Students whose tenant role was downgraded to `viewer`. They may have lost student privileges.

**Reconciliation target:** `tenant_memberships.tenant_role` — review each membership.

**Action:** Add to migration exception register. Owner review required per membership.

### Case C: `profiles.role = 'alumni'`, `tenant_role = 'employer'` (4 users)

**Users:**
- alumni.inactive@forgecircle.in
- alumni.blocked@forgecircle.in
- unknown.role@forgecircle.in
- incomplete.approved@forgecircle.in

**Interpretation:** Alumni who also have an employer role in this tenant. This is a legitimate multi-role scenario — an alumnus who became an employer.

**Reconciliation target:** `tenant_memberships.tenant_role = 'employer'` is likely correct. The `profiles.role = 'alumni'` reflects identity, not authorization.

**Action:** Confirm `tenant_role = 'employer'` is correct. No `profiles.role` change. Mark as "confirmed legitimate multi-role" in the exception register.

### Case D: `profiles.role = 'student'`, `tenant_role = 'employer'` (2 users)

**Users:**
- student.pending@forgecircle.in
- student.rejected@forgecircle.in

**Interpretation:** Students who are also employers in this tenant. Legitimate multi-role scenario.

**Reconciliation target:** `tenant_memberships.tenant_role = 'employer'` is likely correct.

**Action:** Confirm `tenant_role = 'employer'` is correct. No `profiles.role` change. Mark as "confirmed legitimate multi-role" in the exception register.

### Case E: `profiles.role = 'employer'`, `tenant_role = 'viewer'` (2 users)

**Users:**
- em1.test@forgecircle.in
- em2.test@forgecircle.in

**Interpretation:** Employers whose tenant role was downgraded to `viewer`. They may have lost employer privileges.

**Reconciliation target:** `tenant_memberships.tenant_role` — review each membership. Should they be `employer` (restore) or `viewer` (confirm downgrade)?

**Action:** Add to migration exception register. Owner review required per membership.

### Case F: `profiles.role = 'placement_officer'`, `tenant_role = 'viewer'` (2 users) — HIGH PRIORITY

**Users:**
- po1.test@forgecircle.in
- po2.test@forgecircle.in

**Interpretation:** Placement officers whose tenant role was downgraded to `viewer`. They may have lost access to placement features.

**Founder decision (Decision 2):** These two records require **manual owner review**. Do not restore privileges and do not confirm downgrades automatically. Add both to the migration exception register with:
- required approver: Ashwin
- evidence source: `profiles.role`, `tenant_memberships.tenant_role`, `profiles.approval_status`, `profiles.is_active`
- final `tenant_role` decision: pending

**Action:** Add to migration exception register as HIGH PRIORITY. Block migration until Ashwin adjudicates.

### Case G: `profiles.role = 'alumni'`, `tenant_role = 'placement_officer'` (1 user)

**User:**
- forgeashtech924@gmail.com

**Interpretation:** An alumnus who is also a placement officer in this tenant. Legitimate multi-role scenario.

**Reconciliation target:** `tenant_memberships.tenant_role = 'placement_officer'` is likely correct.

**Action:** Confirm `tenant_role = 'placement_officer'` is correct. No `profiles.role` change. Mark as "confirmed legitimate multi-role" in the exception register.

## Summary of actions

| Action | Count | Priority |
|---|---|---|
| Confirmed legitimate multi-role (no change to `tenant_role`) | 7 | N/A |
| Migration exception — owner review of `tenant_role` | 16 | Medium |
| Migration exception — HIGH PRIORITY owner review (placement) | 2 | HIGH |
| **Total** | **25** | |

## What we are NOT doing

Per Ashwin's Decision 3:
- **NOT** updating `profiles.role` to match `tenant_role`
- **NOT** using `profiles.role` as a reconciliation target
- **NOT** treating `profiles.role` as authoritative for anything

`profiles.role` is a legacy field that will not exist in the SSOT target. The reconciliation is about getting `tenant_memberships.tenant_role` correct for each user, so that when the SSOT cutover happens, the canonical role is correct.

## The deeper fix

The split-brain problem is NOT solved by syncing `profiles.role` to match `tenant_role`. The real fix is:

1. **`profiles.role` is removed from the SSOT target** (per Invariant #1)
2. **`tenant_memberships.tenant_role` is the only authoritative role for tenant-scoped decisions**
3. **`platform_memberships.platform_role` is the only authoritative role for platform-scoped decisions**
4. **The frontend reads `get_app_context()` which returns both `platform_role` and `tenant_role`**
5. **No `sync_profile_role()` is needed** because `profiles.role` is no longer used for authorization

This reconciliation table is a **pre-migration data quality check** to ensure `tenant_memberships.tenant_role` is correct for all 25 affected users before the cutover.
