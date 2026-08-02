# ForgeCircle — Pakka v5 Structure

**Date:** 2026-07-29  
**Status:** APPROVED — structural blueprint only  
**Scope:** Locked package, role, capability, and feature-flag structure. **Pricing is explicitly out of scope** and will be set in a separate pricing decision.  
**Supersedes:** `b2f-packaging-and-roles-final-plan-v4-2026-07-29.md`.  
**DB alignment note:** The existing `public.packages` rows (`starter`, `growth`, `enterprise`, `plus`, `employer_pro`, language add-ons) are superseded by this structure. The new package keys below should be inserted and old rows retired (not deleted until migration is complete).

---

## 1. Packages (4 + 3 add-ons)

| Package | DB `package_key` | Who buys it | Purpose |
|---------|------------------|-------------|---------|
| **Free Core** | `free_core` | Any institution | Free, entry-level community: public news, read-only directory, 1 group, basic profile, no job/mentor/placement workflow. Used for alumni data seeding and pilot. |
| **Alumni Connect** | `alumni_connect` | Alumni Relations Office | Full alumni engagement: directory, groups/chapters, events, news, messaging, mentorship (alumni↔alumni), job referrals. |
| **Placements** | `placements` | Training & Placement Office | Campus placements: company CRM, ATS job portal, drives, batch eligibility, applicant tracking, placement reports, NAAC exports. |
| **Complete Campus** | `complete_campus` | Both offices / Principal | Bundle of Alumni Connect + Placements + cross-module analytics + add-ons included. |

### Add-ons

| Add-on | DB `package_key` / flag | Available on | Purpose |
|--------|-------------------------|--------------|---------|
| **Alumni Giving** | `alumni_giving_addon` | Alumni Connect, Complete Campus | Donation campaigns, recurring giving, receipts, donor reports. |
| **Accreditation** | `accreditation_addon` | Placements, Complete Campus | NAAC/NBA/NIRF evidence collection, outcome reports, audit-ready exports. |
| **Languages** | `lang_pack_india`, `lang_pack_uae`, `lang_pack_full` or individual `lang_*_addon` | Any package | Multi-language interface (Hindi, Tamil, Telugu, etc.). |

**Pricing rule:** TBD in a separate pricing decision. **Billing surface:** `alumni` and `student` users only (per approved user). Governance and employer roles are not billable.

---

## 2. Role model (locked)

### 2.1 Platform roles

| Role | Who | Purpose |
|------|-----|---------|
| `platform_owner` | ForgeCircle founders | Full platform control |
| `platform_admin` | ForgeCircle ops team | Tenant management, support |
| `implementation_officer` | ForgeCircle onboarding team | Tenant setup, data import, training |

### 2.2 Tenant roles (7 only)

| Role | Who | Purpose | Billable? |
|------|-----|---------|-----------|
| `institute_owner` | Principal / Director | Tenant owner, accountability, top-level settings | No |
| `tenant_admin` | Institute admin (Alumni Relations Officer or Placement Cell Admin) | Cross-module admin, approvals, escalation | No |
| `admin` | Module-scoped operators | Alumni / placement / mixed modules via `module_scope` | No |
| `placement_officer` | TPO team | Placement operations, department/drive scoped | No |
| `alumni` | Former students | Directory, groups, events, mentorship, job referrals | **Yes** |
| `student` | Current students | Placement portal, batch eligibility, mentorship (as mentee) | **Yes** |
| `employer` | Company representatives | Post jobs, view applicants, manage hiring | No (unlimited) |

### 2.3 Eliminated as tenant roles (deprecated)

| Old role | Replacement |
|----------|--------------|
| `moderator` | Group-level `group_admin` / `group_moderator` (contextual) |
| `staff` | `admin` or `placement_officer` with `module_scope` |
| `faculty` | `placement_officer` with `module_scope = ["placements", "dept:CSE"]` |
| `recruiter` | `employer` persona + `employer_tenant_links` (multiple users per company) |
| `mentor` | `is_mentor` capability flag on alumni profile |
| `viewer` | `profile_approval_status = 'pending'` |

### 2.4 Group-level roles (contextual)

| Group role | How assigned |
|------------|-------------|
| `group_owner` | Auto-assigned on group creation |
| `group_admin` | Assigned by `group_owner` |
| `group_moderator` | Assigned by `group_owner` / `group_admin` |
| `member` | Joins group (auto for public, approved for private) |

### 2.5 Capabilities (profile flags, not roles)

| Capability | Who | How activated |
|------------|-----|---------------|
| `is_mentor` | Alumni | Alumni toggles "available for mentorship" |
| `is_mentee` | Students | Student fills mentee request form |
| `is_event_organizer` | Any approved user | Assigned by admin to organize an event |

### 2.6 Status states (not roles)

| Status | Who | What they see |
|--------|-----|---------------|
| `pending` | Unapproved registrations | Public pages only. No directory, jobs, groups, placements. |
| `approved` | Approved users | Full access based on role + `module_scope` |
| `rejected` | Rejected registrations | Cannot log in |

---

## 3. Package-to-role staffing matrix (10,000 alumni / 2,000–3,000 students)

| Role | Free Core | Alumni Connect | Placements | Complete Campus |
|------|-----------|----------------|------------|-----------------|
| `institute_owner` | 1 | 1 | 1 | 1 |
| `tenant_admin` | 1 | 1 | 1 | 1–2 |
| `admin` | 0–1 (basic) | 1–2 (alumni scope) | 1–2 (placement scope) | 2–3 (mixed scope) |
| `placement_officer` | — | — | 3–5 | 3–5 |
| `alumni` | up to 100 | 10,000 | — | 10,000 |
| `student` | — | — | 2,000–3,000 | 2,000–3,000 |
| `employer` | — | — | Unlimited | Unlimited |

**Non-billable staff counts:**
- Free Core: 1–2
- Alumni Connect: 3–4
- Placements: 6–8
- Complete Campus: 7–10 (single campus), 12–20 (multi-campus)

---

## 4. Package-to-feature matrix

| Feature | DB `feature_key` | Free Core | Alumni Connect | Placements | Complete Campus |
|---------|------------------|-----------|----------------|------------|-----------------|
| App core | `app_core_enabled` | Yes | Yes | Yes | Yes |
| Admin console | `admin_console_enabled` | Basic only | Yes | Yes | Yes |
| Profiles | `profiles_enabled` | Yes | Yes | Yes | Yes |
| Privacy center | `privacy_center_enabled` | Yes | Yes | Yes | Yes |
| Support | `support_assistant_enabled` | Yes | Yes | Yes | Yes |
| Notifications | `notifications_enabled` | Limited | Yes | Yes | Yes |
| News | `news_enabled` | View only | Yes | Yes | Yes |
| Alumni directory | `directory_enabled` | Read-only, limited | Full | No | Full |
| Groups / chapters | `groups_enabled` | Join 1 public | Full | Placement groups | Full |
| Events | `events_enabled` | View only | Full | Placement events | Full |
| Messaging | `messaging_enabled` | No | Yes | Yes | Yes |
| Mentorship | `mentorship_enabled` | No | Alumni↔alumni | Student↔alumni | Full |
| Job portal | `jobs_enabled` | No | Referral mode | ATS mode | Both |
| Companies / employer CRM | `companies_enabled` | No | No | Yes | Yes |
| Placement drives | `placements_enabled` | No | No | Yes | Yes |
| Outcome evidence / accreditation | `outcome_evidence_center_enabled` | No | No | Yes | Yes |
| Alumni giving | `alumni_giving_enabled` | No | Optional | No | Included |
| Languages | `lang_*_enabled` | No | Optional | Optional | Included |

**Free Core guardrails:**
- Alumni/students: up to 100 approved users.
- Directory: read-only; no direct messaging.
- Groups: can join one public group; cannot create groups.
- Events: view public events; cannot RSVP or create.
- No job board, no mentorship, no placement workflow.
- No admin console beyond basic profile/user management.

---

## 5. Add-on availability

| Add-on | Free Core | Alumni Connect | Placements | Complete Campus |
|--------|-----------|----------------|------------|-----------------|
| Alumni Giving | No | Optional | No | Included |
| Accreditation | No | No | Optional | Included |
| Languages (India pack / Full pack) | No | Optional | Optional | Included |

---

## 6. Group categories by package

| Group category | Free Core | Alumni Connect | Placements | Complete Campus |
|---------------|-----------|----------------|------------|-----------------|
| Batch Chapter | Read-only join | Create/join | No | Yes |
| Location Chapter | Read-only join | Create/join | No | Yes |
| Interest Group | Read-only join | Create/join | No | Yes |
| Department | Read-only join | Create/join | No | Yes |
| Professional Network | Read-only join | Create/join | No | Yes |
| Social & Cultural | Read-only join | Create/join | No | Yes |
| Placement Groups | No | No | Create/join | Yes |

---

## 7. Capabilities by package

| Capability | Free Core | Alumni Connect | Placements | Complete Campus |
|------------|-----------|----------------|------------|-----------------|
| `is_mentor` | No | Yes | No | Yes |
| `is_mentee` | No | No | Yes | Yes |
| `is_event_organizer` | No | Yes | Yes | Yes |

---

## 8. How scope replaces job titles

No new roles. Use `tenant_memberships.module_scope` JSONB with the same 7 backend roles.

| UI job title | Backend role | `module_scope` |
|--------------|--------------|----------------|
| Alumni Content Manager | `admin` | `["alumni", "content"]` |
| Events Coordinator | `admin` | `["alumni", "events"]` |
| CSE Placement Coordinator | `placement_officer` | `["placements", "dept:CSE"]` |
| ECE Placement Coordinator | `placement_officer` | `["placements", "dept:ECE"]` |
| TPO Assistant | `placement_officer` | `["placements"]` |
| Department Faculty Lead | `placement_officer` | `["placements", "dept:MECH"]` |
| Mixed-scope Admin | `admin` | `["alumni", "placements"]` |
| Guest / Unapproved user | any role | `approval_status = 'pending'` |

---

## 9. Upgrade paths (locked)

```
Free Core ───────→ Alumni Connect
Free Core ───────→ Placements
Alumni Connect ──→ Complete Campus
Placements ──────→ Complete Campus
```

- Free Core is **entry and pilot**.
- Alumni Connect and Placements are **standalone paid packages**.
- Complete Campus is the **bundle/enterprise tier**.

**Downgrade policy:** Out of scope for this structure. To be defined in the pricing/legal phase.

---

## 10. Implementation path (structural only)

### Phase 1: Package / feature catalog

1. Insert new packages: `free_core`, `alumni_connect`, `placements`, `complete_campus`.
2. Map `feature_catalog` feature keys to packages in `package_features`.
3. Retire legacy packages (`starter`, `growth`, `enterprise`, `plus`, `employer_pro`) by setting `is_active = false` after migration.
4. Keep existing language add-on packages; rebrand as `Languages` add-on.

### Phase 2: Hide deprecated roles from UI

1. Hide `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, `viewer` from:
   - `InviteUsersPageNew.jsx`
   - `EditUserModal.js`
   - `PermissionMatrixViewer.jsx`
   - Registration flows
2. Keep enum values in DB for backward compatibility; prevent new assignments.

### Phase 3: Wire permissions for 7 active roles

1. Verify `admin` permissions are module-scoped.
2. Verify `placement_officer` permissions are placement-specific.
3. Verify `alumni`, `student`, `employer` have correct feature-level permissions.
4. Ensure `institute_owner` and `tenant_admin` have cross-module access.

### Phase 4: Enforce scope-based access

1. Enforce `tenant_memberships.module_scope` in RLS / authorization helpers.
2. Build scope-picker UI (checkboxes for modules, dropdowns for departments) — **do not expose raw JSONB to admins**.
3. Surface "Your Alumni Coordinator" / "Your Placement Officer" on dashboards based on scope.

### Phase 5: Role provisioning at signup

| Step | Free Core | Alumni Connect | Placements | Complete Campus |
|------|-----------|----------------|------------|-----------------|
| Create tenant | Yes | Yes | Yes | Yes |
| First user → `institute_owner` | Yes | Yes | Yes | Yes |
| Activate governance | `institute_owner`, `tenant_admin` | + `admin` | + `admin`, `placement_officer` | All |
| Activate personas | `alumni` | `alumni` | `student`, `employer` | All |
| Activate capabilities | None | `is_mentor`, `is_event_organizer` | `is_mentee`, `is_event_organizer` | All |
| Seed feature flags | Core + news + limited directory/groups | Alumni feature set | Placement feature set | All |

### Phase 6: Deprecation cleanup

1. Remove deprecated enum values from `tenant_role_enum` only after no active users hold them.
2. Migrate existing `faculty`/`staff`/`moderator` users to `admin` or `placement_officer` with appropriate `module_scope`.
3. Clean up `role_permissions` for dropped roles.

**Pricing and payment integration:** Out of scope for this structure; to be designed separately.

---

## 11. Structural risks and mitigations

| Risk | Mitigation |
|------|------------|
| Free Core cannibalizes paid packages | Hard feature gate: no job board, no mentorship, no placements, 1 group, 100 user cap. |
| Existing packages (`starter`, `growth`, `enterprise`) conflict with new structure | Retire legacy packages by `is_active = false`; migrate tenants to new packages before launch. |
| `module_scope` UX is unfriendly | Build a scope-picker UI; never expose raw JSONB. |
| Deprecated roles still assigned to users | Deprecate, hide, and migrate — do not delete enum values until migration is done. |
| `viewer` removed but auditors need read-only | Add a `guest` status or read-only `viewer` status later; not a role. |
| No downgrade path defined | Defer to pricing/legal phase; not a structural blocker. |

---

## 12. Council / persona verdict

| Council / Persona | Verdict |
|-------------------|---------|
| **ProductDecisionCouncil** | Approve — 4-package + 7-role structure is the right scope. |
| **ProductDesignCouncil** | Approve — simplification reduces buyer/admin cognitive load. |
| **MarketResearchCouncil** | Approve — Free Core addresses land-and-expand; 3 paid packages match market. |
| **SalesRevenueCouncil** | Approve structure — pricing to follow. |
| **DefaultFounderCouncil** | Go — pricing and operational details to be decided separately. |

---

## 13. Pakka summary

```
═══════════════════════════════════════════════════════════════════
              FORGECIRCLE PAKKA v5 STRUCTURE
═══════════════════════════════════════════════════════════════════

PACKAGES (4):
  1. Free Core              — free, entry-level, limited
  2. Alumni Connect         — alumni engagement
  3. Placements             — campus placements
  4. Complete Campus        — bundle (alumni + placements + add-ons)

ADD-ONS (3):
  - Alumni Giving           — on Alumni Connect, Complete Campus
  - Accreditation           — on Placements, Complete Campus
  - Languages               — on any package; included in Complete Campus

PLATFORM ROLES (3):
  platform_owner, platform_admin, implementation_officer

TENANT ROLES (7):
  institute_owner    — Principal/Director (1 per tenant)
  tenant_admin       — Institute admin (1–2)
  admin              — Module-scoped operator (1–3)
  placement_officer  — TPO team, department-scoped (3–5)
  alumni             — Paid member (billable)
  student            — Paid member (billable)
  employer           — Free company rep (unlimited)

NOT ROLES:
  moderator  → group_admin / group_moderator per group
  staff      → admin / placement_officer with scope
  faculty    → placement_officer with dept scope
  recruiter  → employer persona (multiple per company)
  mentor     → is_mentor capability
  viewer     → pending approval status

GROUP ROLES:
  group_owner, group_admin, group_moderator, member

CAPABILITIES:
  is_mentor, is_mentee, is_event_organizer

STATES:
  pending, approved, rejected

UPGRADE PATHS:
  Free Core → Alumni Connect
  Free Core → Placements
  Alumni Connect → Complete Campus
  Placements → Complete Campus

OUT OF SCOPE (separate decisions):
  Pricing, payment terms, bundle discount, downgrade policy,
  transaction fees for giving, operational automation.

═══════════════════════════════════════════════════════════════════
```
