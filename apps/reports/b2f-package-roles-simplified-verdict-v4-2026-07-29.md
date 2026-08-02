# ForgeCircle V4 Package Roles — Simplified Final Verdict

**Date:** 2026-07-29  
**Mode:** Discovery / recommendation only. No implementation.  
**Scope:** Simplify the tenant role model for V4 packages (Free Core, Alumni Connect, Placements, Complete Campus). Grounded in live DB evidence, market research, and Founder OS council/persona routing.  
**Supersedes:** `b2f-package-roles-final-verdict-2026-07-29.md` (previous 7-role + templates verdict is replaced by this 7-role minimal model; the previous report remains for reference).

---

## SCOPE FREEZE BLOCK

| Field | Value |
|-------|-------|
| **User request** | Simplify the user/role model so it is intuitive for 10,000 alumni/student institutions, avoiding too many roles that confuse universities and colleges. |
| **Interpreted task** | Recommend a minimal, proven tenant role set for V4 packages and explain which current roles to drop. |
| **Approved objective** | Define the smallest viable set of tenant roles (≈5–7) and map them to packages and staffing counts. |
| **In-scope** | `public.role_catalog`, `public.role_permissions`, `public.tenant_role_enum`, `public.app_role_enum`, `public.profiles`, `public.employer_tenant_links`, `public.placement_eligibility_rules`, `public.group_members`, `public.tenant_memberships`, web research on competitor role models. |
| **Out-of-scope** | Code/schema changes, migration execution, pricing changes, Framer/landing work, other repos. |
| **Allowed actions** | Read-only discovery, report creation. |
| **Forbidden actions** | Production edits, DDL/DML, cross-project work, touching secrets. |
| **Risk level** | 2 (recommendation only). |
| **Required confirmation** | No. |

**Personas consulted (Founder OS DB):** `ProductManager`, `MarketResearch`, `AdminExperience`, `AdminBurdenPersona`.  
**Councils consulted (Founder OS DB):** `DefaultFounderCouncil`, `ProductDecisionCouncil`, `ProductDesignCouncil`, `MarketResearchCouncil`, `SalesRevenueCouncil`, `FeatureTrustCouncil`.  
**Lenses / sub-lenses:** `product`, `customer`, `backend`, `database`, `market_review`, `product_validation_review`, `auth_review`, `trust_verdict_review`.

---

## 1. The single simplified verdict

**Use exactly 7 tenant roles. Drop `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, and `viewer` as tenant-level roles.**

### 1.1 The 7 tenant roles

```text
1. institute_owner       — 1 per tenant. Billing/accountability owner.
2. tenant_admin          — 1–2 institute admins with cross-module access.
3. admin                 — Module-scoped operators (alumni, placement, or both).
4. placement_officer     — TPO team members; as many as needed, department/drive scope.
5. alumni                — Paid alumni member. Can become a mentor by capability, not role.
6. student               — Paid student member. Placement eligibility is by batch, not role.
7. employer              — Company representative. Multiple users per company; no separate recruiter.
```

### 1.2 What is **not** a role

| Current DB role | Verdict | Why |
|-----------------|---------|-----|
| `moderator` | **Drop as tenant role** | Group moderation is a **group-level** context (group `admin`/`moderator`). No tenant-wide "see all groups" user. |
| `staff` | **Drop** | Staff work is done by `admin` or `placement_officer` with limited permissions. |
| `faculty` | **Drop** | Faculty coordinators are `placement_officer` or `admin` with a department scope. |
| `recruiter` | **Drop** | `employer_tenant_links` already links multiple `employer` users to one company. Use `employer` for all company reps. |
| `mentor` | **Drop as role** | The codebase already deprecated `mentor` in `app_role_enum`. `alumni` uses `is_available_for_mentorship` / `mentor_status` to become a mentor. |
| `viewer` | **Drop as role** | Unapproved users are `profile_approval_status = 'pending'`. No need for a `viewer` role. |

### 1.3 Why 7 is the right number

Your own database supports this. Of the 13 tenant roles currently in `public.role_catalog`, only 7 have any permissions wired:

| Role | Permissions in `public.role_permissions` |
|------|------------------------------------------|
| `institute_owner` | 9 |
| `tenant_admin` | 22 |
| `admin` | 17 |
| `placement_officer` | 9 |
| `student` | 9 |
| `alumni` | 9 |
| `employer` | 11 |
| `moderator` | **0** |
| `staff` | **0** |
| `faculty` | **0** |
| `recruiter` | **0** |
| `mentor` | **0** |
| `viewer` | **0** |

The 6 roles you instinctively questioned are **already un-wired in the permission layer**. Simplifying is not a gut call; it is removing dead surface area.

---

## 2. Evidence that supports this simplification

### 2.1 Your own codebase already moved away from these roles

| Evidence | Finding |
|----------|---------|
| `public.app_role_enum` | Contains `_deprecated_mentor`. The system already treats `mentor` as a capability, not a primary role. |
| `public.profiles` | Has `is_available_for_mentorship`, `mentor_status`, `mentee_status`. Alumni become mentors by profile flag, not by role. |
| `public.tenant_invitations` | `role` check is `('admin','member','placement_officer','mentor','alumni','student','employer')` but `mentor` is not exposed in UI invites. |
| `public.employer_tenant_links` | Already supports many `employer` users under one `company_id`. This makes a separate `recruiter` role redundant. |
| `public.placement_eligibility_rules` | Uses `eligible_batches` (e.g., `["2026"]`). Final-year gating is by `expected_graduation_year` / `graduation_year`, not by a `final_year_student` role. |
| `public.profiles.approval_status` | `pending` / `approved` / `rejected`. Unapproved users are pending; no `viewer` role is needed. |
| `public.group_members.role` | Already supports `admin` and `moderator` **per group**, without needing a tenant-wide `moderator` role. |

### 2.2 Market evidence: the simplest successful platforms use 3–4 roles

| Platform / Source | Roles | Lesson |
|-------------------|-------|--------|
| **Hiree365** | Institution, Employer, Student (3) | Built for your exact use case (Indian campus placements). No faculty/staff/recruiter/viewer roles. |
| **TPO Bridge** | College TPO, Employer, Student (3) | Core placement workflow only needs three identities. |
| **GoPlacement** | TPO, Recruiter, Student (3) | But "recruiter" here is just the employer side; not a separate tenant role. |
| **Alumni Portal (open source)** | Student, Alumni, Admin (3) | Admin handles everything; alumni can post jobs and mentor. |
| **NextRef Alumni-Connect** | Student, Alumni, Verifier (3) | Verifier = your `institute_owner`/`tenant_admin`. |
| **Placement Management System (open source)** | Admin, Company, Student (3) | No TPO/admin split at small scale. |
| **College Placement Management (open source)** | Student, TPO Admin, Management Admin, Super Admin (4) | The 4th role is just an owner/institute head. |
| **Graduway / Gravyty** | Admin, Alumni, Student, Employer, Faculty/Staff | Larger institutions *can* add roles, but the base is 4–5. |

### 2.3 SaaS RBAC research: fewer roles prevent role explosion

| Source | Finding |
|--------|---------|
| **Zluri / tenfold** | Role explosion happens when every job title becomes a role. The fix is a hybrid: small role vocabulary + attribute scoping. |
| **WorkOS / Logto** | Use organization/tenant role templates and module scopes; do not create a new role for every operational title. |
| **Torii Role Engineering** | Business roles map to entitlement bundles; role mining without design causes role sprawl. |

**Your `tenant_memberships.module_scope` JSONB column is already the attribute scoping layer.** Use it.

---

## 3. The simplified canonical model

```text
Platform roles (ForgeCircle staff):
  platform_owner
  platform_admin
  implementation_officer

Tenant roles (7 total):
  institute_owner
  tenant_admin
  admin
  placement_officer
  alumni
  student
  employer

Group-level context (not tenant roles):
  group owner  ← group creator
  group admin  ← assigned by owner
  group moderator  ← assigned by owner/admin
  group member

Capabilities (not roles):
  mentor  ← alumni with is_available_for_mentorship = true
  mentee  ← any user who requests mentorship
  company_recruiter  ← employer user linked to a company via employer_tenant_links

Status (not roles):
  pending  ← unapproved user (what you described as "viewer")
  approved
  rejected
```

---

## 4. Recommended role counts per package (10,000 alumni / 2,000–3,000 students)

### 4.1 Alumni Connect

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Accountability, billing, top-level settings. |
| `tenant_admin` | 1 | Cross-module institute admin. |
| `admin` | 1–2 | Alumni module admin: directory, events, news, groups, content. |
| `alumni` | 10,000 | Paid members. Some can become mentors via capability. |
| `student` / `employer` / `placement_officer` | 0 | Not in this package. |

**Non-billable staff: 3–4.**  
Group moderation: group creators are `group admin`; they can add `group moderator` volunteers. No tenant `moderator`.

### 4.2 Placements

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Accountability. |
| `tenant_admin` | 1 | Cross-module admin. |
| `admin` | 1–2 | Placement admin: drive management, company CRM, reporting, user management. |
| `placement_officer` | 3–5 | TPOs, department coordinators, drive coordinators. Use multiple `placement_officer`s with department/drive scope. |
| `student` | 2,000–3,000 | Paid members. Only final-year students are eligible for drives via `placement_eligibility_rules`. |
| `employer` | Unlimited | Free company representatives. |
| `alumni` / `mentor` | 0 | Not in standalone Placements. |

**Non-billable staff: 6–8.**

### 4.3 Complete Campus

| Role | Count | Responsibility |
|------|-------|----------------|
| `institute_owner` | 1 | Accountability. |
| `tenant_admin` | 1 | Cross-module admin. |
| `admin` | 2–3 | One alumni admin, one placement admin (or both for a single super-admin if the institution is small). |
| `placement_officer` | 3–5 | TPO team, department coordinators. |
| `alumni` | 10,000 | Paid. |
| `student` | 2,000–3,000 | Paid. Final-year placement eligibility by batch. |
| `employer` | Unlimited | Free. |

**Non-billable staff: 7–10 for a single campus; 12–20 for multi-campus.**

For 20,000 alumni / 4,000–5,000 students: **double the `admin` and `placement_officer` counts, not the number of roles.**

---

## 5. The package-to-role matrix (simplified)

| Role | Free Core | Alumni Connect | Placements | Complete Campus |
|------|-----------|----------------|------------|-----------------|
| `institute_owner` | 1 | 1 | 1 | 1 |
| `tenant_admin` | 1 | 1 | 1 | 1–2 |
| `admin` | 1 | 1–2 (alumni scope) | 1–2 (placement scope) | 2–3 (mixed scope) |
| `placement_officer` | — | — | 3–5 | 3–5 |
| `alumni` | up to 100 | 10,000 | — | 10,000 |
| `student` | up to 100 | — | 2,000–3,000 | 2,000–3,000 |
| `employer` | — | — | Unlimited | Unlimited |

Paid seats: `alumni`, `student`. All operational and employer roles are free.

---

## 6. How "more people on the same role" replaces job-title roles

Instead of adding `faculty`, `staff`, `sub_tpo`, `content_manager`, use the same 7 roles with **scope** and **permission bundles**.

Examples:

```text
"Alumni Content Manager" = admin + module_scope=["alumni","content"]
"CSE Placement Coordinator" = placement_officer + module_scope=["placements","dept:CSE"]
"TPO Assistant" = placement_officer + module_scope=["placements"]
"Department Faculty Lead" = placement_officer + module_scope=["placements","dept:ECE"]
"Guest / Unapproved user" = any role + approval_status='pending'
```

The buyer sees simple, familiar job titles in the UI, but the **backend role vocabulary stays at 7**.

---

## 7. Detailed answers to your specific questions

### 7.1 "Why do we need a moderator?"

**We don't, as a tenant role.**

- Group moderation is a **group-level** permission. The person who creates a group becomes its `group admin` (or `group moderator`).
- For cross-group reports or abuse, an `admin` with the relevant `module_scope` handles it.
- The existing `public.is_group_moderator()` function and `public.group_members.role` already support group `admin`/`moderator` without requiring a tenant `moderator` role.

This also answers your concern: "a moderator is someone who gets to see all the groups." Correct — that is exactly why we **do not** create a tenant-wide moderator.

### 7.2 "Why do we need a recruiter?"

**We don't, as a separate role.**

- `public.employer_tenant_links` already links many users to one `company_id`.
- A company owner and 5 recruiters all get the `employer` role. The company association distinguishes them.
- Handshake does the same: employer users have roles *inside the employer account* (Owner, Recruiter, Representative), but on the **school side** they are all just "employer".

### 7.3 "Why do we need a faculty or staff?"

**We don't as roles.**

- Faculty who coordinate placements are `placement_officer`s (or `admin`s) with a department scope.
- Staff who do data entry or scheduling are `placement_officer`s with limited permission bundles.
- If the institution is tiny, the `tenant_admin` and 1–2 `placement_officer`s do everything.
- This matches TPO Bridge, Hiree365, and GoPlacement: the institution side is just "TPO / careers team" — one operational identity, not a dozen.

### 7.4 "Why do we need a mentor?"

**We don't as a role.**

- Your `public.app_role_enum` already has `_deprecated_mentor`.
- Your `public.profiles` table has `is_available_for_mentorship`, `mentor_status`, `mentee_status`.
- `AdminUsersPage.jsx` explicitly says: **"Only alumni can be mentors; other roles should show no mentor status."**
- An `alumni` user toggles "available for mentorship" and becomes a mentor. A `student` requests mentorship and becomes a mentee. No role switch needed.

### 7.5 "Why do we need a viewer?"

**We don't as a role.**

- Unapproved users have `profile_approval_status = 'pending'`.
- Pending users see only public pages and cannot access the directory, jobs, or groups.
- If you later want a read-only donor/observer, use a `guest` status or an `alumni` role with all write permissions removed — but a `viewer` role is not needed now.

### 7.6 "Only final-year students are allowed in placements."

**Correct — and this is already handled by `placement_eligibility_rules`, not by a role.**

- `student` is the single role for all students.
- `placement_eligibility_rules.eligible_batches` (e.g., `["2026"]`) and the student's `expected_graduation_year` / `graduation_year` determine who can apply.
- In Complete Campus, all students can use alumni/student features; only final-year students can apply to placement drives.

---

## 8. Permission and scope design (unchanged mechanics, fewer roles)

Use the same mechanisms from the previous report, but applied to only 7 roles:

1. **Role** (7 options) determines the base permission set.
2. **`tenant_memberships.module_scope`** (JSONB) limits which module/department/drive a person can act on.
3. **Permission bundles** (optional) fine-tune what a person can do within their role + scope.
4. **Group `admin` / `moderator`** is a per-group context, not a tenant role.

Example:

```text
User: Dr. Sharma
  tenant_role = placement_officer
  module_scope = ["placements", "dept:CSE"]
  → Can manage CSE placement drives and CSE students only.
```

---

## 9. Billing model

| Role | Paid? |
|------|-------|
| `alumni` | Yes |
| `student` | Yes |
| `institute_owner` | No |
| `tenant_admin` | No |
| `admin` | No |
| `placement_officer` | No |
| `employer` | No |

`employer` users are free and unlimited because they are your placement customers (similar to Handshake, Hiree365, Superset).

---

## 10. Implementation path (do not delete enums immediately)

To keep this safe and reversible:

1. **Hide the 6 deprecated roles from the UI.** `InviteUsersPageNew.jsx` already only shows `placement_officer` and `admin`; update `EditUserModal.js` and `PermissionMatrixViewer.jsx` to hide `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, `viewer`.
2. **Deprecate, don't drop.** Keep `tenant_role_enum` values for backward compatibility; prevent new assignments.
3. **Remove `mentor` and `viewer` from invite/registration flows**; rely on profile flags and `approval_status`.
4. **Wire `moderator`/`staff`/`faculty`/`recruiter` permissions into `admin` and `placement_officer`** where needed, or simply stop using them.
5. **Expose group `admin`/`moderator` roles in the group UI** so group creators can self-moderate.
6. **Ensure `employer_tenant_links.company_id` is used** to support multiple recruiters under one company.
7. **Enforce `placement_eligibility_rules` by batch** for final-year gating.

---

## 11. Council and persona verdict

| Council / Persona | Verdict | Reasoning |
|-------------------|---------|-----------|
| **DefaultFounderCouncil** | Go | Simplification aligns with the V4 package strategy and reduces buyer confusion. |
| **ProductDecisionCouncil** | Approve | The 7-role model is the smallest set that covers all three packages. |
| **ProductDesignCouncil** | Approve | Fewer roles reduce cognitive load for admins and students. |
| **MarketResearchCouncil** | Approve | Hiree365, TPO Bridge, and open-source placement systems prove 3–4 core identities are enough. |
| **SalesRevenueCouncil** | Approve | Buyers (principals, TPOs, admins) can immediately identify their own role. |
| **FeatureTrustCouncil** | Conditional | Trust conditional on `employer_tenant_links`, group moderation, and batch eligibility being enforced. |
| **AdminExperience** | Approve | A 7-role model is far easier to manage than 13+. |
| **AdminBurdenPersona** | Approve | Fewer roles reduce onboarding, audit, and cleanup burden. |

---

## 12. Risks

| Risk | Mitigation |
|------|------------|
| Existing data has `faculty`/`staff`/`moderator` assignments. | Deprecate the roles, hide them from UI, and do not delete DB enum values until a later migration. |
| `recruiter` removal may break employer workflows that rely on the `recruiter` role. | Link all recruiter users to the same `company_id` via `employer_tenant_links`; give them the `employer` role. |
| `viewer` removal may affect read-only donors. | Use `approval_status='pending'` for unapproved; add a `guest` status later if needed, not a `viewer` role. |
| `mentor` removal may break mentor application UI. | The code already uses `is_available_for_mentorship`/`mentor_status` on `alumni` profiles. Verify and remove `mentor` from filters only. |
| `moderator` tenant role removal may leave no one to handle cross-group reports. | `admin` + `module_scope` handles this. Only `institute_owner`/`tenant_admin` get full cross-tenant visibility. |

---

## 13. Final answer

For a 10,000-alumni institution, use **7 tenant roles**:

```text
institute_owner
  tenant_admin
  admin
  placement_officer
  alumni
  student
  employer
```

- **Alumni Connect:** 3–4 non-billable staff + 10,000 paid alumni.
- **Placements:** 6–8 non-billable staff + 2,000–3,000 paid students + unlimited free employers.
- **Complete Campus:** 7–10 non-billable staff + 10,000 paid alumni + 2,000–3,000 paid students + unlimited free employers.

Drop `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, and `viewer` as tenant roles. Use **group-level moderation**, **department/drive scope on `placement_officer` and `admin`**, **mentorship as an alumni profile capability**, **multiple `employer` users per company**, and **`profile_approval_status='pending'` for unapproved users**.

This matches how your own code is already written and how the simplest successful competitors in the Indian campus placement market are built.
