# Phase 0.4 — Legacy-to-Canonical Role Mapping Matrix & Forge/V2 Gap Analysis

*Source: subagent analysis of canonical role/permission model and V2 design documents, generated 2026-07-26*

## Executive Summary: Critical Decision Items for Ashwin

1. **Platform Role Expansion:** V2 defines 6 platform roles (`platform_owner`, `platform_admin`, `implementation_admin`, `support_admin`, `billing_admin`, `auditor`) but current forge only has 3 (`platform_owner`, `platform_admin`, `implementation_officer`). Need to decide whether to add `support_admin`, `billing_admin`, `auditor`.

2. **Tenant Role Naming Conflict:** V2 uses `tenant_owner` while current forge uses `institute_owner`. V2 uses `member` while current forge uses `viewer`. Need to decide canonical naming.

3. **Missing V2 Tenant Roles in Forge:** V2 defines `placement_admin`, `alumni_admin`, `content_moderator` which are NOT in current forge. Current forge has `admin`, `moderator`, `staff`, `faculty`, `recruiter` which are NOT in V2. Need to reconcile these sets.

4. **Legacy `super_admin` Dual-Hat Decision:** Current rehearsal script maps `super_admin` to both `tenant_admin` AND `platform_admin`. V2 seed data shows `tenant_owner` as the top tenant role. Need to decide whether current `super_admin` users should become `platform_admin` only, `tenant_admin` only, or dual-hatted.

5. **`placement_admin` vs `placement_officer`:** V2 distinguishes these (admin leads, officer operates). Current forge only has `placement_officer`. Code references `placement_admin` in multiple places. Need to decide whether to add `placement_admin` to forge enum.

## 1. Canonical Roles Defined in Current Forge Build

### Platform Roles (`forge.platform_role_enum`)

| Role | Priority | Description |
|------|----------|-------------|
| platform_owner | 100 | Full platform control including roleplay swap |
| platform_admin | 90 | Platform management except roleplay swap |
| implementation_officer | 80 | Tenant onboarding and support access |

### Tenant Roles (`forge.tenant_role_enum`)

| Role | Priority | Description |
|------|----------|-------------|
| institute_owner | 70 | Full tenant ownership including transfer |
| tenant_admin | 60 | Tenant administration (replaces super_admin) |
| admin | 50 | Standard tenant admin with content + member management |
| moderator | 40 | Content moderation only |
| staff | 35 | Institute staff with limited admin |
| placement_officer | 30 | Manage placement drives and reports |
| faculty | 25 | Faculty member |
| employer | 20 | Company representative who posts jobs |
| recruiter | 15 | External recruiter |
| mentor | 10 | Alumni mentor |
| alumni | 5 | Alumni member |
| student | 5 | Current student |
| viewer | 1 | Read-only access |

## 2. V2 Design Roles (from ALL_BLUEPRINTS.md)

### Platform Roles (V2 `platform_role_enum`)

| Role | Scope |
|------|-------|
| platform_owner | Ashwin/founder-level authority; final approval for destructive institute actions |
| platform_admin | Operates platform; cannot retire/delete tenant without platform owner approval |
| implementation_admin | Configures onboarding/discovery; cannot create/delete tenants independently |
| support_admin | Time-bound support access only |
| billing_admin | Billing/package operations |
| auditor | Read-only audit/compliance view |

### Tenant Roles (V2 `tenant_role_enum`)

| Role | Scope |
|------|-------|
| tenant_owner | Top college stakeholder; owns the institute tenant |
| tenant_admin | College-side admin |
| placement_admin | Placement module lead |
| placement_officer | Placement operations |
| alumni_admin | Alumni/community operations |
| content_moderator | Content moderation inside tenant |
| employer | Employer/recruiter access |
| mentor | Mentorship access |
| alumni | Alumni user |
| student | Student user |
| member | Basic tenant member |

## 3. Legacy Role Mapping Matrix

### Legacy `profiles.role` Values (from `main_schema.sql` `app_role_enum`)

| Legacy Role | Source | Canonical Forge Tenant Role | Canonical Forge Platform Role | Persona/Profile Label | Disposition | Notes |
|-------------|--------|----------------------------|------------------------------|----------------------|-------------|-------|
| alumni | profiles.role / app_role_enum | alumni | NULL | Alumni | MAPPED | Direct 1:1 mapping |
| student | profiles.role / app_role_enum | student | NULL | Student | MAPPED | Direct 1:1 mapping |
| employer | profiles.role / app_role_enum | employer | NULL | Employer | MAPPED | Direct 1:1 mapping |
| admin | profiles.role / app_role_enum | admin | NULL | Admin | MAPPED | Direct 1:1 mapping |
| placement_officer | profiles.role / app_role_enum | placement_officer | NULL | Placement Officer | MAPPED | Direct 1:1 mapping |
| super_admin | profiles.role / app_role_enum | tenant_admin | platform_admin | Super Admin | **AMBIGUOUS** | Rehearsal script maps to both. V2 shows this should be tenant_admin under tenant_owner. Need Ashwin decision on dual-hat vs split. |
| _deprecated_mentor | app_role_enum | mentor | NULL | Mentor | RETIRE | Deprecated marker, not assignable. Map to canonical `mentor` for data migration. |
| member | tenant_memberships.role (text) | viewer | NULL | Member | MAPPED | Rehearsal maps member → viewer. V2 uses `member` as canonical. Need naming decision. |

### Additional Legacy Roles Found in Code

| Legacy Role | Source | Canonical Forge Tenant Role | Canonical Forge Platform Role | Persona/Profile Label | Disposition | Notes |
|-------------|--------|----------------------------|------------------------------|----------------------|-------------|-------|
| placement_admin | Code references (`fc_is_placement_admin`, import-processor) | **NOT IN FORGE ENUM** | NULL | Placement Admin | **AMBIGUOUS** | Exists in V2 enum but not current forge. Used in multiple code paths. Need Ashwin decision to add to forge enum or map to placement_officer. |
| alumni_admin | V2 enum only | **NOT IN FORGE ENUM** | NULL | Alumni Admin | **AMBIGUOUS** | V2 defines this role. Current forge uses `moderator` for content moderation. Need decision. |
| content_moderator | V2 enum only | **NOT IN FORGE ENUM** | NULL | Content Moderator | **AMBIGUOUS** | V2 defines this role. Current forge uses `moderator`. Need decision. |
| support_admin | V2 enum only | NULL | **NOT IN FORGE ENUM** | Support Admin | **AMBIGUOUS** | V2 defines for time-bound support access. Current forge uses `implementation_officer`. Need decision. |
| billing_admin | V2 enum only | NULL | **NOT IN FORGE ENUM** | Billing Admin | **AMBIGUOUS** | V2 defines for billing/package operations. Not in current forge. Need decision. |
| auditor | V2 enum only | NULL | **NOT IN FORGE ENUM** | Auditor | **AMBIGUOUS** | V2 defines for read-only audit/compliance. Not in current forge. Need decision. |
| implementation_admin | V2 enum | NULL | **NOT IN FORGE ENUM** (forge has implementation_officer) | Implementation Admin | **AMBIGUOUS** | Naming difference: V2 uses `implementation_admin`, forge uses `implementation_officer`. Need canonical naming decision. |
| tenant_owner | V2 enum | **NOT IN FORGE ENUM** (forge has institute_owner) | NULL | Tenant Owner | **AMBIGUOUS** | Naming difference: V2 uses `tenant_owner`, forge uses `institute_owner`. Need canonical naming decision. |
| faculty | forge enum only | faculty | NULL | Faculty | CANONICAL | In forge but not in V2. Need decision to keep or retire. |
| staff | forge enum only | staff | NULL | Staff | CANONICAL | In forge but not in V2. Need decision to keep or retire. |
| recruiter | forge enum only | recruiter | NULL | Recruiter | CANONICAL | In forge but not in V2. V2 seed data shows recruiter is "currently UI-only (rejected by add_company_team_member)". Need decision to enable or retire. |

## 4. Permission/Feature Summary

### Platform-Level Permissions (11 total)
From `000_catalog_seed.sql`:

| Permission | Description |
|------------|-------------|
| platform.tenants.manage | Create, suspend, terminate tenants |
| platform.users.invite | Invite users to platform |
| platform.entitlements.manage | Manage tenant packages and entitlements |
| platform.packages.manage | Create and modify package definitions |
| platform.email.send | Send platform-level emails |
| platform.email.send_templated | Send templated emails via SMTP |
| platform.smtp.configure | Configure SMTP settings |
| platform.storage.backup | Manage storage backups |
| platform.security.alert | Receive and manage security alerts |
| platform.support.access | Access support tickets and sessions |
| platform.roleplay.swap | Impersonate users for debugging |

### Tenant-Level Permissions (28 total)
From `000_catalog_seed.sql`:

| Permission | Description |
|------------|-------------|
| admin.console.access | Access tenant admin console |
| admin.console.manage_settings | Manage tenant admin console settings |
| alumni_giving.access | Access alumni giving features |
| company.crm.manage | Manage company CRM records |
| company.profile.manage | Manage company profile |
| directory.alumni.view | View alumni directory |
| events.access | Access events module |
| events.create | Create events |
| groups.access | Access groups module |
| job_applications.view | View job applications |
| jobs.apply | Apply for jobs |
| jobs.manage | Manage all jobs in tenant |
| jobs.post | Post new jobs |
| jobs.view | View jobs |
| mentorship.manage | Manage mentorship programs |
| mentorship.request | Request a mentor |
| messaging.send | Send messages |
| news.access | Access news module |
| notifications.access | Access notifications |
| placement_drives.manage | Manage placement drives |
| placement_reports.view | View placement reports |
| profile.settings.access | Access profile settings |
| tenant.content.moderate | Moderate tenant content |
| tenant.members.assign_admin | Assign admin role to members |
| tenant.members.assign_tenant_admin | Assign tenant_admin role |
| tenant.members.manage | Manage tenant memberships |
| tenant.owner.assign | Assign tenant owner |
| tenant.owner.transfer | Transfer tenant ownership |
| tenant.placement.manage | Manage tenant placement settings |
| tenant.settings.manage | Manage tenant settings |

## 5. Gap Analysis: V2 vs Current Forge Build

### Module 001: Identity & Admin
| Status | Notes |
|--------|-------|
| **PRESENT** | All tables migrated from V2 to forge with schema qualification (`public.` → `forge.`) |
| Tables: `profile_field_templates`, `departments`, `profile_approval_workflow` | All present in `forge/001_module_identity_admin.sql` |

### Module 002: Alumni Directory
| Status | Notes |
|--------|-------|
| **PRESENT** | All tables migrated from V2 to forge with schema qualification |
| Tables: `education_history`, `profile_degrees`, `user_resumes`, `profile_achievements`, `social_links` | All present in `forge/002_module_alumni_directory.sql` |

### Module 003: Groups & Community
| Status | Notes |
|--------|-------|
| **PRESENT** | All tables migrated from V2 to forge with schema qualification |
| Tables: `group_posts`, `group_comments`, `group_polls`, `group_poll_options`, `group_poll_votes`, `group_post_reactions`, `group_resources`, `group_documents`, `group_invitations`, `group_memberships`, `networking_groups`, `networking_group_members` | All present in `forge/003_module_groups_community.sql` |
| **MINOR DIFFERENCE** | V2 has `visibility` column on `networking_groups` with check constraint. Forge version removes visibility column (simplified). |

### Module 004: Events
| Status | Notes |
|--------|-------|
| **PRESENT** | All tables migrated from V2 to forge with schema qualification |
| Tables: `event_attendees`, `event_feedback`, `event_payment_records`, `event_payment_settings` | All present in `forge/004_module_events.sql` |

### Module 005: Jobs & Placements
| Status | Notes |
|--------|-------|
| **PRESENT** | All tables migrated from V2 to forge with schema qualification |
| Tables: `companies`, `placement_drives`, `employer_pipeline_stages`, `placement_eligibility_rules`, `student_placement_profiles`, `company_team_members`, `job_applications`, `job_bookmarks`, `job_alerts`, `job_alert_matches` | All present in `forge/005_module_jobs_placements.sql` |
| **CODE CHANGE** | V2 uses hardcoded role check `tm.role in ('tenant_owner', 'tenant_admin', 'placement_admin', 'placement_officer')`. Forge version replaces with canonical permission check `has_tenant_permission(p_tenant_id, 'tenant.placement.manage')`. |

### Missing Platform Roles (V2 → Forge Gap)
| V2 Role | Forge Status | Impact |
|---------|--------------|--------|
| support_admin | **MISSING** | No dedicated time-bound support access role in forge |
| billing_admin | **MISSING** | No dedicated billing/package operations role in forge |
| auditor | **MISSING** | No read-only audit/compliance role in forge |
| implementation_admin | **NAMING DIFFERENCE** | Forge has `implementation_officer` instead |

### Missing Tenant Roles (V2 → Forge Gap)
| V2 Role | Forge Status | Impact |
|---------|--------------|--------|
| placement_admin | **MISSING** | V2 distinguishes placement_admin (lead) from placement_officer (operations). Forge only has placement_officer. Code references placement_admin in multiple places. |
| alumni_admin | **MISSING** | V2 has dedicated alumni/community operations role. Forge uses generic `moderator`. |
| content_moderator | **MISSING** | V2 has dedicated content moderation role. Forge uses generic `moderator`. |
| tenant_owner | **NAMING DIFFERENCE** | Forge uses `institute_owner` instead |
| member | **NAMING DIFFERENCE** | Forge uses `viewer` instead |

### Extra Tenant Roles (Forge → V2 Gap)
| Forge Role | V2 Status | Impact |
|------------|-----------|--------|
| institute_owner | **NAMING DIFFERENCE** | V2 uses `tenant_owner` |
| admin | **MISSING IN V2** | Forge has both `tenant_admin` and `admin`. V2 only has `tenant_admin`. Need to decide if `admin` is a sub-role or should be retired. |
| moderator | **MISSING IN V2** | Forge has generic `moderator`. V2 has specific `content_moderator` and `alumni_admin`. |
| staff | **MISSING IN V2** | Forge has `staff` for institute staff with limited admin. V2 does not define this. |
| faculty | **MISSING IN V2** | Forge has `faculty` role. V2 does not define this. |
| recruiter | **MISSING IN V2** | Forge has `recruiter` role. V2 mentions it as "currently UI-only (rejected by add_company_team_member)". |
| viewer | **NAMING DIFFERENCE** | V2 uses `member` instead |

## 6. Discrepancies Between V2 Design and Current Forge

### Schema Qualification
- **V2:** Uses `public.` schema
- **Forge:** Uses `forge.` schema (hardened isolation)

### Authorization Helper Changes
- **V2:** Uses hardcoded role checks like `is_tenant_admin()`, `is_platform_admin()`, `is_platform_owner()`
- **Forge:** Replaced with permission catalog lookups: `has_tenant_permission()`, `has_platform_permission()`

### RLS Policy Pattern
- **V2:** Some policies may have incomplete USING/WITH CHECK pairs (P16 incident risk)
- **Forge:** Every FOR ALL policy explicitly has BOTH USING and WITH CHECK clauses

### search_path Hardening
- **V2:** Uses `search_path = public, pg_temp`
- **Forge:** Uses `search_path = forge, pg_temp` on all SECURITY DEFINER functions

### Role Enum Differences
See detailed gap analysis above. The current forge build has 13 tenant roles vs V2's 11, with significant naming and scope differences.

### Table Structure Differences
- **`networking_groups.visibility`:** V2 has visibility column with check constraint. Forge version removes this column (simplified model).
- **jobs table extension:** Both V2 and forge extend the core jobs table with placement fields, but forge uses canonical permission checks instead of hardcoded role arrays.

## 7. Recommendations for Ashwin Decision

### Priority 1: Role Enum Reconciliation
1. Decide canonical naming: `institute_owner` vs `tenant_owner`, `viewer` vs `member`
2. Decide whether to add V2 platform roles: `support_admin`, `billing_admin`, `auditor`
3. Decide whether to add V2 tenant roles: `placement_admin`, `alumni_admin`, `content_moderator`
4. Decide whether to keep forge-specific roles: `admin`, `staff`, `faculty`, `recruiter`
5. Resolve `implementation_admin` vs `implementation_officer` naming

### Priority 2: Legacy super_admin Dual-Hat Resolution
The current rehearsal script maps `super_admin` to both `tenant_admin` and `platform_admin`. This creates dual-hatted users. Options:
- **Option A:** Keep dual-hat for existing super_admin users (platform_admin + tenant_admin)
- **Option B:** Split based on actual function (some become platform_admin only, some become tenant_admin only)
- **Option C:** Reassign to new canonical roles (platform_admin + institute_owner for institution founders)

### Priority 3: placement_admin vs placement_officer
Code references `placement_admin` in multiple places (`fc_is_placement_admin`, import-processor, V2 migration stubs). Current forge only has `placement_officer`. Need to:
- Add `placement_admin` to `forge.tenant_role_enum`, OR
- Map all `placement_admin` references to `placement_officer`, OR
- Clarify that `placement_officer` is the canonical role and `placement_admin` was a V2 design that was superseded

### Priority 4: Module Role Scope Alignment
V2 defines module-specific admin roles (`placement_admin`, `alumni_admin`, `content_moderator`) while forge uses generic roles (`admin`, `moderator`). Need to decide:
- Keep generic roles and use permissions for module access (current forge approach), OR
- Adopt module-specific admin roles (V2 approach)

### Priority 5: Permission Catalog Alignment
The current permission catalog (28 tenant permissions) aligns well with V2 domain modules. No major gaps identified. However, if new roles are added (e.g., `billing_admin`, `auditor`), corresponding permissions may need to be added.
