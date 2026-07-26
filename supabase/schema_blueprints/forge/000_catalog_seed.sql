-- =============================================================================
-- ForgeCircle forge Schema — Catalog Seed Data
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
--
-- Seeds the role_catalog, permission_catalog, and role_permissions tables.
-- This is the authoritative source of truth for the permission model.
-- No function may hardcode role-to-permission mappings — they must come from here.
-- =============================================================================

-- -----------------------------------------------------------------------------
-- Role catalog
-- -----------------------------------------------------------------------------

insert into forge.role_catalog (name, display_name, description, layer, is_platform_role, is_tenant_role, is_persona, priority)
values
  -- Platform roles (priority: higher = more powerful)
  ('platform_owner', 'Platform Owner', 'Full platform control including roleplay swap', 'platform', true, false, false, 100),
  ('platform_admin', 'Platform Admin', 'Platform management except roleplay swap', 'platform', true, false, false, 90),
  ('implementation_officer', 'Implementation Officer', 'Tenant onboarding and support access', 'platform', true, false, false, 80),
  -- Tenant roles (priority: higher = more powerful)
  ('institute_owner', 'Institute Owner', 'Full tenant ownership including transfer', 'tenant', false, true, false, 70),
  ('tenant_admin', 'Tenant Admin', 'Tenant administration (replaces super_admin)', 'tenant', false, true, false, 60),
  ('admin', 'Admin', 'Standard tenant admin with content + member management', 'tenant', false, true, false, 50),
  ('moderator', 'Moderator', 'Content moderation only', 'tenant', false, true, false, 40),
  ('staff', 'Staff', 'Institute staff with limited admin', 'tenant', false, true, false, 35),
  ('placement_officer', 'Placement Officer', 'Manage placement drives and reports', 'tenant', false, true, false, 30),
  ('faculty', 'Faculty', 'Faculty member', 'tenant', false, true, false, 25),
  ('employer', 'Employer', 'Company representative who posts jobs', 'tenant', false, true, false, 20),
  ('recruiter', 'Recruiter', 'External recruiter', 'tenant', false, true, false, 15),
  ('mentor', 'Mentor', 'Alumni mentor', 'tenant', false, true, false, 10),
  ('alumni', 'Alumni', 'Alumni member', 'tenant', false, true, false, 5),
  ('student', 'Student', 'Current student', 'tenant', false, true, false, 5),
  ('viewer', 'Viewer', 'Read-only access', 'tenant', false, true, false, 1)
on conflict (name) do nothing;

-- -----------------------------------------------------------------------------
-- Permission catalog
-- -----------------------------------------------------------------------------

insert into forge.permission_catalog (name, display_name, description, is_platform_level)
values
  -- Platform-level permissions (11)
  ('platform.tenants.manage', 'Manage Tenants', 'Create, suspend, terminate tenants', true),
  ('platform.users.invite', 'Invite Users', 'Invite users to platform', true),
  ('platform.entitlements.manage', 'Manage Entitlements', 'Manage tenant packages and entitlements', true),
  ('platform.packages.manage', 'Manage Packages', 'Create and modify package definitions', true),
  ('platform.email.send', 'Send Emails', 'Send platform-level emails', true),
  ('platform.email.send_templated', 'Send Templated Emails', 'Send templated emails via SMTP', true),
  ('platform.smtp.configure', 'Configure SMTP', 'Configure SMTP settings', true),
  ('platform.storage.backup', 'Storage Backup', 'Manage storage backups', true),
  ('platform.security.alert', 'Security Alerts', 'Receive and manage security alerts', true),
  ('platform.support.access', 'Support Access', 'Access support tickets and sessions', true),
  ('platform.roleplay.swap', 'Roleplay Swap', 'Impersonate users for debugging', true),
  -- Tenant-level permissions (54)
  ('admin.console.access', 'Admin Console Access', 'Access tenant admin console', false),
  ('admin.console.manage_settings', 'Manage Console Settings', 'Manage tenant admin console settings', false),
  ('alumni_giving.access', 'Alumni Giving Access', 'Access alumni giving features', false),
  ('company.crm.manage', 'Company CRM Manage', 'Manage company CRM records', false),
  ('company.profile.manage', 'Company Profile Manage', 'Manage company profile', false),
  ('directory.alumni.view', 'Directory Alumni View', 'View alumni directory', false),
  ('events.access', 'Events Access', 'Access events module', false),
  ('events.create', 'Events Create', 'Create events', false),
  ('groups.access', 'Groups Access', 'Access groups module', false),
  ('job_applications.view', 'Job Applications View', 'View job applications', false),
  ('jobs.apply', 'Jobs Apply', 'Apply for jobs', false),
  ('jobs.manage', 'Jobs Manage', 'Manage all jobs in tenant', false),
  ('jobs.post', 'Jobs Post', 'Post new jobs', false),
  ('jobs.view', 'Jobs View', 'View jobs', false),
  ('mentorship.manage', 'Mentorship Manage', 'Manage mentorship programs', false),
  ('mentorship.request', 'Mentorship Request', 'Request a mentor', false),
  ('messaging.send', 'Messaging Send', 'Send messages', false),
  ('news.access', 'News Access', 'Access news module', false),
  ('notifications.access', 'Notifications Access', 'Access notifications', false),
  ('placement_drives.manage', 'Placement Drives Manage', 'Manage placement drives', false),
  ('placement_reports.view', 'Placement Reports View', 'View placement reports', false),
  ('profile.settings.access', 'Profile Settings Access', 'Access profile settings', false),
  ('tenant.content.moderate', 'Tenant Content Moderate', 'Moderate tenant content', false),
  ('tenant.members.assign_admin', 'Assign Admin Role', 'Assign admin role to members', false),
  ('tenant.members.assign_tenant_admin', 'Assign Tenant Admin', 'Assign tenant_admin role', false),
  ('tenant.members.manage', 'Tenant Members Manage', 'Manage tenant memberships', false),
  ('tenant.owner.assign', 'Tenant Owner Assign', 'Assign tenant owner', false),
  ('tenant.owner.transfer', 'Tenant Owner Transfer', 'Transfer tenant ownership', false),
  ('tenant.placement.manage', 'Tenant Placement Manage', 'Manage tenant placement settings', false),
  ('tenant.settings.manage', 'Tenant Settings Manage', 'Manage tenant settings', false)
on conflict (name) do nothing;

-- -----------------------------------------------------------------------------
-- Role-permission mappings (authoritative)
-- -----------------------------------------------------------------------------

-- Helper: insert role-permission mapping
-- We use a DO block to resolve role and permission IDs by name

do $$
declare
  v_role_id uuid;
  v_perm_id uuid;
begin
  -- platform_owner: all 11 platform permissions
  select id into v_role_id from forge.role_catalog where name = 'platform_owner';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'platform.tenants.manage'),
    (select id from forge.permission_catalog where name = 'platform.users.invite'),
    (select id from forge.permission_catalog where name = 'platform.entitlements.manage'),
    (select id from forge.permission_catalog where name = 'platform.packages.manage'),
    (select id from forge.permission_catalog where name = 'platform.email.send'),
    (select id from forge.permission_catalog where name = 'platform.email.send_templated'),
    (select id from forge.permission_catalog where name = 'platform.smtp.configure'),
    (select id from forge.permission_catalog where name = 'platform.storage.backup'),
    (select id from forge.permission_catalog where name = 'platform.security.alert'),
    (select id from forge.permission_catalog where name = 'platform.support.access'),
    (select id from forge.permission_catalog where name = 'platform.roleplay.swap')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- platform_admin: 10 platform permissions (excludes roleplay.swap)
  select id into v_role_id from forge.role_catalog where name = 'platform_admin';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'platform.tenants.manage'),
    (select id from forge.permission_catalog where name = 'platform.users.invite'),
    (select id from forge.permission_catalog where name = 'platform.entitlements.manage'),
    (select id from forge.permission_catalog where name = 'platform.packages.manage'),
    (select id from forge.permission_catalog where name = 'platform.email.send'),
    (select id from forge.permission_catalog where name = 'platform.email.send_templated'),
    (select id from forge.permission_catalog where name = 'platform.smtp.configure'),
    (select id from forge.permission_catalog where name = 'platform.storage.backup'),
    (select id from forge.permission_catalog where name = 'platform.security.alert'),
    (select id from forge.permission_catalog where name = 'platform.support.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- implementation_officer: 2 platform permissions
  select id into v_role_id from forge.role_catalog where name = 'implementation_officer';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'platform.tenants.manage'),
    (select id from forge.permission_catalog where name = 'platform.support.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- institute_owner: 8 tenant governance permissions
  select id into v_role_id from forge.role_catalog where name = 'institute_owner';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'tenant.content.moderate'),
    (select id from forge.permission_catalog where name = 'tenant.members.assign_admin'),
    (select id from forge.permission_catalog where name = 'tenant.members.assign_tenant_admin'),
    (select id from forge.permission_catalog where name = 'tenant.members.manage'),
    (select id from forge.permission_catalog where name = 'tenant.owner.assign'),
    (select id from forge.permission_catalog where name = 'tenant.owner.transfer'),
    (select id from forge.permission_catalog where name = 'tenant.placement.manage'),
    (select id from forge.permission_catalog where name = 'tenant.settings.manage')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- tenant_admin: 22 tenant permissions (replaces super_admin)
  select id into v_role_id from forge.role_catalog where name = 'tenant_admin';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'admin.console.access'),
    (select id from forge.permission_catalog where name = 'admin.console.manage_settings'),
    (select id from forge.permission_catalog where name = 'alumni_giving.access'),
    (select id from forge.permission_catalog where name = 'company.crm.manage'),
    (select id from forge.permission_catalog where name = 'directory.alumni.view'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'events.create'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.post'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'mentorship.manage'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'notifications.access'),
    (select id from forge.permission_catalog where name = 'placement_drives.manage'),
    (select id from forge.permission_catalog where name = 'placement_reports.view'),
    (select id from forge.permission_catalog where name = 'profile.settings.access'),
    (select id from forge.permission_catalog where name = 'tenant.content.moderate'),
    (select id from forge.permission_catalog where name = 'tenant.members.assign_admin'),
    (select id from forge.permission_catalog where name = 'tenant.members.manage'),
    (select id from forge.permission_catalog where name = 'tenant.placement.manage'),
    (select id from forge.permission_catalog where name = 'tenant.settings.manage')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- admin: 17 tenant permissions
  select id into v_role_id from forge.role_catalog where name = 'admin';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'admin.console.access'),
    (select id from forge.permission_catalog where name = 'alumni_giving.access'),
    (select id from forge.permission_catalog where name = 'company.crm.manage'),
    (select id from forge.permission_catalog where name = 'directory.alumni.view'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'events.create'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.post'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'mentorship.manage'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'notifications.access'),
    (select id from forge.permission_catalog where name = 'placement_drives.manage'),
    (select id from forge.permission_catalog where name = 'placement_reports.view'),
    (select id from forge.permission_catalog where name = 'profile.settings.access'),
    (select id from forge.permission_catalog where name = 'tenant.content.moderate'),
    (select id from forge.permission_catalog where name = 'tenant.placement.manage')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- placement_officer: 10 tenant permissions
  select id into v_role_id from forge.role_catalog where name = 'placement_officer';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'company.crm.manage'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.post'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'placement_drives.manage'),
    (select id from forge.permission_catalog where name = 'placement_reports.view'),
    (select id from forge.permission_catalog where name = 'profile.settings.access'),
    (select id from forge.permission_catalog where name = 'tenant.placement.manage')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- employer: 9 tenant permissions
  select id into v_role_id from forge.role_catalog where name = 'employer';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'company.profile.manage'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'events.create'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'job_applications.view'),
    (select id from forge.permission_catalog where name = 'jobs.manage'),
    (select id from forge.permission_catalog where name = 'jobs.post'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'profile.settings.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- alumni: 8 tenant permissions
  select id into v_role_id from forge.role_catalog where name = 'alumni';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'directory.alumni.view'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.apply'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'mentorship.request'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'profile.settings.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- student: same as alumni for now
  select id into v_role_id from forge.role_catalog where name = 'student';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'directory.alumni.view'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.apply'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'profile.settings.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

  -- mentor: alumni permissions + mentorship.request
  select id into v_role_id from forge.role_catalog where name = 'mentor';
  foreach v_perm_id in array array[
    (select id from forge.permission_catalog where name = 'directory.alumni.view'),
    (select id from forge.permission_catalog where name = 'events.access'),
    (select id from forge.permission_catalog where name = 'groups.access'),
    (select id from forge.permission_catalog where name = 'jobs.apply'),
    (select id from forge.permission_catalog where name = 'jobs.view'),
    (select id from forge.permission_catalog where name = 'mentorship.request'),
    (select id from forge.permission_catalog where name = 'messaging.send'),
    (select id from forge.permission_catalog where name = 'news.access'),
    (select id from forge.permission_catalog where name = 'profile.settings.access')
  ] loop
    insert into forge.role_permissions (role_id, permission_id)
    values (v_role_id, v_perm_id) on conflict do nothing;
  end loop;

end;
$$;

-- =============================================================================
-- End of forge catalog seed data
-- =============================================================================
