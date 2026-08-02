# ForgeCircle Structure — Final v4

**Date:** 2026-07-29
**Status:** APPROVED
**Scope:** Package structure + role model (5 platform roles + 7 tenant roles). Pricing is separate.

---

## 1. PACKAGES

### 1.1 Three Packages

| # | Package | Buyer | What It Does |
|---|---------|-------|-------------|
| 1 | **Alumni Connect** | Alumni Relations Office | Alumni directory, groups/chapters, events, news, messaging, mentorship, job referrals |
| 2 | **Placements** | Training & Placement Office | Placement drives, company CRM, job portal (ATS), applicant tracking, placement reports, batch eligibility |
| 3 | **Complete Campus** | Both offices | Everything in Alumni Connect + Placements + cross-module analytics + bundle-exclusive features |

### 1.2 Add-Ons

| Add-On | Available On | What It Does |
|--------|-------------|--------------|
| **Alumni Giving** | Alumni Connect, Complete Campus | Donation campaigns, recurring giving, receipts, donor reports |
| **Accreditation** | Placements, Complete Campus | NAAC/NBA evidence collection, outcome reports, audit-ready exports |
| **Languages** | Any package | Multi-language interface |

Complete Campus includes all add-ons at no extra configuration.

### 1.3 Upgrade Paths

```
Alumni Connect ──→ Complete Campus
Placements ──────→ Complete Campus
```

No downgrade path. Standalone packages support land-and-expand.

---

## 2. ROLES

### 2.1 Platform Roles (5 — ForgeCircle staff)

Platform roles scale with tenant count. The first 3 roles are needed from day one. The next 2 are added as the platform grows.

| # | Role | Who | Purpose | When Needed |
|---|------|-----|---------|-------------|
| 1 | `platform_owner` | ForgeCircle founders | Strategy, fundraising, top accounts, product roadmap | Day 1 |
| 2 | `platform_admin` | ForgeCircle ops team | Operations, support, monitoring, tenant management, bulk operations | Day 1 |
| 3 | `implementation_officer` | ForgeCircle onboarding team | New tenant onboarding, data import, initial training, go-live | Day 1 |
| 4 | `customer_success_manager` | ForgeCircle CS team | Proactive tenant health, renewal management, engagement analysis, at-risk intervention, QBRs | At 50+ tenants |
| 5 | `account_manager` | ForgeCircle sales team | Commercial relationships — renewals, expansion, upsell, contracting, pricing negotiation | At 200+ tenants |

**Role progression by scale:**

```
Stage 1 (0-50 tenants):     3 platform roles
  platform_owner → does renewals and expansion personally
  platform_admin → ops + support
  implementation_officer → onboarding

Stage 2 (50-200 tenants):   4 platform roles
  + customer_success_manager → absorbs renewals + proactive health from owner

Stage 3 (200-1000 tenants): 5 platform roles
  + account_manager → splits commercial (renewals, expansion) from success (health, engagement)
```

**What is NOT a platform role (handled by automation, tooling, or engineering):**

| Work | Solution | Why not a role |
|------|----------|----------------|
| Billing operations (dunning, invoicing) | Automated billing engine | System, not a person |
| Content creation (docs, videos) | Assigned to platform_admin or contractor | Function, not a standing role |
| Technical troubleshooting (DB, API) | Engineering team | Engineering work, not operations |
| Custom integrations (SSO, ERP) | Engineering team or billable service | Technical delivery |
| Security incident response | Incident response playbook + engineering | Process, not a standing role |
| Ongoing training | Self-service videos and help docs | Content, not a person |

### 2.2 Tenant Roles (7)

| # | Role | Who | Purpose | Billable |
|---|------|-----|---------|----------|
| 1 | `institute_owner` | Principal / Director | Owns the tenant, billing accountability, top-level settings | No |
| 2 | `tenant_admin` | Institute admin | Cross-module admin, member management, approvals, escalation point | No |
| 3 | `admin` | Module-scoped operators | Manage specific modules (alumni, placement, or both) via `module_scope` | No |
| 4 | `placement_officer` | TPO team | Placement operations, department/drive scoped via `module_scope` | No |
| 5 | `alumni` | Former students | Directory, groups, events, mentorship, job referrals | **Yes** |
| 6 | `student` | Current students | Placement portal, batch eligibility, mentorship (as mentee) | **Yes** |
| 7 | `employer` | Company representatives | Post jobs, view applicants, manage hiring | No (unlimited) |

### 2.3 Roles Eliminated (6)

| Dropped | Why | Replaced By |
|---------|-----|-------------|
| `moderator` | Group moderation is group-level, not tenant-level | `group_admin` / `group_moderator` within each group |
| `staff` | Staff work is done by scoped admin or placement_officer | `admin` or `placement_officer` + `module_scope` |
| `faculty` | Faculty coordinators are placement_officers with dept scope | `placement_officer` + `module_scope = ["placements","dept:CSE"]` |
| `recruiter` | Recruiter is a user within an employer company | `employer` persona + `employer_tenant_links` |
| `mentor` | Mentorship is a capability, not a role | `is_mentor` flag on alumni profile |
| `viewer` | Unapproved users are pending, not a role | `profile_approval_status = 'pending'` |

### 2.4 Group-Level Roles (contextual, not tenant roles)

| Group Role | How Assigned | Powers |
|------------|-------------|--------|
| `group_owner` | Auto on group creation | Full group control, promote/demote others |
| `group_admin` | Assigned by owner | Manage members, posts, events, settings |
| `group_moderator` | Assigned by owner/admin | Moderate posts, remove spam, handle reports |
| `member` | Joins group | View, comment, participate |

A **chapter leader** = `group_admin` on a group where `category` is "Batch Chapter", "Location Chapter", or "Department". No separate chapter role.

### 2.5 Capabilities (profile flags, not roles)

| Flag | Who | How Activated |
|------|-----|---------------|
| `is_mentor` | Alumni | Toggles "available for mentorship" on profile |
| `is_mentee` | Students | Fills mentee request form |
| `is_event_organizer` | Any approved user | Assigned by admin |

### 2.6 Status States (not roles)

| Status | Who | Access |
|--------|-----|--------|
| `pending` | Unapproved registrations | Public pages only |
| `approved` | Approved users | Full access per role + scope |
| `rejected` | Rejected registrations | Cannot log in |

---

## 3. PACKAGE-TO-ROLE MAPPING

### 3.1 Roles by Package

| Role | Alumni Connect | Placements | Complete Campus |
|------|:-:|:-:|:-:|
| `institute_owner` | 1 | 1 | 1 |
| `tenant_admin` | 1 | 1 | 1-2 |
| `admin` | 1-2 | 1-2 | 2-3 |
| `placement_officer` | — | 3-5 | 3-5 |
| `alumni` | 10,000 | — | 10,000 |
| `student` | — | 2,000-3,000 | 2,000-3,000 |
| `employer` | — | Unlimited | Unlimited |

### 3.2 Capabilities by Package

| Capability | Alumni Connect | Placements | Complete Campus |
|------------|:-:|:-:|:-:|
| `is_mentor` | Yes | No | Yes |
| `is_mentee` | No | Yes | Yes |
| `is_event_organizer` | Yes | Yes | Yes |

### 3.3 Features by Package

| Feature | Alumni Connect | Placements | Complete Campus |
|---------|:-:|:-:|:-:|
| Alumni directory | Yes | No | Yes |
| Groups / Chapters | Yes | Yes (placement) | Yes (all) |
| Events | Yes | Yes | Yes |
| News | Yes | Yes | Yes |
| Messaging | Yes | Yes | Yes |
| Mentorship | Yes (alumni-alumni) | Yes (mentee) | Yes (cross) |
| Job portal (referral) | Yes | No | Yes |
| Job portal (ATS) | No | Yes | Yes |
| Placement drives | No | Yes | Yes |
| Company CRM | No | Yes | Yes |
| Applicant tracking | No | Yes | Yes |
| Placement reports | No | Yes | Yes |
| Batch eligibility | No | Yes | Yes |
| Cross-module analytics | No | No | Yes |
| Alumni→student mentorship | No | No | Yes |
| Alumni job posting for students | No | No | Yes |

### 3.4 Add-Ons by Package

| Add-On | Alumni Connect | Placements | Complete Campus |
|--------|:-:|:-:|:-:|
| Alumni Giving | Optional | No | Included |
| Accreditation | No | Optional | Included |
| Languages | Optional | Optional | Optional |

---

## 4. STAFFING

### 4.1 Alumni Connect (10,000 alumni)

| Role | Count |
|------|-------|
| `institute_owner` | 1 |
| `tenant_admin` | 1 |
| `admin` | 1-2 |
| `alumni` | 10,000 (billable) |

**Staff: 3-4. Seats: 10,000.**

### 4.2 Placements (2,000-3,000 students)

| Role | Count |
|------|-------|
| `institute_owner` | 1 |
| `tenant_admin` | 1 |
| `admin` | 1-2 |
| `placement_officer` | 3-5 |
| `student` | 2,000-3,000 (billable) |
| `employer` | Unlimited (free) |

**Staff: 6-8. Seats: 2,000-3,000.**

### 4.3 Complete Campus (10,000 alumni + 2,000-3,000 students)

| Role | Count |
|------|-------|
| `institute_owner` | 1 |
| `tenant_admin` | 1-2 |
| `admin` | 2-3 |
| `placement_officer` | 3-5 |
| `alumni` | 10,000 (billable) |
| `student` | 2,000-3,000 (billable) |
| `employer` | Unlimited (free) |

**Staff: 7-10 (single campus). Seats: 12,000-13,000.**
**Scaling: increase admin and placement_officer counts, not role types.**

---

## 5. SCOPE REPLACES JOB TITLES

Same 7 roles, different `module_scope` values:

| UI Label (job title) | Role | module_scope |
|----------------------|------|-------------|
| Alumni Content Manager | `admin` | `["alumni","content"]` |
| Events Coordinator | `admin` | `["alumni","events"]` |
| CSE Placement Coordinator | `placement_officer` | `["placements","dept:CSE"]` |
| ECE Placement Coordinator | `placement_officer` | `["placements","dept:ECE"]` |
| TPO Assistant | `placement_officer` | `["placements"]` |
| Department Faculty Lead | `placement_officer` | `["placements","dept:MECH"]` |
| Mixed-scope Admin | `admin` | `["alumni","placements"]` |
| Unapproved user | any | `approval_status = 'pending'` |

Buyer sees familiar job titles. Backend stays at 7 roles.

---

## 6. PROVISIONING

### 6.1 Package Purchase → Auto-Provision

| Step | Alumni Connect | Placements | Complete Campus |
|------|----------------|------------|-----------------|
| Create tenant | Yes | Yes | Yes |
| First user → `institute_owner` | Yes | Yes | Yes |
| Activate governance roles | owner, admin | owner, admin, placement_officer | All 4 |
| Activate personas | alumni | student, employer | All 3 |
| Activate capabilities | is_mentor, is_event_organizer | is_mentee, is_event_organizer | All 3 |
| Seed features | directory, groups, events, news, messaging, mentorship, jobs (referral) | placements, companies, jobs (ATS), events, groups, messaging, news | All features |
| Deactivate | placement_officer, student, employer | alumni, is_mentor | Nothing |

### 6.2 User Registration

```
Register → pending → admin/tenant_admin reviews → approved (role assigned) OR rejected (no login)
```

### 6.3 Mentor / Mentee

```
Alumni → toggle "available for mentorship" → is_mentor = true
Student → fill mentee form → is_mentee = true
Matching → manual by admin (Phase 2) or automated engine (Phase 3)
```

### 6.4 Group / Chapter

```
Alumni creates group → auto group_owner → group pending → admin approves → visible
Group owner promotes members → group_admin / group_moderator
```

---

## 7. BILLING RULES (structure only, not numbers)

| Category | Billable? |
|----------|----------|
| `alumni` (approved) | Yes — per seat |
| `student` (approved) | Yes — per seat |
| `institute_owner` | No |
| `tenant_admin` | No |
| `admin` | No |
| `placement_officer` | No |
| `employer` | No — unlimited |
| All 5 platform roles | No — ForgeCircle staff |
| Pending users | No — only approved users counted |

---

## 8. IMPLEMENTATION PHASES

| Phase | What | Schema Change? |
|-------|------|:-:|
| 1 | Hide 6 deprecated roles from UI | No |
| 2 | Wire permissions for 7 active roles | No (data only) |
| 3 | Enforce `module_scope` in RLS + build scope-picker UI | No (config + frontend) |
| 4 | Package activation logic in `package_features` | No (data only) |
| 5 | Billing integration (count approved only) | No (logic only) |
| 6 | Deprecation cleanup — remove enum values after migration | Yes (later) |

---

## 9. ONE-PAGE SUMMARY

```
═══════════════════════════════════════════════════════════════
            FORGECIRCLE STRUCTURE — FINAL v4
═══════════════════════════════════════════════════════════════

PACKAGES (3):
  Alumni Connect    Placements    Complete Campus (bundle)

ADD-ONS (3):
  Alumni Giving    Accreditation    Languages

PLATFORM ROLES (5, scale with tenant count):
  platform_owner           Day 1 — strategy, fundraising, top accounts
  platform_admin           Day 1 — ops, support, monitoring, tenant mgmt
  implementation_officer   Day 1 — onboarding, data import, training
  customer_success_manager 50+ tenants — proactive health, renewals, QBRs
  account_manager          200+ tenants — expansion, contracting, pricing

TENANT ROLES (7):
  institute_owner     1 per tenant
  tenant_admin        1-2
  admin               1-3 (module-scoped)
  placement_officer   3-5 (dept-scoped)
  alumni              billable
  student             billable
  employer            free, unlimited

DROPPED (6):
  moderator → group-level
  staff     → admin/placement_officer + scope
  faculty   → placement_officer + dept scope
  recruiter → employer persona
  mentor    → is_mentor flag
  viewer    → pending status

GROUP ROLES (4, contextual):
  group_owner → group_admin → group_moderator → member

CAPABILITIES (3, flags):
  is_mentor    is_mentee    is_event_organizer

STATUS (3):
  pending → approved → rejected

BILLING:
  Billable:  alumni, student (approved only)
  Free:      all governance roles, employer (unlimited)

═══════════════════════════════════════════════════════════════
```

---

*Pricing, approval delegation, mentorship matching UI, cross-module read access, module_scope picker UX, and viewer/auditor role are tracked separately as operational items.*
