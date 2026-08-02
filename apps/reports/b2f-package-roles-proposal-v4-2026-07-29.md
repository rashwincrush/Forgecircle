# ForgeCircle V4 Package-to-Role Mapping & Staffing Verdict

**Date:** 2026-07-29  
**Mode:** Discovery / recommendation only. No implementation.  
**Scope:** Define which tenant roles are available, how many, and what permissions each needs for the V4 packages: Free Core, Alumni Connect, Placements, Complete Campus. Scenario: a tenant with ~10,000 alumni.  
**Councils/personas consulted:** `forge-router`, `search-intelligence`, `competitor-intelligence-officer` (skill invocation), `MarketResearch`, `SecurityComplianceCouncil` (via `Security Architecture and Threat Council` / `Security Release and Risk Council` DB records), `ProductDesignCouncil`, `PricingIntelligenceCouncil`, `SalesRevenueCouncil`.

---

## SCOPE FREEZE BLOCK

```
User request:              Propose user roles and their quantities for each V4 package, specifically for a 10,000-alumni tenant, covering moderation, administration, and content management.
Interpreted task:          Build a package-scoped RBAC + staffing model for Free Core, Alumni Connect, Placements, and Complete Campus.
Approved objective:        Deliver a research-backed role-to-package mapping with recommended headcounts, permission boundaries, and seat-billing rules.
In-scope files/folders:    apps/reports/; database tables public.role_catalog, public.permission_catalog, public.role_permissions, public.feature_role_permissions, public.feature_permission_requirements, public.feature_catalog, public.packages, public.package_features, public.tenant_memberships, public.group_memberships.
Out-of-scope:              Code changes; migration application; live package/price edits; UI redesign.
Allowed actions:           read-only discovery, report creation.
Forbidden actions:         cross-project queries, edits to secrets, production data changes, code deployment.
Task classification:
  app_type:                web_saas
  industry:                edtech
  lifecycle_phase:         build
  decision_category:       build
  risk_level:              2
  lens:                    product
  sub_lens:                rbac / packaging
  has_public_claim:        false
  has_financial_impact:    true
  touches_production:      false
  touches_secrets:         false
  requested_action:        create
Personas selected:         ProductManager, SecurityComplianceCouncil, PricingArchitect, MarketResearch, SearchIntelligence
Councils selected:         ProductDesignCouncil, PricingIntelligenceCouncil, SalesRevenueCouncil, SecurityArchitectureThreatCouncil, SecurityReleaseRiskCouncil
Skills selected:           search-intelligence, competitor-intelligence-officer
Missing skills:            none
Engine:                    discovery / recommendation
Playbook:                  monetization_os_rulebook, b2f_traceability_playbook
Layers touched:            backend, database, product, security, revenue
Industry matrix:           edtech
Stop conditions:           missing DB evidence, contradictory package scope, unresolvable seat-billing conflict
Required confirmation:     no
```

---

## 1. Executive verdict (tl;dr)

- **Billable seats should be the *member* roles** (`alumni`, `student`, plus any external `mentor` who is not already an alum). **Admin/staff/faculty/placement officers and `viewer` accounts should be free**, mirroring common EdTech/SaaS pricing (NavEd, NexEd, illumine, SchoolTrix). `employer` and `recruiter` are external guests and must be free.
- **Alumni Connect** needs a small governance team (1 institute owner, 1–2 tenant admins, 3–5 admins, 5–10 volunteer moderators, 2–5 staff) and up to 10,000 paid `alumni` seats. Mentors are simply `alumni` who enable mentor features.
- **Placements** (bought standalone) is sized by the *current student/candidate* population, not all 10,000 alumni. Recommended: 1 institute owner, 1–2 tenant admins, 2–3 admins, 2–3 placement officers, 5–10 faculty coordinators, 2–3 moderators, plus paid `student` seats and unlimited free `employer`/`recruiter` guests.
- **Complete Campus** is the only package that should expose *all* roles and all modules. For a 10,000-alumni institution: 1 institute owner, 2 tenant admins, 5–8 admins, 2–3 placement officers, 8–12 moderators, 3–5 staff, 10–20 faculty, 10,000 paid alumni, plus current students, employers, recruiters, and mentors.
- **The `moderator`, `staff`, `faculty`, `mentor`, `recruiter`, and `viewer` roles are currently un-wired in `public.role_permissions`.** Before these counts can be enforced, each needs a real permission set.
- **Group-level moderation needs a `moderator` group role** (`public.group_members.role` already supports `admin` and `moderator` in RLS/Helpers, but it is not exposed in the UI).

---

## 2. Evidence used

### 2.1 Database evidence (ForgeCircle DB)

| Query | Finding |
|-------|---------|
| `SELECT ... FROM public.role_catalog ORDER BY priority` | 16 roles exist: 3 platform, 13 tenant. `moderator`, `staff`, `faculty`, `recruiter`, `mentor`, `viewer` have **zero** rows in `public.role_permissions`. |
| `SELECT role, COUNT(*) FROM public.role_permissions GROUP BY role` | Only `institute_owner` (9), `tenant_admin` (22), `admin` (17), `placement_officer` (9), `student` (9), `alumni` (9), `employer` (11) are wired. |
| `SELECT * FROM public.feature_role_permissions` | Only `admin`, `super_admin`, `alumni`, `employer`, `placement_officer`, `student` are referenced. `super_admin` is a legacy label mapped to `institute_owner` in code, but `feature_role_permissions` still uses the old string. |
| `SELECT DISTINCT role FROM public.group_members` | Group-level roles are only `admin` and `member` in data; `moderator` exists in `is_group_moderator()` and RLS policies but is not being assigned. |
| `SELECT ... FROM public.packages` | Legacy packages `starter` / `growth` / `enterprise` / `plus` / `employer_pro` still active. No V4 packages (`alumni_connect`, `placements`, `complete_campus`) exist. |
| `SELECT package_id, feature_key, is_included FROM public.package_features` | All packages currently include all features (`is_included = true`). The table is not V4-ready. |
| `SELECT tenant_role, COUNT(*) FROM public.tenant_memberships WHERE is_active` | In-use roles: `viewer` 18, `employer` 18, `tenant_admin` 11, `alumni` 11, `admin` 10, `placement_officer` 10, `student` 8. No active `moderator`, `staff`, `faculty`, `recruiter`, `mentor`. |
| `SELECT * FROM public.tenant_seat_pools` | Empty table. This is the natural place to store per-package paid-seat limits, but nothing is configured. |
| `SELECT module_scope FROM public.tenant_memberships` | All rows are `["all"]`. The JSONB column is the right vehicle for package/module scoping, but it is unused. |

### 2.2 Market / research evidence

| Source | Finding |
|--------|---------|
| BuddyBoss / Jatra Community | 1 active moderator per ~1,000 active members is a common rule of thumb. With 20–30% monthly actives in a 10,000-member community, that is **2–3 active moderators**; most teams size to **5–10** for coverage + burn-out. |
| Facebook Groups / LinkedIn Groups | LinkedIn allows 10 owners + 20 managers per group; Facebook guidance for 10K+ groups is **2 admins + 4–6 moderators**. |
| WhatsApp Communities | 20 community admins; 50 sub-groups. Scales via distributed group admins. |
| EIU Career Services Benchmark (2011–12) | Average career-services professional to student ratio is **1:1,645**; at 20,000+ student schools it stretches to **1:5,876**. For 2,000–5,000 candidates, **2–3 placement officers** is realistic. |
| IIT Guwahati / RGIPT TPO job ads | Indian institutions typically have **1–2 TPOs per campus** plus faculty placement coordinators. |
| NavEd / NexEd / illumine / SchoolTrix / Pathshala | EdTech/SIS pricing commonly **does not charge for teachers, staff, administrators, or parents**. Seats are per-student or flat. |
| Almabase / Graduway / Hiree365 | Alumni platform pricing is usually based on emailable contacts / alumni size or per-student; admin accounts are included. |
| SaaS RBAC best-practice (WorkOS, EnterpriseReady, LoginRadius) | Start with coarse roles (owner/admin/member/viewer), use tenant-scoped roles, enforce at the data layer, keep roles aligned with job functions not job titles. |

---

## 3. Proposed V4 package-to-role model

### 3.1 Package module scopes

| Package | Module scope (proposed `tenant_memberships.module_scope`) | Notes |
|---------|-----------------------------------------------------------|-------|
| **Free Core** | `core`, `profile`, `directory`, `notifications`, `privacy_center`, `support` | Free; max 100 users (legacy `starter` max_users). |
| **Alumni Connect** | Free Core + `directory`, `messaging`, `groups`, `events`, `news`, `mentorship`, `jobs` (referral/view only), `alumni_giving` (add-on), `i18n` (add-on) | Alumni-only community module. |
| **Placements** | Free Core + `jobs` (full lifecycle), `companies`, `placements`, `outcome_evidence`, `groups`, `events`, `news`, `i18n` (add-on) | Student + employer + TPO module. |
| **Complete Campus** | `all` | Bundle of Alumni Connect + Placements + all add-ons. |

### 3.2 Seat-billing rule

| Role type | Billable? | Rationale |
|-----------|-----------|-----------|
| `alumni`, `student` | **Yes** (paid per seat) | These are the value-consuming end users. |
| `mentor` | **Yes if external; No if an existing alum** | A mentor who is an `alumni` is already a paid seat. A non-alum mentor should either count as a paid guest or be excluded from the alumni count. |
| `employer`, `recruiter` | **No** | External guests that create value for the institution; charging them kills network effects. |
| `viewer` | **No** | Read-only parents, donors, auditors. |
| `institute_owner`, `tenant_admin`, `admin`, `moderator`, `staff`, `placement_officer`, `faculty` | **No** | Operational roles required to run the platform. Standard EdTech practice. |

**Implication for pricing:** the quoted "per student / month" should mean "per paid member seat (alumni or student) / month". Admin, staff, faculty, TPO, moderators, viewers, employers, and recruiters do not consume paid seats.

---

## 4. Recommended role counts for a 10,000-alumni tenant

Assumptions:
- 10,000 emailable/registered alumni.
- ~2,000–3,000 current students (for Placements/Complete Campus).
- ~20% monthly active alumni = 2,000 active members; therefore **2–3** full-time-equivalent moderators is the research floor, with **5–10** volunteer moderators as a safer operating target.
- Alumni chapters/groups: ~30–50 groups. Each group: 1 admin + 1–2 moderators (group-level, not tenant-level).

### 4.1 Free Core

| Role | Allowed? | Recommended count | Notes |
|------|----------|-------------------|-------|
| `institute_owner` | Yes | 1 | Required to create the tenant. |
| `tenant_admin` | Yes | 1 | Day-to-day admin for the free account. |
| `admin` | Yes | 1 | Cannot exceed the free-user cap. |
| `student` / `alumni` | Yes | up to 100 | Legacy `max_users: 100`. |
| `viewer` | Yes | up to 100 | Reads against the same seat pool. |
| All other roles | No | 0 | Messaging, groups, events, jobs, placements are not included. |

### 4.2 Alumni Connect

| Role | Allowed? | Billable? | Recommended count for 10,000 alumni | Notes |
|------|----------|-----------|--------------------------------------|-------|
| `institute_owner` | Yes | No | 1 | Can assign tenant_admin; transfer ownership. |
| `tenant_admin` | Yes | No | 1–2 | Head of alumni relations / IT manager. |
| `admin` | Yes | No | 3–5 | Content, events, comms, newsletter. |
| `moderator` | Yes | No | 5–10 | Volunteer alumni / chapter leaders for groups + message reports. |
| `staff` | Yes | No | 2–5 | Data entry, onboarding, support. |
| `faculty` | Yes | No | 0–5 | Faculty advisors for alumni-student chapters. |
| `alumni` | Yes | **Yes** | 10,000 | The paid seat base. |
| `mentor` | Yes | **Yes if external** | 0–1,000 | Alumni mentors count as `alumni` seats; external mentors need their own seat or a policy exception. |
| `student` | No / limited | — | 0 | Alumni Connect is alumni-only per V4. |
| `placement_officer` | No | — | 0 | Not in this package. |
| `employer` / `recruiter` | No | — | 0 | No employer functionality. |
| `viewer` | Yes | No | Unlimited | Donors, parents, auditors, read-only. |

**Admin/moderation ratio for 10,000 alumni:** 1 institute owner + 1–2 tenant admins + 3–5 admins + 5–10 moderators = **10–18 governance users for 10,000 members** (~1:550–1,000), which is aligned with Facebook/LinkedIn guidance and the 1:1,000 active-member moderator rule.

### 4.3 Placements (standalone)

| Role | Allowed? | Billable? | Recommended count | Notes |
|------|----------|-----------|-------------------|-------|
| `institute_owner` | Yes | No | 1 | Governance. |
| `tenant_admin` | Yes | No | 1–2 | Head of placement cell / IT. |
| `admin` | Yes | No | 2–3 | Content, employer onboarding, reports. |
| `placement_officer` | Yes | No | 2–3 | TPOs managing drives, companies, offers. |
| `faculty` | Yes | No | 5–10 | Department placement coordinators / mentors. |
| `moderator` | Yes | No | 2–3 | Moderate placement groups / employer messages. |
| `staff` | Yes | No | 1–2 | Data entry, scheduling. |
| `student` | Yes | **Yes** | 2,000–3,000 | Current students in the placement cohort. |
| `alumni` | Limited / add-on | **Yes** | 0 | Alumni Connect is needed for full alumni job-seeker access. If included, count as paid seats. |
| `employer` | Yes | No | Unlimited | Free guest accounts. |
| `recruiter` | Yes | No | Unlimited | Free guest accounts under an employer. |
| `mentor` | No | — | 0 | Not a placement feature; can be added via Complete Campus. |
| `viewer` | Yes | No | Unlimited | Parents, auditors. |

**TPO-to-candidate ratio:** 2–3 placement officers for 2,000–3,000 students is 1:1,000–1,500, tighter than the US average because Placements is meant to compress the manual workload.

### 4.4 Complete Campus

| Role | Allowed? | Billable? | Recommended count for 10,000 alumni + 2,000 students | Notes |
|------|----------|-----------|------------------------------------------------------|-------|
| `institute_owner` | Yes | No | 1 | Full governance. |
| `tenant_admin` | Yes | No | 2 | Split between alumni and placement operations. |
| `admin` | Yes | No | 5–8 | Content, events, employer onboarding, reports. |
| `placement_officer` | Yes | No | 2–3 | TPOs. |
| `moderator` | Yes | No | 8–12 | Cover both alumni groups and placement cohorts. |
| `staff` | Yes | No | 3–5 | Ops + support. |
| `faculty` | Yes | No | 10–20 | Department coordinators, mentors, career advisors. |
| `alumni` | Yes | **Yes** | 10,000 | Paid alumni seats. |
| `student` | Yes | **Yes** | 2,000–3,000 | Paid student seats. |
| `mentor` | Yes | **Yes if external** | 500–1,000 | Alumni mentors are already paid; external mentors need a policy. |
| `employer` | Yes | No | Unlimited | Free guests. |
| `recruiter` | Yes | No | Unlimited | Free guests. |
| `viewer` | Yes | No | Unlimited | Read-only. |

---

## 5. Permission boundaries per package

Current `can_access_feature()` checks `feature_permission_requirements` + `role_permissions`. The missing roles (`moderator`, `staff`, `faculty`, `mentor`, `recruiter`, `viewer`) must be added to `role_permissions`, and `feature_role_permissions` should be deprecated or aligned.

### 5.1 Proposed cross-package permission sets

| Role | Core permissions | Alumni Connect adds | Placements adds | Complete Campus = all |
|------|------------------|---------------------|-----------------|-----------------------|
| `institute_owner` | All governance + admin console | All alumni features + user management + ownership transfer | All placement features + reports | All of the above |
| `tenant_admin` | Admin console, manage settings | Manage content, events, groups, news, messaging, mentorship, jobs (view/referral), directory | Manage companies, drives, offers, outcome reports, full job lifecycle | All of the above |
| `admin` | Admin console (limited) | Same as tenant_admin but cannot assign tenant_admin/institute_owner | Manage placements, companies, jobs, reports | All of the above |
| `placement_officer` | — | — | Manage companies CRM, placement drives, view reports; post jobs; access groups/events/news | Same, plus can access alumni-only content when bundled |
| `moderator` | — | `tenant.content.moderate`, manage group posts/comments, review message reports, view directory | Moderate placement groups, employer messages, reported content | All of the above |
| `staff` | — | Create/manage events, news, content, groups; messaging; no user management | Same alumni-content tasks + support placement logistics | All of the above |
| `faculty` | — | View directory, groups, events, news; maybe create events | View placement drives, student progress, company info; mentor students | All of the above |
| `alumni` | Profile, directory (view), notifications | Messaging, groups, events, news, jobs (view/apply/refer), mentorship request | Jobs (view/apply) if Complete Campus; not in standalone Placements | All alumni + placement candidate features |
| `student` | Profile, directory (view), notifications | — (not in Alumni Connect) | View/apply jobs, view companies, groups, events, news | All features |
| `mentor` | Profile | Alumni features + `mentorship.manage` (own profile/slots/requests) + chat with mentees | — | All features |
| `employer` | Profile, company profile | — (not in Alumni Connect) | Manage company profile, post/manage jobs, view applications, message candidates | All features |
| `recruiter` | Profile | — | Post jobs, view applications, messaging under employer | All features |
| `viewer` | Profile (read-only), view limited directory | View directory, events, news, groups (read-only) | View jobs, companies, events, news (read-only) | All read-only |

### 5.2 Group-level roles

`public.group_members.role` currently stores `admin` / `member`. `is_group_moderator()` and RLS already support a `moderator` value. Recommendation:

- Add `moderator` to the UI/enum for `group_members`.
- Group **admin**: full group control (settings, members, admins, deletion).
- Group **moderator**: approve/remove posts, remove/ban members, pin posts, but cannot change group settings or add admins.
- Group **member**: post/comment as allowed.

For 10,000 alumni and 30–50 groups, each group should have 1 admin + 1–2 moderators. These group-level roles can be automatically granted to any tenant-level `admin`/`moderator`/`staff`/`faculty`/`alumni` chapter leader.

---

## 6. Implementation gaps to close

1. **Wire the 6 orphan tenant roles** (`moderator`, `staff`, `faculty`, `mentor`, `recruiter`, `viewer`) into `public.role_permissions`.
2. **Fix `feature_role_permissions` legacy strings**: it still references `super_admin`; canonical `role_catalog` uses `institute_owner`.
3. **Package-feature mapping**: `public.package_features` currently includes every feature for every package. Replace with V4 package-to-feature entitlements.
4. **Role-package scoping**: start enforcing `tenant_memberships.module_scope` or an equivalent `package_id` link so roles only see the modules their package entitles them to.
5. **Seat pools**: populate `public.tenant_seat_pools` with paid limits per package and update the billing/entitlement check to exclude free admin/staff/guest roles.
6. **Group `moderator` UI**: expose the existing `moderator` group role in the group-management UI.
7. **Add `recruiter` → employer delegation**: a `recruiter` should be a child of an `employer` with a `company_id` scope.

---

## 7. Risks & claim-safety notes

- **No production claims:** This is a recommendation; no code or DB changes have been made.
- **Permission counts are currently wrong in the DB:** `role_permissions` does not reflect the desired design. Any "how many" answer is a staffing proposal, not an enforcement limit, until the permission matrix is updated.
- **Alumni in Placements:** V4 says Placements is for students + employers + TPO. If you want 10,000 alumni to also use Placements, the buyer should purchase **Complete Campus** or a future "Alumni Jobs" add-on.
- **Mentor billing:** Decide explicitly whether a non-alumni mentor is a paid seat. The safest default is "mentors who are alumni are free (already counted); external mentors are paid or limited."
- **Moderator burnout:** 5–10 tenant-level moderators is the *operating* target, but group-level moderators (50–100 volunteers across chapters) will do most day-to-day moderation.

---

## 8. Final verdict

For a 10,000-alumni institution:

1. **Buy the package that matches the audience:**
   - **Alumni Connect** if the goal is alumni engagement only.
   - **Placements** if the goal is campus placement for current students/employers.
   - **Complete Campus** if the goal is the full 10,000 alumni + students + employers ecosystem.

2. **Staffing headcount target:**
   - **Alumni Connect:** ~10–18 non-billable governance users for 10,000 alumni.
   - **Placements:** ~8–12 non-billable governance users for ~2,000–3,000 candidates.
   - **Complete Campus:** ~20–35 non-billable governance users across both modules.

3. **Pricing must not punish administration:** Admin, staff, faculty, placement officers, moderators, viewers, employers, and recruiters should be **free/unlimited**. Only `alumni` and `student` (and external, non-alumni `mentor`) seats should be paid.

4. **Close the RBAC wiring before launch:** the 6 currently un-wired tenant roles and the `moderator` group role are the critical path.
