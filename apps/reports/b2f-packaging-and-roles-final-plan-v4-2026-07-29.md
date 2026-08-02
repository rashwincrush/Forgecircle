# ForgeCircle Packaging & Role Model — Final Plan v4

**Date:** 2026-07-29
**Status:** APPROVED STRUCTURE
**Scope:** Package structure + tenant role model for ForgeCircle. Operational fixes (approval delegation, mentorship matching, cross-module read, module_scope UX) are deferred to a separate phase.

---

## PART 1: PACKAGE STRUCTURE

### 1.1 Three Packages

| Package | Who it's for | What it does |
|---------|-------------|--------------|
| **Alumni Connect** | Alumni Relations Office | Alumni directory, groups/chapters, events, news, messaging, mentorship, job referrals |
| **Placements** | Training & Placement Office | Placement drives, company CRM, job portal, applicant tracking, placement reports, batch eligibility |
| **Complete Campus** | Both offices | Everything in Alumni Connect + Placements + cross-module analytics + bundle-exclusive features |

### 1.2 Add-Ons

| Add-On | Available on | What it does |
|--------|-------------|--------------|
| **Alumni Giving** | Alumni Connect, Complete Campus | Donation campaigns, recurring giving, receipts, donor reports |
| **Accreditation** | Placements, Complete Campus | NAAC/NBA evidence collection, outcome reports, audit-ready exports |
| **Languages** | Any package | Multi-language interface (Hindi, Tamil, Telugu, etc.) |

Complete Campus includes all add-ons at no extra charge.

### 1.3 Upgrade Paths

```
Alumni Connect ──→ Complete Campus
Placements ──────→ Complete Campus
```

No downgrade path. Standalone packages are within Principal approval limits. Complete Campus may require committee approval (supports land-and-expand sales motion).

### 1.4 Pricing Approach

- **Per-seat pricing** for alumni and student personas
- **Bundle discount** of 15-25% for Complete Campus vs buying both standalone
- **Payment terms** (annual, quarterly) configurable per tenant
- All governance roles and employer personas are free (not billable)

---

## PART 2: ROLE MODEL

### 2.1 Platform Roles (3 — ForgeCircle staff only)

| Role | Who | Purpose |
|------|-----|---------|
| `platform_owner` | ForgeCircle founders | Full platform control |
| `platform_admin` | ForgeCircle ops team | Tenant management, support |
| `implementation_officer` | ForgeCircle onboarding team | Tenant setup, data import, training |

### 2.2 Tenant Roles (7 — the simplified model)

| Role | Who | Purpose | Billable? |
|------|-----|---------|-----------|
| `institute_owner` | Principal / Director | Owns the tenant, billing accountability, top-level settings | No |
| `tenant_admin` | Institute admin (Alumni Relations Officer or Placement Cell Admin) | Cross-module admin, member management, approvals, escalation point | No |
| `admin` | Module-scoped operators | Manage specific modules (alumni, placement, or both) via `module_scope` | No |
| `placement_officer` | TPO team members | Placement operations, department/drive scoped via `module_scope` | No |
| `alumni` | Former students | Directory, groups, events, mentorship, job referrals | **Yes** |
| `student` | Current students | Placement portal, batch eligibility, mentorship (as mentee) | **Yes** |
| `employer` | Company representatives | Post jobs, view applicants, manage hiring | No (free, unlimited) |

### 2.3 What is NOT a role (6 roles eliminated)

| Dropped role | Why it's gone | What replaces it |
|--------------|--------------|------------------|
| `moderator` | Group moderation is a group-level context, not a tenant role | Group `admin` / `moderator` roles within each group |
| `staff` | Staff work is done by `admin` or `placement_officer` with scoped permissions | `admin` or `placement_officer` with `module_scope` |
| `faculty` | Faculty coordinators are `placement_officer` with department scope | `placement_officer` + `module_scope = ["placements", "dept:CSE"]` |
| `recruiter` | A recruiter is a user within an employer company, not a separate role | `employer` persona + `employer_tenant_links` (multiple users per company) |
| `mentor` | Mentorship is a capability flag, not a role. Codebase already deprecated it | `is_mentor` flag on alumni profile |
| `viewer` | Unapproved users are `pending`, not a separate role | `profile_approval_status = 'pending'` |

### 2.4 Group-Level Roles (contextual, not tenant roles)

| Group role | How assigned | What it can do |
|------------|-------------|----------------|
| `group_owner` | Auto-assigned on group creation | Full control of the group, can promote/demote others |
| `group_admin` | Assigned by group_owner | Manage members, posts, events, settings |
| `group_moderator` | Assigned by group_owner/admin | Moderate posts, remove spam, manage reports |
| `member` | Joins group (auto for public, approved for private) | View posts, comment, participate |

A "chapter leader" is simply a `group_admin` on a group where `category` is "Batch Chapter", "Location Chapter", or "Department". No separate chapter leader role or capability needed.

### 2.5 Capabilities (profile flags, not roles)

| Capability | Who | How activated |
|------------|-----|---------------|
| `is_mentor` | Alumni | Alumni toggles "available for mentorship" on profile |
| `is_mentee` | Students | Student fills mentee request form |
| `is_event_organizer` | Any approved user | Assigned by admin to organize events |

### 2.6 Status States (not roles)

| Status | Who | What they can see |
|--------|-----|-------------------|
| `pending` | Unapproved registrations | Public pages only. No directory, groups, jobs, or placements |
| `approved` | Approved users | Full access based on their role and module_scope |
| `rejected` | Rejected registrations | Cannot log in |

---

## PART 3: PACKAGE-TO-ROLE MAPPING

### 3.1 The Matrix

| Role | Alumni Connect | Placements | Complete Campus |
|------|---------------|------------|-----------------|
| `institute_owner` | 1 | 1 | 1 |
| `tenant_admin` | 1 | 1 | 1-2 |
| `admin` | 1-2 (alumni scope) | 1-2 (placement scope) | 2-3 (mixed scope) |
| `placement_officer` | — | 3-5 | 3-5 |
| `alumni` | 10,000 | — | 10,000 |
| `student` | — | 2,000-3,000 | 2,000-3,000 |
| `employer` | — | Unlimited | Unlimited |

### 3.2 Capabilities by Package

| Capability | Alumni Connect | Placements | Complete Campus |
|------------|---------------|------------|-----------------|
| `is_mentor` | Yes (alumni-to-alumni) | No | Yes (alumni-to-student + alumni-to-alumni) |
| `is_mentee` | No | Yes (final-year students) | Yes |
| `is_event_organizer` | Yes | Yes | Yes |

### 3.3 Group Categories by Package

| Group category | Alumni Connect | Placements | Complete Campus |
|---------------|---------------|------------|-----------------|
| Batch Chapter | Yes | No | Yes |
| Location Chapter | Yes | No | Yes |
| Interest Group | Yes | No | Yes |
| Department | Yes | No | Yes |
| Professional Network | Yes | No | Yes |
| Social & Cultural | Yes | No | Yes |
| Placement Groups | No | Yes | Yes |

### 3.4 Feature Activation by Package

| Feature | Alumni Connect | Placements | Complete Campus |
|---------|---------------|------------|-----------------|
| Alumni directory | Yes | No | Yes |
| Groups/Chapters | Yes | Yes (placement groups) | Yes (all types) |
| Events | Yes | Yes (placement events) | Yes |
| News | Yes | Yes | Yes |
| Messaging | Yes | Yes | Yes |
| Mentorship | Yes (alumni-alumni) | Yes (student mentee) | Yes (cross) |
| Job portal (referral mode) | Yes | No | Yes |
| Job portal (ATS mode) | No | Yes | Yes |
| Placement drives | No | Yes | Yes |
| Company CRM | No | Yes | Yes |
| Applicant tracking | No | Yes | Yes |
| Placement reports | No | Yes | Yes |
| Batch eligibility rules | No | Yes | Yes |
| Cross-module analytics | No | No | Yes |
| Alumni-to-student mentorship | No | No | Yes |
| Alumni job posting for students | No | No | Yes |

### 3.5 Add-On Activation

| Add-on | Alumni Connect | Placements | Complete Campus |
|--------|---------------|------------|-----------------|
| Alumni Giving | Optional | No | Included |
| Accreditation | No | Optional | Included |
| Languages | Optional | Optional | Optional |

---

## PART 4: STAFFING COUNTS

### 4.1 Alumni Connect (10,000 alumni)

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Principal/Director — accountability, billing |
| `tenant_admin` | 1 | Alumni Relations Officer — cross-module admin |
| `admin` | 1-2 | Alumni module admin: directory, events, news, groups, content |
| `alumni` | 10,000 | Paid members. Some become mentors via capability flag |

**Non-billable staff: 3-4**
**Billable seats: 10,000 alumni**
**Group moderation: handled by group creators (group_admin). No tenant moderator needed.**

### 4.2 Placements (2,000-3,000 students)

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Principal/Director — accountability |
| `tenant_admin` | 1 | Placement Cell Admin — cross-module admin |
| `admin` | 1-2 | Placement admin: drive management, company CRM, reporting |
| `placement_officer` | 3-5 | TPOs, department coordinators, drive coordinators (scoped via module_scope) |
| `student` | 2,000-3,000 | Paid members. Only final-year eligible for drives via batch rules |
| `employer` | Unlimited | Free company representatives |

**Non-billable staff: 6-8**
**Billable seats: 2,000-3,000 students**
**Employers: free and unlimited**

### 4.3 Complete Campus (10,000 alumni + 2,000-3,000 students)

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Principal/Director — accountability |
| `tenant_admin` | 1-2 | Cross-module admin |
| `admin` | 2-3 | One alumni admin, one placement admin (or one super-admin for small institutions) |
| `placement_officer` | 3-5 | TPO team, department coordinators |
| `alumni` | 10,000 | Paid |
| `student` | 2,000-3,000 | Paid. Final-year placement eligibility by batch |
| `employer` | Unlimited | Free |

**Non-billable staff: 7-10 (single campus), 12-20 (multi-campus)**
**Billable seats: 12,000-13,000 (alumni + students)**
**Scaling: double admin and placement_officer counts, not the number of roles**

---

## PART 5: HOW SCOPE REPLACES JOB TITLES

Instead of creating new roles for every job title, use the same 7 roles with `module_scope` (JSONB on `tenant_memberships`):

| Job title (UI label) | Backend role | module_scope |
|----------------------|-------------|--------------|
| Alumni Content Manager | `admin` | `["alumni", "content"]` |
| Events Coordinator | `admin` | `["alumni", "events"]` |
| CSE Placement Coordinator | `placement_officer` | `["placements", "dept:CSE"]` |
| ECE Placement Coordinator | `placement_officer` | `["placements", "dept:ECE"]` |
| TPO Assistant | `placement_officer` | `["placements"]` |
| Department Faculty Lead | `placement_officer` | `["placements", "dept:MECH"]` |
| Mixed-scope Admin | `admin` | `["alumni", "placements"]` |
| Guest / Unapproved user | any role | `approval_status = 'pending'` |

The buyer sees familiar job titles in the UI. The backend role vocabulary stays at 7.

---

## PART 6: BILLING MODEL

| Persona / Role | Billable? | Why |
|----------------|-----------|-----|
| `alumni` | **Yes** (per seat) | The core value user for Alumni Connect and Complete Campus |
| `student` | **Yes** (per seat) | The core value user for Placements and Complete Campus |
| `institute_owner` | No | Staff — needed to run the institution |
| `tenant_admin` | No | Staff |
| `admin` | No | Staff |
| `placement_officer` | No | Staff |
| `employer` | No (unlimited) | Placement customer — free, like Handshake/Hiree365 |

**Billing rule:** Only `approval_status = 'approved'` users are billable. Pending users are free.

---

## PART 7: ROLE PROVISIONING AT SIGNUP

### 7.1 When a package is purchased

| Step | Alumni Connect | Placements | Complete Campus |
|------|---------------|------------|-----------------|
| 1. Create tenant | Yes | Yes | Yes |
| 2. First user → `institute_owner` | Yes | Yes | Yes |
| 3. Activate governance roles | institute_owner, tenant_admin, admin | institute_owner, tenant_admin, admin, placement_officer | All 4 governance roles |
| 4. Activate personas | alumni | student, employer | alumni, student, employer |
| 5. Activate capabilities | is_mentor, is_event_organizer | is_mentee, is_event_organizer | All 3 capabilities |
| 6. Seed feature flags | directory, messaging, groups, news, events, mentorship, jobs (referral) | placements, companies, jobs (ATS), events, groups, messaging, news | All features |
| 7. Deactivate | placement_officer, student, employer personas | alumni persona, is_mentor | Nothing |

### 7.2 User registration flow

```
User registers
  → profile_approval_status = 'pending'
  → Can see public pages only
  → Tenant_admin or admin reviews
  → If approved:
      → profile_approval_status = 'approved'
      → Role assigned (alumni / student / employer)
      → Persona activated
      → Full access based on role + module_scope
  → If rejected:
      → profile_approval_status = 'rejected'
      → Cannot log in
```

### 7.3 Mentor / mentee activation

```
Alumni wants to mentor:
  → Toggles "available for mentorship" on profile
  → is_mentor = true
  → mentor_status = 'available'
  → Appears in mentor directory

Student wants mentoring:
  → Fills mentee request form
  → is_mentee = true
  → mentee_status = 'seeking'
  → Mentorship matching (manual by admin or automated matching engine)
```

### 7.4 Group / chapter creation

```
Alumni creates group:
  → Calls create_group_and_add_admin RPC
  → Auto-assigned as group_owner
  → Group created with approval_status = 'pending' (unless creator is admin)
  → Tenant_admin or admin approves group
  → Group is visible
  → Group owner can promote members to group_admin / group_moderator
```

---

## PART 8: IMPLEMENTATION PATH

### Phase 1: Hide deprecated roles from UI (no schema change)

1. Hide `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, `viewer` from:
   - `InviteUsersPageNew.jsx`
   - `EditUserModal.js`
   - `PermissionMatrixViewer.jsx`
   - Registration flows
2. Keep enum values in DB for backward compatibility — prevent new assignments only.

### Phase 2: Wire permissions for the 7 active roles

1. Verify and wire `admin` permissions (module-scoped grants via `feature_role_permissions`)
2. Verify and wire `placement_officer` permissions (placement-specific grants)
3. Verify `alumni`, `student`, `employer` have correct feature-level permissions
4. Ensure `institute_owner` and `tenant_admin` have full cross-module access

### Phase 3: Enforce scope-based access

1. Ensure `module_scope` JSONB on `tenant_memberships` is enforced in RLS policies
2. Build scope-picker UI (checkboxes for modules, dropdowns for departments) — replaces raw JSONB editing
3. Surface "Your Placement Officer" / "Your Alumni Coordinator" on user dashboards based on module_scope

### Phase 4: Package activation logic

1. Map packages to role/persona activation sets in `package_features` table
2. Auto-provision roles and feature flags when a package is purchased
3. Enforce feature gating via `can_access_feature()` and `get_app_context()`

### Phase 5: Billing integration

1. Count only `approval_status = 'approved'` users for billing
2. Bill per-seat for `alumni` and `student` personas
3. Exclude all governance roles and `employer` persona from billing
4. Configure bundle discount for Complete Campus

### Phase 6: Deprecation cleanup (later, not urgent)

1. Remove deprecated enum values from `tenant_role_enum` (after no users have them)
2. Migrate any existing users with deprecated roles to the closest 7-role equivalent
3. Clean up `role_permissions` and `feature_role_permissions` for dropped roles

---

## PART 9: RISKS AND MITIGATIONS

| Risk | Mitigation |
|------|------------|
| Existing users have `faculty`/`staff`/`moderator` roles | Deprecate, hide from UI, migrate to `admin` or `placement_officer` with appropriate scope. Do not delete enum values until migration is complete. |
| `recruiter` removal may break employer workflows | Link all recruiter users to same `company_id` via `employer_tenant_links`. Give them `employer` role. |
| `viewer` removal leaves no read-only option for auditors | Use `approval_status = 'pending'` for unapproved. For accredited auditors, add a `guest` status or `viewer` role later if needed (operational fix, not structural). |
| `mentor` removal may break mentor application UI | Code already uses `is_available_for_mentorship` / `mentor_status` on alumni profiles. Verify and remove `mentor` from filters only. |
| `moderator` tenant role removal leaves no cross-group moderation | `admin` + `module_scope` handles this. `tenant_admin` is escalation point. Group-level `group_moderator` handles in-group moderation. |
| `module_scope` UX is unfriendly for non-technical admins | Build scope-picker UI with checkboxes and dropdowns. Do not expose raw JSONB to admins. |
| Approval bottleneck with single `tenant_admin` | Operational fix (deferred): delegate approval authority to module-scoped `admin` in Phase 3. |
| Mentorship matching has no owner | Operational fix (deferred): build mentorship management interface for `admin` in Phase 3. |

---

## PART 10: SUMMARY

```
═══════════════════════════════════════════════════════════════════
              FORGECIRCLE FINAL PLAN v4
═══════════════════════════════════════════════════════════════════

PACKAGES (3):
  1. Alumni Connect      — alumni engagement
  2. Placements           — campus placements
  3. Complete Campus      — bundle (alumni + placements + cross-module)

ADD-ONS (3):
  - Alumni Giving         — on Alumni Connect, Complete Campus
  - Accreditation         — on Placements, Complete Campus
  - Languages             — on any package

PLATFORM ROLES (3):
  platform_owner, platform_admin, implementation_officer

TENANT ROLES (7):
  institute_owner    — Principal/Director (1 per tenant)
  tenant_admin       — Institute admin (1-2)
  admin              — Module-scoped operator (1-3)
  placement_officer  — TPO team, department-scoped (3-5)
  alumni             — Paid member (billable)
  student            — Paid member (billable)
  employer           — Free company rep (unlimited)

NOT ROLES (eliminated):
  moderator  → group-level group_admin/group_moderator
  staff      → admin or placement_officer with scope
  faculty    → placement_officer with dept scope
  recruiter  → employer persona (multiple per company)
  mentor     → is_mentor capability flag on alumni
  viewer     → approval_status = 'pending'

GROUP-LEVEL ROLES (contextual):
  group_owner, group_admin, group_moderator, member

CAPABILITIES (profile flags):
  is_mentor, is_mentee, is_event_organizer

STATUS (not roles):
  pending, approved, rejected

BILLING:
  Billable:  alumni (per seat), student (per seat)
  Free:      all governance roles, employer (unlimited)
  Rule:      only approved users are billable

═══════════════════════════════════════════════════════════════════
```

---

*This is the approved structural plan. Operational improvements (approval delegation, mentorship matching UI, cross-module read access, module_scope picker UI, viewer role for auditors) are tracked separately and will be addressed after the structure is implemented.*
