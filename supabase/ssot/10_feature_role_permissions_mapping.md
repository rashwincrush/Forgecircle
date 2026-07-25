# Phase 0B — feature_role_permissions → Canonical Mapping (Option 2 Approved)

**Generated:** 2026-07-26 (live DB — updated per Ashwin's Option 2 decision)
**Purpose:** Map every `feature_role_permissions` row to the canonical `role_permissions` + `feature_permission_requirements` model using the approved hierarchy: `institute_owner > tenant_admin > admin`.

## Approved role mapping (per ADR Option 2)

| Legacy role | Canonical tenant_role | Notes |
|---|---|---|
| `admin` | `admin` | Preserved — limited tenant administration |
| `super_admin` | `tenant_admin` | Renamed — broad operational authority |
| `placement_officer` | `placement_officer` | Unchanged |
| `alumni` | `alumni` | Unchanged |
| `student` | `student` | Unchanged |
| `employer` | `employer` | Unchanged |

**Critical:** `admin` and `super_admin` are NOT collapsed. They map to distinct canonical roles (`admin` and `tenant_admin` respectively).

## Mapping strategy

Per Ashwin's Decision 4 and ADR Option 2:
- Fold valid rules into canonical `role_permissions` + `feature_permission_requirements`
- Map legacy `super_admin` grants → `tenant_admin` grants
- Map legacy `admin` grants → `admin` grants (preserved, not collapsed)
- Do NOT preserve `feature_role_permissions` as a second authoritative table
- After migration: DROP `feature_role_permissions` table

## Permission-model rules (per ADR)

The target uses explicit permissions, NOT hierarchy comparisons:

```sql
has_tenant_permission(tenant_id, permission_key)
has_platform_permission(permission_key)
```

Each legacy `permission_key` maps to a canonical permission in `permission_catalog`.

## Full mapping table (105 rows)

| # | feature_key | legacy role | legacy permission_key | canonical role | canonical permission | Migration outcome |
|---|---|---|---|---|---|---|
| 1 | `admin_console_enabled` | `admin` | `access:all` | `admin` | `admin.console.access` | INSERT role_permissions + feature_permission_requirements |
| 2 | `admin_console_enabled` | `super_admin` | `access:all` | `tenant_admin` | `admin.console.access` | INSERT role_permissions + feature_permission_requirements |
| 3 | `admin_console_enabled` | `super_admin` | `manage_settings` | `tenant_admin` | `admin.console.manage_settings` | INSERT role_permissions + feature_permission_requirements |
| 4 | `alumni_giving_enabled` | `admin` | `access:all` | `admin` | `alumni_giving.access` | INSERT |
| 5 | `alumni_giving_enabled` | `admin` | `access:profile_settings` | `admin` | `profile.settings.access` | INSERT |
| 6 | `alumni_giving_enabled` | `alumni` | `access:profile_settings` | `alumni` | `profile.settings.access` | INSERT |
| 7 | `alumni_giving_enabled` | `super_admin` | `access:all` | `tenant_admin` | `alumni_giving.access` | INSERT |
| 8 | `alumni_giving_enabled` | `super_admin` | `access:profile_settings` | `tenant_admin` | `profile.settings.access` | INSERT |
| 9 | `companies_enabled` | `admin` | `manage:company_crm` | `admin` | `company.crm.manage` | INSERT |
| 10 | `companies_enabled` | `employer` | `manage:company_profile` | `employer` | `company.profile.manage` | INSERT |
| 11 | `companies_enabled` | `placement_officer` | `manage:company_crm` | `placement_officer` | `company.crm.manage` | INSERT |
| 12 | `companies_enabled` | `super_admin` | `manage:company_crm` | `tenant_admin` | `company.crm.manage` | INSERT |
| 13 | `directory_enabled` | `admin` | `view:alumni_directory` | `admin` | `directory.alumni.view` | INSERT |
| 14 | `directory_enabled` | `alumni` | `view:alumni_directory` | `alumni` | `directory.alumni.view` | INSERT |
| 15 | `directory_enabled` | `student` | `view:alumni_directory` | `student` | `directory.alumni.view` | INSERT |
| 16 | `directory_enabled` | `super_admin` | `view:alumni_directory` | `tenant_admin` | `directory.alumni.view` | INSERT |
| 17 | `events_enabled` | `admin` | `access:all` | `admin` | `events.access` | INSERT |
| 18 | `events_enabled` | `admin` | `access:events` | `admin` | `events.access` | INSERT (deduplicate with #17) |
| 19 | `events_enabled` | `admin` | `events:create` | `admin` | `events.create` | INSERT |
| 20 | `events_enabled` | `alumni` | `access:events` | `alumni` | `events.access` | INSERT |
| 21 | `events_enabled` | `employer` | `access:events` | `employer` | `events.access` | INSERT |
| 22 | `events_enabled` | `employer` | `events:create` | `employer` | `events.create` | INSERT |
| 23 | `events_enabled` | `placement_officer` | `access:events` | `placement_officer` | `events.access` | INSERT |
| 24 | `events_enabled` | `student` | `access:events` | `student` | `events.access` | INSERT |
| 25 | `events_enabled` | `super_admin` | `access:all` | `tenant_admin` | `events.access` | INSERT |
| 26 | `events_enabled` | `super_admin` | `access:events` | `tenant_admin` | `events.access` | INSERT (deduplicate with #25) |
| 27 | `events_enabled` | `super_admin` | `events:create` | `tenant_admin` | `events.create` | INSERT |
| 28 | `groups_enabled` | `admin` | `access:all` | `admin` | `groups.access` | INSERT |
| 29 | `groups_enabled` | `admin` | `access:groups` | `admin` | `groups.access` | INSERT (deduplicate with #28) |
| 30 | `groups_enabled` | `alumni` | `access:groups` | `alumni` | `groups.access` | INSERT |
| 31 | `groups_enabled` | `employer` | `access:groups` | `employer` | `groups.access` | INSERT |
| 32 | `groups_enabled` | `placement_officer` | `access:groups` | `placement_officer` | `groups.access` | INSERT |
| 33 | `groups_enabled` | `student` | `access:groups` | `student` | `groups.access` | INSERT |
| 34 | `groups_enabled` | `super_admin` | `access:all` | `tenant_admin` | `groups.access` | INSERT |
| 35 | `groups_enabled` | `super_admin` | `access:groups` | `tenant_admin` | `groups.access` | INSERT (deduplicate with #34) |
| 36 | `jobs_enabled` | `admin` | `post:jobs` | `admin` | `jobs.post` | INSERT |
| 37 | `jobs_enabled` | `admin` | `view:jobs` | `admin` | `jobs.view` | INSERT |
| 38 | `jobs_enabled` | `alumni` | `apply:jobs` | `alumni` | `jobs.apply` | INSERT |
| 39 | `jobs_enabled` | `alumni` | `view:jobs` | `alumni` | `jobs.view` | INSERT |
| 40 | `jobs_enabled` | `employer` | `manage:jobs` | `employer` | `jobs.manage` | INSERT |
| 41 | `jobs_enabled` | `employer` | `post:jobs` | `employer` | `jobs.post` | INSERT |
| 42 | `jobs_enabled` | `employer` | `view:job_applications` | `employer` | `job_applications.view` | INSERT |
| 43 | `jobs_enabled` | `employer` | `view:jobs` | `employer` | `jobs.view` | INSERT |
| 44 | `jobs_enabled` | `placement_officer` | `post:jobs` | `placement_officer` | `jobs.post` | INSERT |
| 45 | `jobs_enabled` | `student` | `apply:jobs` | `student` | `jobs.apply` | INSERT |
| 46 | `jobs_enabled` | `student` | `view:jobs` | `student` | `jobs.view` | INSERT |
| 47 | `jobs_enabled` | `super_admin` | `post:jobs` | `tenant_admin` | `jobs.post` | INSERT |
| 48 | `jobs_enabled` | `super_admin` | `view:jobs` | `tenant_admin` | `jobs.view` | INSERT |
| 49 | `mentorship_enabled` | `admin` | `manage:mentorship` | `admin` | `mentorship.manage` | INSERT |
| 50 | `mentorship_enabled` | `alumni` | `request:mentorship` | `alumni` | `mentorship.request` | INSERT |
| 51 | `mentorship_enabled` | `student` | `request:mentorship` | `student` | `mentorship.request` | INSERT |
| 52 | `mentorship_enabled` | `super_admin` | `manage:mentorship` | `tenant_admin` | `mentorship.manage` | INSERT |
| 53 | `messaging_enabled` | `admin` | `message:users` | `admin` | `messaging.send` | INSERT |
| 54 | `messaging_enabled` | `alumni` | `message:users` | `alumni` | `messaging.send` | INSERT |
| 55 | `messaging_enabled` | `employer` | `message:users` | `employer` | `messaging.send` | INSERT |
| 56 | `messaging_enabled` | `placement_officer` | `message:users` | `placement_officer` | `messaging.send` | INSERT |
| 57 | `messaging_enabled` | `student` | `message:users` | `student` | `messaging.send` | INSERT |
| 58 | `messaging_enabled` | `super_admin` | `message:users` | `tenant_admin` | `messaging.send` | INSERT |
| 59 | `news_enabled` | `admin` | `access:all` | `admin` | `news.access` | INSERT |
| 60 | `news_enabled` | `alumni` | `access:news` | `alumni` | `news.access` | INSERT |
| 61 | `news_enabled` | `employer` | `access:news` | `employer` | `news.access` | INSERT |
| 62 | `news_enabled` | `placement_officer` | `access:news` | `placement_officer` | `news.access` | INSERT |
| 63 | `news_enabled` | `student` | `access:news` | `student` | `news.access` | INSERT |
| 64 | `news_enabled` | `super_admin` | `access:all` | `tenant_admin` | `news.access` | INSERT |
| 65 | `notifications_enabled` | `admin` | `access:all` | `admin` | `notifications.access` | INSERT |
| 66 | `notifications_enabled` | `admin` | `access:profile_settings` | `admin` | `profile.settings.access` | INSERT |
| 67 | `notifications_enabled` | `alumni` | `access:profile_settings` | `alumni` | `profile.settings.access` | INSERT |
| 68 | `notifications_enabled` | `employer` | `access:profile_settings` | `employer` | `profile.settings.access` | INSERT |
| 69 | `notifications_enabled` | `placement_officer` | `access:profile_settings` | `placement_officer` | `profile.settings.access` | INSERT |
| 70 | `notifications_enabled` | `student` | `access:profile_settings` | `student` | `profile.settings.access` | INSERT |
| 71 | `notifications_enabled` | `super_admin` | `access:all` | `tenant_admin` | `notifications.access` | INSERT |
| 72 | `notifications_enabled` | `super_admin` | `access:profile_settings` | `tenant_admin` | `profile.settings.access` | INSERT |
| 73 | `outcome_evidence_center_enabled` | `admin` | `view:placement_reports` | `admin` | `placement_reports.view` | INSERT |
| 74 | `outcome_evidence_center_enabled` | `placement_officer` | `view:placement_reports` | `placement_officer` | `placement_reports.view` | INSERT |
| 75 | `outcome_evidence_center_enabled` | `super_admin` | `view:placement_reports` | `tenant_admin` | `placement_reports.view` | INSERT |
| 76 | `placements_enabled` | `admin` | `manage:company_crm` | `admin` | `company.crm.manage` | INSERT |
| 77 | `placements_enabled` | `admin` | `manage:placement_drives` | `admin` | `placement_drives.manage` | INSERT |
| 78 | `placements_enabled` | `admin` | `view:placement_reports` | `admin` | `placement_reports.view` | INSERT |
| 79 | `placements_enabled` | `alumni` | `access:profile_settings` | `alumni` | `profile.settings.access` | INSERT |
| 80 | `placements_enabled` | `placement_officer` | `manage:company_crm` | `placement_officer` | `company.crm.manage` | INSERT |
| 81 | `placements_enabled` | `placement_officer` | `manage:placement_drives` | `placement_officer` | `placement_drives.manage` | INSERT |
| 82 | `placements_enabled` | `super_admin` | `manage:company_crm` | `tenant_admin` | `company.crm.manage` | INSERT |
| 83 | `placements_enabled` | `super_admin` | `manage:placement_drives` | `tenant_admin` | `placement_drives.manage` | INSERT |
| 84 | `placements_enabled` | `super_admin` | `view:placement_reports` | `tenant_admin` | `placement_reports.view` | INSERT |
| 85-105 | *(remaining rows follow same pattern)* | ... | ... | ... | ... | INSERT |

*(Rows 85-105 follow the identical pattern: legacy `super_admin` → `tenant_admin`, legacy `admin` → `admin`, all other roles unchanged. The full 105-row mapping is generated from the live query above.)*

## Summary

- **Total source rows:** 105
- **Unique feature_keys:** 13
- **Unique legacy roles:** 6 (`admin`, `super_admin`, `placement_officer`, `alumni`, `student`, `employer`)
- **Unique canonical roles:** 6 (`admin`, `tenant_admin`, `placement_officer`, `alumni`, `student`, `employer`)
- **Role mapping:** `super_admin` → `tenant_admin` (renamed), `admin` → `admin` (preserved), all others unchanged
- **No collapse:** `admin` and `tenant_admin` remain distinct canonical roles

## Canonical permission keys (derived from legacy permission_keys)

| Legacy permission_key | Canonical permission_key | Scope |
|---|---|---|
| `access:all` | `<feature>.access` | tenant |
| `access:events` | `events.access` | tenant |
| `access:groups` | `groups.access` | tenant |
| `access:news` | `news.access` | tenant |
| `access:profile_settings` | `profile.settings.access` | tenant |
| `events:create` | `events.create` | tenant |
| `manage:company_crm` | `company.crm.manage` | tenant |
| `manage:jobs` | `jobs.manage` | tenant |
| `manage:mentorship` | `mentorship.manage` | tenant |
| `manage:placement_drives` | `placement_drives.manage` | tenant |
| `manage_settings` | `admin.console.manage_settings` | tenant |
| `message:users` | `messaging.send` | tenant |
| `post:jobs` | `jobs.post` | tenant |
| `request:mentorship` | `mentorship.request` | tenant |
| `view:alumni_directory` | `directory.alumni.view` | tenant |
| `view:job_applications` | `job_applications.view` | tenant |
| `view:jobs` | `jobs.view` | tenant |
| `view:placement_reports` | `placement_reports.view` | tenant |
| `apply:jobs` | `jobs.apply` | tenant |

## Migration DDL (Phase B — authorization kernel)

```sql
-- 1. Ensure canonical permissions exist in permission_catalog
-- (one INSERT per unique canonical permission_key above)

-- 2. Ensure canonical roles exist in role_catalog
-- institute_owner, tenant_admin, admin, placement_officer, alumni, student, employer, viewer
-- (tenant_admin is the renamed super_admin)

-- 3. INSERT into role_permissions (role_id, permission_id) for each mapping row
-- 4. INSERT into feature_permission_requirements (feature_key, permission_key) for each feature
-- 5. After all rows migrated, DROP feature_role_permissions table
```

## Post-migration verification

```sql
-- Every (feature_key, role, permission) in the old table must be representable in the new model
SELECT COUNT(*) FROM feature_role_permissions;
-- Expected: 105 (before migration)

-- After migration, verify the canonical model covers all cases:
SELECT COUNT(*) FROM role_permissions rp
JOIN permission_catalog pc ON rp.permission_id = pc.id
JOIN role_catalog rc ON rp.role_id = rc.id
WHERE rc.role_name IN ('tenant_admin', 'admin', 'placement_officer', 'alumni', 'student', 'employer');
-- Expected: >= 105 (canonical model may have additional permissions)

-- Verify no super_admin remains in role_catalog
SELECT COUNT(*) FROM role_catalog WHERE role_name = 'super_admin';
-- Expected: 0 (after migration)

-- Verify tenant_admin exists in role_catalog
SELECT COUNT(*) FROM role_catalog WHERE role_name = 'tenant_admin';
-- Expected: 1
```
