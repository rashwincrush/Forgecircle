# Part 2: Permission Truth Source — Complete Role → Permission Mapping

**Source:** `supabase/seed.sql` + `supabase/migrations/*.sql`
**Schema:** `public` (V2 canonical)

---

## The 13 Canonical Roles (from `role_catalog`)

### Platform Roles (6)

| Role | Priority | Description |
|------|----------|-------------|
| `platform_owner` | 100 | Full platform control including roleplay swap |
| `platform_admin` | 90 | Platform management except roleplay swap |
| `customer_success_manager` | 85 | Proactive tenant health, renewal management, engagement analysis |
| `account_manager` | 84 | Commercial relationships — renewals, expansion, upsell |
| `implementation_officer` | 80 | Tenant onboarding and support access |
| `platform_support` | 75 | Support tickets and tenant view-as |

### Tenant Roles (7 active + 6 deprecated)

| Role | Priority | Description | Status |
|------|----------|-------------|--------|
| `institute_owner` | 70 | Full tenant ownership including transfer | Active |
| `tenant_admin` | 60 | Institute administration | Active |
| `admin` | 50 | Program-level admin with content and member management | Active |
| `placement_officer` | 30 | Manage placement drives and reports | Active |
| `employer` | 20 | Company representative who posts jobs | Active |
| `alumni` | 5 | Alumni member | Active |
| `student` | 5 | Current student | Active |
| `moderator` | 40 | Content moderation only | **Deprecated (0 perms)** |
| `staff` | 35 | Institute staff with limited admin | **Deprecated (0 perms)** |
| `faculty` | 25 | Faculty member | **Deprecated (0 perms)** |
| `recruiter` | 15 | External recruiter | **Deprecated (0 perms)** |
| `mentor` | 10 | Alumni mentor | **Deprecated (0 perms)** |
| `viewer` | 1 | Read-only access | **Deprecated (0 perms)** |

---

## The 40 Canonical Permissions (from `permission_catalog`)

### Platform-Level Permissions (11)

| Permission | Display Name | Description |
|-----------|-------------|-------------|
| `platform.tenants.manage` | Manage Tenants | Create, suspend, terminate tenants |
| `platform.users.invite` | Invite Users | Invite users to platform |
| `platform.entitlements.manage` | Manage Entitlements | Manage tenant packages and entitlements |
| `platform.packages.manage` | Manage Packages | Create and modify package definitions |
| `platform.email.send` | Send Emails | Send platform-level emails |
| `platform.email.send_templated` | Send Templated Emails | Send templated emails via SMTP |
| `platform.smtp.configure` | Configure SMTP | Configure SMTP settings |
| `platform.storage.backup` | Storage Backup | Manage storage backups |
| `platform.security.alert` | Security Alerts | Receive and manage security alerts |
| `platform.support.access` | Support Access | Access support tickets and sessions |
| `platform.roleplay.swap` | Roleplay Swap | Impersonate users for debugging |
| `platform.impersonation.start` | Start Impersonation | Start tenant view-as session *(added via migration)* |

### Tenant-Level Permissions (29)

| Permission | Display Name | Description |
|-----------|-------------|-------------|
| `admin.console.access` | Admin Console Access | Access tenant admin console |
| `admin.console.manage_settings` | Manage Console Settings | Manage tenant admin console settings |
| `tenant.content.moderate` | Tenant Content Moderate | Moderate tenant content |
| `tenant.members.manage` | Tenant Members Manage | Manage tenant memberships |
| `tenant.members.assign_admin` | Assign Admin Role | Assign admin role to members |
| `tenant.members.assign_tenant_admin` | Assign Tenant Admin | Assign tenant_admin role |
| `tenant.owner.assign` | Tenant Owner Assign | Assign tenant owner |
| `tenant.owner.transfer` | Tenant Owner Transfer | Transfer tenant ownership |
| `tenant.placement.manage` | Tenant Placement Manage | Manage tenant placement settings |
| `tenant.settings.manage` | Tenant Settings Manage | Manage tenant settings |
| `directory.alumni.view` | Directory Alumni View | View alumni directory |
| `events.access` | Events Access | Access events module |
| `events.create` | Events Create | Create events |
| `groups.access` | Groups Access | Access groups module |
| `jobs.view` | Jobs View | View jobs |
| `jobs.apply` | Jobs Apply | Apply for jobs |
| `jobs.post` | Jobs Post | Post new jobs |
| `jobs.manage` | Jobs Manage | Manage all jobs in tenant |
| `job_applications.view` | Job Applications View | View job applications |
| `company.profile.manage` | Company Profile Manage | Manage company profile |
| `company.crm.manage` | Company CRM Manage | Manage company CRM records |
| `mentorship.request` | Mentorship Request | Request a mentor |
| `mentorship.manage` | Mentorship Manage | Manage mentorship programs |
| `messaging.send` | Messaging Send | Send messages |
| `news.access` | News Access | Access news module |
| `notifications.access` | Notifications Access | Access notifications |
| `placement_drives.manage` | Placement Drives Manage | Manage placement drives |
| `placement_reports.view` | Placement Reports View | View placement reports |
| `profile.settings.access` | Profile Settings Access | Access profile settings |
| `alumni_giving.access` | Alumni Giving Access | Access alumni giving features |

---

## Complete Role → Permission Matrix

### Platform Roles

#### platform_owner (P100) — 12 permissions
```
platform.tenants.manage          ← THE LEAK SOURCE
platform.users.invite
platform.entitlements.manage
platform.packages.manage
platform.email.send
platform.email.send_templated
platform.smtp.configure
platform.storage.backup
platform.security.alert
platform.support.access
platform.roleplay.swap
```
**Note:** `platform.tenants.manage` is in the DB permission list. The frontend's `capabilityAdapter.js` also puts it in `ADMIN_CONSOLE_PERMISSIONS` — this is the root cause of the platform owner seeing tenant admin tools.

#### platform_admin (P90) — 10 permissions
```
platform.tenants.manage          ← SAME LEAK
platform.users.invite
platform.entitlements.manage
platform.packages.manage
platform.email.send
platform.email.send_templated
platform.smtp.configure
platform.storage.backup
platform.security.alert
platform.support.access
```

#### customer_success_manager (P85) — 4 permissions
```
platform.tenants.manage          ← SAME LEAK
platform.support.access
platform.email.send
platform.email.send_templated
```

#### account_manager (P84) — 5 permissions
```
platform.tenants.manage          ← SAME LEAK
platform.entitlements.manage
platform.packages.manage
platform.email.send
platform.email.send_templated
```

#### implementation_officer (P80) — 2 permissions
```
platform.tenants.manage          ← SAME LEAK
platform.support.access
```

#### platform_support (P75) — 2 permissions
```
platform.support.access
platform.impersonation.start
```
**Note:** `platform_support` does NOT have `platform.tenants.manage`, so it does NOT pass the `isAdminLevelUser` check. This is why platform_support is clean.

### Tenant Roles

#### institute_owner (P70) — 9 permissions
```
admin.console.access
tenant.content.moderate
tenant.members.assign_admin
tenant.members.assign_tenant_admin
tenant.members.manage
tenant.owner.assign
tenant.owner.transfer
tenant.placement.manage
tenant.settings.manage
```
**Note:** `institute_owner` does NOT have `platform.tenants.manage` in the DB. The leak for institute_owner comes from `roleIdentity.js` line 113 which hardcodes `institute_owner` into `isSuperAdmin()`.

#### tenant_admin (P60) — 22 permissions
```
admin.console.access
admin.console.manage_settings
alumni_giving.access
company.crm.manage
directory.alumni.view
events.access
events.create
groups.access
jobs.post
jobs.view
mentorship.manage
messaging.send
news.access
notifications.access
placement_drives.manage
placement_reports.view
profile.settings.access
tenant.content.moderate
tenant.members.assign_admin
tenant.members.manage
tenant.placement.manage
tenant.settings.manage
```

#### admin (P50) — 18 permissions
```
admin.console.access
alumni_giving.access
company.crm.manage
directory.alumni.view
events.access
events.create
groups.access
jobs.post
jobs.view
mentorship.manage
messaging.send
news.access
notifications.access
placement_drives.manage
placement_reports.view
profile.settings.access
tenant.content.moderate
tenant.placement.manage
```

#### placement_officer (P30) — 10 permissions
```
company.crm.manage
events.access
groups.access
jobs.post
messaging.send
news.access
placement_drives.manage
placement_reports.view
profile.settings.access
tenant.placement.manage
```

#### employer (P20) — 11 permissions
```
company.profile.manage
events.access
events.create
groups.access
job_applications.view
jobs.manage
jobs.post
jobs.view
messaging.send
news.access
profile.settings.access
```

#### alumni (P5) — 9 permissions
```
directory.alumni.view
events.access
groups.access
jobs.apply
jobs.view
mentorship.request
messaging.send
news.access
profile.settings.access
```

#### student (P5) — 8 permissions
```
directory.alumni.view
events.access
groups.access
jobs.apply
jobs.view
messaging.send
news.access
profile.settings.access
```

---

## Critical Observation: The `platform.tenants.manage` Leak Chain

```
DB: role_permissions grants platform.tenants.manage to:
  → platform_owner
  → platform_admin
  → customer_success_manager
  → account_manager
  → implementation_officer

Frontend: capabilityAdapter.js line 28-32:
  ADMIN_CONSOLE_PERMISSIONS = [
    'admin.console.access',        ← tenant admin permission
    'platform.tenants.manage',     ← PLATFORM permission (LEAK)
    'tenant.members.manage',       ← tenant admin permission
  ]

Frontend: AuthContext.js line 1102:
  isAdmin = isAdminLevelUser(permissions)
         = hasAnyPermission(perms, [...ADMIN_CONSOLE_PERMISSIONS, ...SUPER_ADMIN_PERMISSIONS])

Frontend: AdminGate.js:
  if (isAdmin) return children;    ← ALL 5 platform roles pass this gate

Frontend: useSidebarNavigation.js line 89:
  if (item.adminOnly) {
    if (ctx.isAdmin) → show item   ← ALL 5 platform roles see all admin items
  }
```

**5 platform roles are affected by this single misconfiguration.**

Platform_support is NOT affected because it does NOT have `platform.tenants.manage`.
