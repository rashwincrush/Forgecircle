# ForgeCircle V4 Package Roles — Final Verdict

**Date:** 2026-07-29  
**Mode:** Discovery / recommendation only. No implementation.  
**Scope:** Final, consolidated recommendation for which user roles to expose, how many, and how to scope them for Free Core, Alumni Connect, Placements, and Complete Campus (10,000 alumni scenario).  
**Councils consulted (Founder OS DB):** `DefaultFounderCouncil`, `ProductDecisionCouncil`, `ProductDesignCouncil`, `MarketResearchCouncil`, `PricingIntelligenceCouncil`, `SalesRevenueCouncil`, `FeatureTrustCouncil`, `SecurityArchitectureThreatCouncil`, `SecurityReleaseRiskCouncil`.  
**Personas / lenses consulted (Founder OS DB):** `ProductManager`, `MarketResearch`, `PricingArchitect`, `SearchIntelligence`, `CompetitorIntelligenceOfficer`, `AdminExperience`, `AdminBurdenPersona`, `UXFrictionHunter`, plus Founder OS lenses: `product`, `research`, `revenue`, `sales`, `security`, `customer`, `operations` and sub-lenses: `market_review`, `pricing_review`, `product_validation_review`, `auth_review`, `rls_review`, `trust_verdict_review`, `customer_feedback_review`.

---

## 1. The single final verdict

**Use your existing 13 tenant roles exactly as they are. Do not add a `module_admin` DB role and do not create job-title roles such as `content_manager`, `event_manager`, `alumni_coordinator`, or `sub_tpo`.**

Instead, build a **role-template layer** on top of the existing roles. A role template is a saved combination of:

```text
canonical tenant role  +  module_scope  +  permission bundle
```

Example templates:

```text
"Alumni Content Manager"  = admin      + module_scope=["alumni","content"]    + bundle: news, events, groups
"Alumni Chapter Lead"     = moderator  + module_scope=["alumni","group:123"]  + bundle: group_moderation
"CSE Placement Coordinator"= staff     + module_scope=["placements","dept:CSE"] + bundle: placement_ops
"TPO Assistant"           = admin      + module_scope=["placements"]          + bundle: placement_admin
```

This gives you the flexibility of the "permission bundle" model without changing the canonical role enum, without role explosion, and without a risky migration of `admin` semantics.

**Seat billing:** only `alumni` and `student` (plus external `mentor` if not an alum) are paid. All operational and guest roles are free/unlimited.

**Staffing for 10,000 alumni / 2,000–3,000 students:**

| Package | Non-billable staff/moderator accounts |
|---------|---------------------------------------|
| Alumni Connect | 8–13 |
| Placements | 8–15 |
| Complete Campus | 20–35 (single campus) / 35–50 (multi-campus) |

---

## 2. Why this is the best option

### 2.1 It reconciles the three proposals you already have

| Proposal | Good part | Risk |
|---|---|---|
| **Option A (first report):** 16 roles, wire the missing 6, bill only members. | Correct counts and billing model. | Still treats `admin` as one broad role and does not explicitly solve the "content manager / event manager" problem. |
| **Option B (13-tenant-role model):** no new DB roles, use `module_scope`. | Keeps the schema stable. | Underspecified on how a single `admin` role becomes an "alumni admin" vs "placement admin". |
| **Option C (canonical model with `module_admin` + permission bundles):** clean conceptual model. | Prevents role explosion long-term. | Adding a new `module_admin` DB role requires a schema migration, UI changes, and rewrites existing `admin` paths. |

**Final verdict = Option B + the configuration layer from Option C.**

- Keep the 13 tenant roles as the canonical enum.
- Use `tenant_memberships.module_scope` (already in the schema, currently unused) to limit which modules a person can act on.
- Add a **permission bundle** concept to `role_permissions` or `tenant_memberships.metadata` so the same role can carry different permission sets per template.
- Expose **role templates** in the UI so the buyer sees familiar job titles, but the backend still stores only `admin`, `staff`, `moderator`, etc.

This avoids the migration risk of adding `module_admin` while still preventing the anti-pattern of 50+ job-title roles.

### 2.2 It is backed by SaaS RBAC research

| Source | Finding | How it applies to ForgeCircle |
|---|---|---|
| **WorkOS multi-tenant RBAC** | Use tenant-scoped roles + permissions. For scale, use **role templates** (global defaults + tenant-level diffs). | ForgeCircle already has tenant-scoped roles. The missing piece is the **template/bundle** layer, not more roles. |
| **Torii Role Engineering** | Business roles map to entitlement bundles. Role mining without business-led design causes role explosion. | "Content manager" is a business role template, not a DB role. The entitlement bundle maps to existing `admin` + content permissions. |
| **Logto organization templates** | Reusable sets of roles and permissions per organization/tenant. | Package activation should apply an organization template that sets default role templates + module scopes. |
| **AWS prescriptive guidance** | RBAC is less effective when users span multiple roles or responsibilities are complex; combine with attribute-based scoping. | `module_scope` is the attribute that scopes a role. |

### 2.3 It is backed by moderation research

| Source | Finding | Implication |
|---|---|---|
| **BuddyBoss** | 1 active moderator per 1,000 active members; above 5,000 members you need a moderation team, not one admin. | For 10,000 alumni with ~20% active = 2,000 actives, the **floor** is 2 FTE moderators; the realistic operating team is 4–8. |
| **Jatra Community** | Ratio holds up to ~20,000 members; 80/20 Pareto; staffing should match activity, not registration. | Do not staff 10 moderators just because you have 10,000 registrants. Start with 4–8 and scale by reports/month. |
| **Gainsight / Emoderation** | A moderator can process ~1,085 posts/month or ~242 topics/month. | If your 10,000-alumni community produces 2,000 posts/month, 2 moderators are enough; if 8,000 posts/month, you need 7–8. |
| **IFTAS 2025 Trust & Safety** | Average mod-to-account ratio has shifted to 1:3,500 active accounts, but burnout is chronic; 1 in 5 moderators report trauma. | Design for **volunteer + lead moderator** tiers, provide tooling, and do not over-concentrate power in one person. |

### 2.4 It is backed by Indian placement-staffing research

| Source | Finding | Implication |
|---|---|---|
| **UVCE TPO report** | 1 TPO for ~475 registered placement students, plus faculty department coordinators. | For 2,000–3,000 placement-active students, 1 head TPO + 1–2 assistants is realistic. |
| **IIIT Bhagalpur** | Faculty In-Charge + Training and Placement Officer. | TPO structure is typically 1–2 officers plus faculty dept leads. |
| **GCOEC TPO** | 3-person TPO office for a government engineering college. | Small colleges run lean; larger institutions add 1 coordinator per department or per 500 students. |
| **BBEC TPO** | 14-person combined T&P office (unified in 2022 across departments). | Multi-department colleges can scale to 10–15 staff, but the core TPO team is small. |
| **CorpReady NAAC/NEP-2020** | Placement cell now central to NAAC Criterion 5; needs charter, SOPs, data & consent, grievance, reporting. | The product must support **governance/audit** roles (`viewer`, `institute_owner`) and structured approval workflows, not just volume. |

### 2.5 It is backed by EdTech/SaaS pricing research

| Source | Finding | Implication |
|---|---|---|
| **illumine** | "Do I pay for each staff member? No. Pricing is based on students, not staff." | Operational and guest accounts must be free. |
| **Albert** | $18/student/year; admin features included. | Per-student pricing with admin included is the market expectation. |
| **TeachHero** | Seats = actively enrolled students. | Paid seats should be active/current, not every contact ever. |
| **ProProfs LMS** | "Unlimited Admins/Instructors." | Unlimited free admin accounts is a competitive norm. |
| **Teach 'n Go** | Unlimited teachers, unlimited portal users, per live students. | Staff and guest users are not metered. |

---

## 3. The recommended canonical model

```text
Platform roles (ForgeCircle staff):
  platform_owner
  platform_admin
  implementation_officer

Tenant roles (canonical, 13 total):
  institute_owner       ← one per tenant, billing/accountability owner
  tenant_admin          ← cross-module super-admin for the institution
  admin                 ← module-scoped administrator (can be alumni or placement)
  placement_officer     ← TPO / head of placement
  moderator             ← content/group moderation, scoped by module or group
  staff                 ← operational execution, scoped by module
  faculty               ← department-level coordinator or advisor
  student               ← paid member
  alumni                ← paid member
  employer              ← free guest
  recruiter             ← free guest
  mentor                ← free if already an alum; paid only if external
  viewer                ← free read-only

Configuration layer (not DB roles):
  role templates        ← saved (role + module_scope + permission bundle)
  permission bundles    ← groups of permission keys per job function
  capabilities          ← user-level toggles: mentor, group_owner, event_organizer, report_reviewer
  group roles           ← owner, admin, moderator, member (contextual per group)
```

**Critical rule:** the 13 tenant roles are the only roles stored in `role_catalog`. Everything else is a template, bundle, capability, or group role.

---

## 4. Recommended role counts per package (10,000 alumni)

Assumptions:
- 10,000 registered alumni.
- ~20% monthly active = 2,000 active alumni.
- ~30–50 alumni groups/chapters.
- ~2,000–3,000 current placement-active students.
- ~5 academic departments.

### 4.1 Alumni Connect

| Role | Count | Scope / why |
|------|-------|-------------|
| `institute_owner` | 1 | Principal/Director or head of alumni relations. |
| `tenant_admin` | 1–2 | Cross-module admin + backup. |
| `admin` | 2–3 | Module-scoped alumni admins (content, events, directory). Use role templates. |
| `moderator` | 4–8 | Tenant-level + group-level moderators. Start with 4; scale by report volume. |
| `staff` | 1–2 | Data entry, event support, member onboarding. |
| `faculty` | 0–2 | Faculty advisors for student-alumni chapters. |
| `alumni` | 10,000 | Paid member seats. |
| `mentor` | 20–200 | Capability toggled on alumni accounts. Free because already an alumni seat. |
| `viewer` | Unlimited | Donors, auditors, parents. Free. |
| `student`, `placement_officer`, `employer`, `recruiter` | 0 | Not in this package. |

**Total non-billable staff/moderators: 8–13.**

**Group-level staffing:** 1 group owner + 1 group admin + 1–2 group moderators per chapter. Across 30–50 chapters this is ~30–100 volunteer group leaders, but they are **contextual group roles**, not tenant-wide `moderator` accounts.

### 4.2 Placements

| Role | Count | Scope / why |
|------|-------|-------------|
| `institute_owner` | 1 | Final accountability. |
| `tenant_admin` | 1–2 | Cross-module admin. |
| `admin` | 1–2 | TPO assistants, module-scoped to `placements`. |
| `placement_officer` | 1–3 | Head TPO + assistant(s). |
| `faculty` | 5–10 | Department coordinators, scoped to department. |
| `moderator` | 2–3 | Moderate placement groups and employer messages. |
| `staff` | 1–3 | Scheduling, employer coordination, data entry. |
| `student` | 2,000–3,000 | Paid member seats (active placement cohort). |
| `employer` | Unlimited | Free guests, invited by TPO. |
| `recruiter` | Unlimited | Free guests under an employer. |
| `viewer` | Unlimited | Parents, auditors. |
| `alumni`, `mentor` | 0 | Not in standalone Placements. |

**Total non-billable staff/moderators: 8–15.**

### 4.3 Complete Campus

| Role | Count | Scope / why |
|------|-------|-------------|
| `institute_owner` | 1 | One owner. |
| `tenant_admin` | 2 | One for alumni, one for placement (or one + backup). |
| `admin` | 3–5 | Split across alumni and placement modules via role templates. |
| `placement_officer` | 2–3 | TPO team. |
| `faculty` | 10–20 | Department coordinators + faculty mentors. |
| `moderator` | 6–12 | Cover alumni groups, placement groups, and message reports. |
| `staff` | 3–5 | Alumni + placement operations. |
| `alumni` | 10,000 | Paid. |
| `student` | 2,000–3,000 | Paid. |
| `mentor` | 50–500 | Alumni mentor capability; free if already an alumni seat. |
| `employer` / `recruiter` | Unlimited | Free guests. |
| `viewer` | Unlimited | Free read-only. |

**Total non-billable staff/moderators: 20–35 (single campus); 35–50 (multi-campus).**

---

## 5. The package-to-role matrix

| Role | Free Core | Alumni Connect | Placements | Complete Campus |
|------|-----------|----------------|------------|-----------------|
| `institute_owner` | 1 | 1 | 1 | 1 |
| `tenant_admin` | 1 | 1–2 | 1–2 | 2 |
| `admin` | 1 | 2–3 (alumni scope) | 1–2 (placement scope) | 3–5 (mixed scope) |
| `placement_officer` | — | — | 1–3 | 2–3 |
| `faculty` | — | 0–2 | 5–10 | 10–20 |
| `moderator` | — | 4–8 | 2–3 | 6–12 |
| `staff` | — | 1–2 | 1–3 | 3–5 |
| `alumni` | up to 100 | 10,000 | — / add-on | 10,000 |
| `student` | up to 100 | — | 2,000–3,000 | 2,000–3,000 |
| `mentor` | — | 20–200 | — | 50–500 |
| `employer` | — | — | Unlimited | Unlimited |
| `recruiter` | — | — | Unlimited | Unlimited |
| `viewer` | up to 100 | Unlimited | Unlimited | Unlimited |

Paid seats in bold: `alumni`, `student`, external `mentor`. All other roles are free.

---

## 6. Permission and scope design

### 6.1 How `module_scope` works

`public.tenant_memberships.module_scope` is JSONB. Every row currently shows `["all"]`, which means it is unused. Use it like this:

```sql
module_scope = ["alumni", "content"]           -- alumni content admin
module_scope = ["placements", "dept:CSE"]      -- CSE placement coordinator
module_scope = ["alumni", "group:uuid-123"]    -- chapter moderator
module_scope = ["all"]                         -- tenant-wide super-admin
```

`can_access_feature()` should be extended to check:

1. Does the user have a required permission for this feature? (`role_permissions`)
2. Is the feature in a module the user's `module_scope` allows? (`feature_catalog.module` vs `module_scope`)
3. Is the user's package entitled to this module? (`package_features`)

If any check fails, deny.

### 6.2 Permission bundles

Do not create new roles for every job function. Create bundles as rows in a new `permission_bundles` table or as `metadata` in role templates.

Example bundles:

```text
Bundle: alumni_content_manager
  Permissions: news.manage, events.manage, groups.moderate, directory.view

Bundle: placement_coordinator
  Permissions: placements.view, placements.manage_drive, companies.view, students.view_dept

Bundle: alumni_moderator
  Permissions: tenant.content.moderate, groups.moderate, messaging.reports.view
```

A role template then becomes:

```text
name: "Alumni Content Manager"
role: admin
module_scope: ["alumni", "content"]
permission_bundle: alumni_content_manager
```

### 6.3 Role hierarchy

Keep the existing hierarchy for authorization convenience, but enforce that a higher role cannot bypass `module_scope`:

```text
institute_owner > tenant_admin > admin > placement_officer > moderator > staff > faculty > mentor > recruiter > employer > alumni > student > viewer
```

A `tenant_admin` with `module_scope=["placements"]` still has tenant-wide authority **within** placement modules, but cannot act on alumni-only modules unless also granted that scope.

---

## 7. Seat/billing model

| Category | Paid? | Counted against seat pool? |
|----------|-------|----------------------------|
| `alumni` | Yes | Yes |
| `student` | Yes | Yes |
| `mentor` (external, not an alum) | Yes | Yes, or as a separate guest-mentor pool |
| `mentor` (alumni) | No | No (already an alumni seat) |
| `employer` | No | No |
| `recruiter` | No | No |
| `viewer` | No | No |
| All operational roles | No | No |

Use `public.tenant_seat_pools` to track paid limits per package. Populate it at package purchase:

```text
Alumni Connect:  seat_type = "alumni",    limit = purchased_alumni_count
Placements:      seat_type = "student",   limit = purchased_student_count
Complete Campus: seat_type = "member",    limit = total_purchased_members
```

---

## 8. Group-level moderation

`public.is_group_moderator()` and RLS already support a `moderator` value in `public.group_members.role`, but the UI only exposes `admin` and `member`. Fix this.

| Group role | Can do | Cannot do |
|------------|--------|-----------|
| **Owner** | Full control, transfer/delete group | — |
| **Admin** | Members, settings, events, pinned posts | Delete group unless owner |
| **Moderator** | Approve/remove posts, mute/ban members, pin posts, review reports | Change group settings, add admins |
| **Member** | Post/comment per group rules | Moderate |

For 30–50 alumni chapters: each chapter should have 1 owner + 1 admin + 1–2 moderators. These are **contextual group memberships**, not separate tenant roles.

---

## 9. Critical-path implementation (do these first)

1. **Wire the 6 orphan tenant roles** (`moderator`, `staff`, `faculty`, `mentor`, `recruiter`, `viewer`) in `public.role_permissions` with real, scoped permission sets.
2. **Fix legacy `super_admin` strings** in `public.feature_role_permissions` to `institute_owner`.
3. **Make `tenant_memberships.module_scope` authoritative.** Currently it is `["all"]` for everyone and unused.
4. **Create the role-template configuration layer** (new table or `metadata`) without adding DB roles.
5. **Map `package_features` to real V4 packages** (`free_core`, `alumni_connect`, `placements`, `complete_campus`).
6. **Populate `tenant_seat_pools`** and enforce paid-seat limits.
7. **Expose group `moderator` role in the UI.**
8. **Add `recruiter` → `employer` `company_id` delegation.**

---

## 10. Council and persona verdict alignment

| Council / Persona | Verdict | Reasoning |
|-------------------|---------|-----------|
| **DefaultFounderCouncil** | Go | The model is implementable with existing schema and aligns with the V4 package strategy. |
| **ProductDesignCouncil** | Approve | No new DB roles prevents role explosion; role templates solve the job-title problem. |
| **ProductDecisionCouncil** | Approve | Module scoping via `tenant_memberships.module_scope` is the existing, intended mechanism. |
| **MarketResearchCouncil** | Approve | Alumni and placement platforms both use scoped admin/moderator structures; no need for new role concepts. |
| **PricingIntelligenceCouncil** | Approve | EdTech market norm is per-student pricing with unlimited staff/admin; employer/recruiter as free guests. |
| **SalesRevenueCouncil** | Approve | Buyers (TPO, alumni officer, principal) can see themselves in the 13 existing roles. |
| **FeatureTrustCouncil** | Conditional | Trust is conditional on the 6 orphan roles being wired and `module_scope` enforced before release. |
| **SecurityArchitectureThreatCouncil** | Conditional | Privilege separation between group-level and tenant-level moderation is strong; must be enforced in RLS. |
| **AdminBurdenPersona** | Approve | Role templates reduce onboarding burden vs. manually assigning 50 permissions. |
| **AdminExperience** | Approve | Small, named role templates are easier to explain than raw roles + permissions. |

---

## 11. Risks and unknowns

| Risk | Mitigation |
|------|------------|
| `module_scope` is currently unused; many functions ignore it. | Extend `can_access_feature()` and RLS policies to check `module_scope` before launch. |
| `admin` currently has broad `access:all` permissions. | Split `admin` into base permissions + module-scoped bundles; do not give every `admin` every permission. |
| `moderator` role has zero permissions today. | This is the highest-priority fix; otherwise the package cannot support group moderation. |
| Group `moderator` is not exposed in the UI. | Add it to group management and educate admins to delegate chapter moderation. |
| Placement-staffing numbers vary widely by institution size. | Provide per-student and per-department calculators in onboarding, not hard-coded defaults. |
| Mentors may be external and should be paid. | Define a clear policy: internal alumni mentor = free; external mentor = paid or limited. |

---

## 12. Final answer to the original question

> "How many user roles can we give to each package for 10,000 alumni?"

**You do not need new roles. Use the 13 tenant roles you already have, plus `module_scope` and role templates.**

For a 10,000-alumni institution:

- **Alumni Connect:** 8–13 non-billable staff/moderators + 10,000 paid alumni.
- **Placements:** 8–15 non-billable staff/moderators + 2,000–3,000 paid students.
- **Complete Campus:** 20–35 non-billable staff/moderators + 10,000 paid alumni + 2,000–3,000 paid students.

Only `alumni` and `student` (and external `mentor`) consume paid seats. Admins, staff, faculty, placement officers, moderators, viewers, employers, and recruiters are free and unlimited.

The next step is to wire the 6 orphan roles, make `module_scope` authoritative, and build the role-template configuration layer.
