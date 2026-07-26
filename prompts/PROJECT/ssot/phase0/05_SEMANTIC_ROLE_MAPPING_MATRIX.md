# Semantic Role Mapping Matrix — Phase 0

## Goal

Map every current/legacy role label to exactly one of:

- a canonical `platform_memberships.platform_role`,
- a canonical `tenant_memberships.tenant_role`,
- a non-authority `persona` / profile classification,
- a role to be retired,
- or an exception queue entry requiring manual adjudication.

No unknown role may silently default to a privileged role.

## Canonical Target Roles

### Platform roles (`forge.platform_role_enum`)

- `platform_owner`
- `platform_admin`
- `implementation_officer`

### Tenant roles (`forge.tenant_role_enum`)

- `institute_owner`
- `tenant_admin`
- `admin`
- `moderator`
- `staff`
- `placement_officer`
- `faculty`
- `student`
- `alumni`
- `employer`
- `recruiter`
- `mentor`
- `viewer`

## Live Legacy Role Inventory

| source table | legacy value | count | proposed target | note |
|--------------|--------------|-------|-----------------|------|
| public.profiles.role | admin | 6 | tenant_role: admin | keep as tenant admin authority |
| public.profiles.role | alumni | 14 | tenant_role: alumni | keep |
| public.profiles.role | employer | 1 | tenant_role: employer | keep |
| public.profiles.role | placement_officer | 3 | tenant_role: placement_officer | keep |
| public.profiles.role | student | 4 | tenant_role: student | keep |
| public.profiles.role | super_admin | 2 | **exception_queue** | ambiguous: platform or tenant owner? |
| public.tenant_memberships.role | admin | 4 | tenant_role: admin | keep |
| public.tenant_memberships.role | alumni | 13 | tenant_role: alumni | keep |
| public.tenant_memberships.role | employer | 1 | tenant_role: employer | keep |
| public.tenant_memberships.role | placement_officer | 2 | tenant_role: placement_officer | keep |
| public.tenant_memberships.role | student | 3 | tenant_role: student | keep |
| public.tenant_memberships.role | super_admin | 2 | **exception_queue** | ambiguous: platform or tenant owner? |

## Additional Legacy Role Labels Found in Code

These values appear in `apps/web/src/utils/roles.js` and other frontend code but were not observed in the live local DB:

| legacy value | proposed target | note |
|--------------|-----------------|------|
| viewer | tenant_role: viewer | register / join flow |
| recruiter | tenant_role: recruiter | register / invite flow |
| mentor | tenant_role: mentor | register / invite flow |
| faculty | tenant_role: faculty | register / invite flow |
| staff | tenant_role: staff | register / invite flow |
| moderator | tenant_role: moderator | register / invite flow |
| institute_owner | tenant_role: institute_owner | tenant owner / founder flow |
| super_admin | **exception_queue** | must be adjudicated per user |
| platform_owner | platform_role: platform_owner | target schema platform role |
| platform_admin | platform_role: platform_admin | target schema platform role |
| implementation_officer | platform_role: implementation_officer | target schema platform role |

## Exception Queue

| legacy value | exception reason | proposed options | adjudication owner |
|--------------|------------------|------------------|--------------------|
| super_admin | Legacy value mixed platform and tenant authority; cannot default to most powerful role | `platform_role:platform_owner`, `platform_role:platform_admin`, `tenant_role:institute_owner` | Ashwin / security council |

## Migration Rule

1. For each `public.profiles` row with `role` mapped to a tenant role, upsert `forge.tenant_memberships` for the profile's default tenant with `tenant_role = mapped value`.
2. For each `public.tenant_memberships` row, transform `role` to `forge.tenant_memberships.tenant_role` using this matrix; unknown values go to the exception queue.
3. For adjudicated `super_admin` rows, create either a `forge.platform_memberships` row or a `forge.tenant_memberships` row with `tenant_role = institute_owner`, based on the approved decision.
4. `profiles.role` is not migrated as a column; it is retired and removed in the target schema.

## Verification

- After migration, `SELECT count(*) FROM forge.profiles WHERE role IS NOT NULL` must be 0.
- `SELECT count(*) FROM forge.tenant_memberships WHERE tenant_role IS NULL OR tenant_role NOT IN (SELECT unnest(enum_range(NULL::forge.tenant_role_enum)))` must be 0.
- Exception queue rows must be 0 or explicitly approved with sign-off.
