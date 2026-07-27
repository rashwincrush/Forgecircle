# Semantic Role Mapping — ForgeCircle SSOT Migration

**Date:** 2026-07-28  
**Status:** LOCKED

---

## 1. Mapping Rules

- Unknown or ambiguous role values must **not** default to a privileged role.
- Unknown values land in the migration exception queue and fail the release gate until manually adjudicated.
- Legacy global roles are split into either a canonical `platform_role`, a canonical `tenant_role`, a non-authority persona/profile label, or a retired role.

---

## 2. Canonical Platform Roles

| Platform Role | Authority Scope | Notes |
|---------------|-----------------|-------|
| `platform_owner` | Full platform | Cannot be self-assigned; explicit support session required for cross-tenant actions |
| `platform_admin` | Platform administration | Cannot bypass tenant boundaries without support session |
| `implementation_officer` | Onboarding/implementation | Limited operational scope |

**Live data count (active):**
- `platform_owner`: 11
- `platform_admin`: 11

---

## 3. Canonical Tenant Roles

| Tenant Role | Notes |
|-------------|-------|
| `viewer` | Read-only tenant observer |
| `student` | Standard member/student persona |
| `alumni` | Alumni member |
| `employer` | External employer/recruiter |
| `recruiter` | Recruitment-focused (merge into `employer` if no distinct permissions) |
| `mentor` | Mentorship provider |
| `faculty` | Faculty/staff member |
| `staff` | General staff |
| `moderator` | Content moderator |
| `placement_officer` | Placement/recruitment administration |
| `admin` | Tenant administrator |
| `tenant_admin` | Highest tenant authority |
| `super_admin` | **Retired as tenant role** — map to `tenant_admin` + `platform_admin` or `platform_owner` based on actual membership |
| `institute_owner` | **Retired as tenant role** — map to `tenant_admin` |

**Live data count (active):**
- `tenant_admin`: 11
- `admin`: 10
- `placement_officer`: 10
- `student`: 8
- `alumni`: 11
- `employer`: 18
- `viewer`: 18

**Total active tenant memberships:** 86  
**Total active platform memberships:** 22

---

## 4. Legacy Role Labels and Their Disposition

| Legacy Label | Disposition | Canonical Target |
|--------------|-------------|------------------|
| `super_admin` | Retired | `tenant_admin` (tenant scope) OR `platform_owner`/`platform_admin` (platform scope) — requires membership record review |
| `institute_owner` | Retired | `tenant_admin` |
| `admin` | Retain as `tenant_role` | `admin` |
| `placement_officer` | Retain as `tenant_role` | `placement_officer` |
| `viewer` | Retain as `tenant_role` | `viewer` |
| `student` | Retain as `tenant_role` | `student` |
| `alumni` | Retain as `tenant_role` | `alumni` |
| `employer` | Retain as `tenant_role` | `employer` |
| `recruiter` | Retain as `tenant_role` (review) | `recruiter` or `employer` |
| `mentor` | Retain as `tenant_role` | `mentor` |
| `faculty` | Retain as `tenant_role` | `faculty` |
| `staff` | Retain as `tenant_role` | `staff` |
| `moderator` | Retain as `tenant_role` | `moderator` |

---

## 5. Exception Queue

| Exception Type | Count | Handling |
|----------------|-------|----------|
| `tenant_memberships` with `tenant_role` not in role_catalog | 0 | Must be 0 before data migration |
| `platform_memberships` with `platform_role` not in role_catalog | 0 | Must be 0 before data migration |
| Profiles with `persona` not classifiable as non-authority | *TBD* | Manual review if > 0 |
| Multi-tenant users with conflicting default tenants | *TBD* | Manual review |

---

## 6. Persona / Non-Authority Profile Labels

`persona` may remain in `profiles` only for non-security UX/profile classification. It must not be evaluated for access control.

---

## 7. Approval

This mapping is locked. Any new role value must be added here and in `role_catalog` before it can be assigned in the target schema.
