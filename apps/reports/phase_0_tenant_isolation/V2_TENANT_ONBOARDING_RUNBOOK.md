# V2 Tenant Onboarding Runbook

**Date:** 2026-07-19  
**Scope:** Operational flow for onboarding a new institution (tenant) onto ForgeCircle V2  
**Audience:** Platform owner, implementation admin, tenant owner  

---

## Pre-requisites

- Platform owner account exists in `public.platform_memberships` (`platform_owner` or `platform_admin`).
- `module_catalog` is seeded with the 9 active modules.
- DNS / primary domain is configured for `tenants.primary_domain`.
- `tenants` table uses `tenant_status_enum`: `discovery`, `implementation`, `active`, `suspended`, `retirement_pending`, `retired`.
- Roles use `tenant_role_enum`: `tenant_owner`, `tenant_admin`, `placement_admin`, `placement_officer`, `alumni_admin`, `content_moderator`, `employer`, `mentor`, `alumni`, `student`, `member`.

---

## Step-by-step Flow

### 1. Tenant Discovery

| Action | Owner | SQL / API | Evidence |
|--------|-------|-----------|----------|
| Capture institute name, legal name, country, timezone, intended modules, primary domain | Sales / Implementation admin | `INSERT INTO public.tenants (slug, legal_name, display_name, status, primary_domain, country_code, timezone)` | `tenants.status = 'discovery'` |
| Assign a temporary onboarding owner (platform staff) | Platform admin | `UPDATE public.tenants SET onboarding_owner_id = <user_id>` | Onboarding owner can view the tenant in discovery |

### 2. Create the Tenant Record

```sql
INSERT INTO public.tenants (
  slug,
  legal_name,
  display_name,
  status,
  primary_domain,
  country_code,
  timezone,
  created_by,
  approved_by
)
VALUES (
  'acme-college',
  'Acme College',
  'Acme College',
  'implementation',
  'acme.forgecircle.test',
  'IN',
  'Asia/Kolkata',
  <platform_owner_id>,
  <platform_owner_id>
);
```

### 3. Invite the Tenant Owner

- Generate a secure invitation token.
- Send invitation to institute owner email.
- On first login, create `auth.users` and then a `public.profiles` row.
- Immediately grant `tenant_owner` membership:

```sql
INSERT INTO public.tenant_memberships (
  tenant_id,
  user_id,
  role,
  is_active,
  is_default,
  granted_by,
  granted_at
)
VALUES (
  <tenant_id>,
  <new_user_id>,
  'tenant_owner',
  true,
  true,
  <platform_owner_id>,
  now()
);
```

### 4. Tenant Configuration

| Configuration | Where | Notes |
|---------------|-------|-------|
| Branding (logo, primary color) | `public.tenant_customizations` where `catalog_table = 'tenants'` and `catalog_record_id = <tenant_id>` | Store as `override_data` JSONB |
| Custom domain verification | `tenants.primary_domain` + external DNS | Not verified at DB layer; platform checks before go-live |
| Default module entitlements | `public.tenant_module_entitlements` | Default: enable `alumni_directory`, `groups`, `events`, `jobs`, `notifications`, `audit_support`; disable `mentorship`, `messaging`, `imports` |

Default entitlement insert:

```sql
INSERT INTO public.tenant_module_entitlements
  (tenant_id, module_key, is_enabled, source, configured_by, configured_at)
SELECT
  <tenant_id>,
  module_key,
  module_key IN (
    'alumni_directory','groups','events','jobs','notifications','audit_support'
  ),
  'default',
  <platform_owner_id>,
  now()
FROM public.module_catalog
WHERE is_active = true;
```

### 5. Admin Setup

- Tenant owner logs in and invites additional admins.
- Each invite creates a `public.tenant_memberships` row with role `tenant_admin`.
- At least one `placement_officer` should be assigned if the `jobs` module is enabled.

```sql
INSERT INTO public.tenant_memberships
  (tenant_id, user_id, role, is_active, is_default, granted_by, granted_at)
VALUES
  (<tenant_id>, <user_id>, 'tenant_admin', true, false, <tenant_owner_id>, now()),
  (<tenant_id>, <user_id>, 'placement_officer', true, false, <tenant_owner_id>, now());
```

### 6. Module Enablement

- For each module the tenant wants, set `tenant_module_entitlements.is_enabled = true`.
- Module enablement should be logged to `public.audit_events`:

```sql
INSERT INTO public.audit_events
  (scope_type, tenant_id, actor_id, actor_tenant_role, action_code, entity_type, entity_id, before_data, after_data, metadata)
VALUES
  ('tenant', <tenant_id>, <actor_id>, 'tenant_owner', 'module_enabled', 'tenant_module_entitlements', <entitlement_id>, '{"is_enabled":false}'::jsonb, '{"is_enabled":true}'::jsonb, '{"module_key":"jobs"}'::jsonb);
```

### 7. Import Alumni / Student Data

- Use the `import-processor` Edge Function or `CSVImportExport.js` UI.
- Upload CSV to `csv_files` storage bucket under `<tenant_id>/<filename>`.
- Run `dry-run` first.
- On success, run real import; rows populate `import_batches`, `import_batch_rows`, and `csv_import_history`.
- Profile rows are created in `public.profiles` and role-specific tables (`student_placement_profiles`, `alumni_profiles`, etc.) as needed.
- Each imported profile gets a `tenant_memberships` row with role `alumni` or `student`.

### 8. Activation

```sql
UPDATE public.tenants
SET status = 'active',
    activated_at = now(),
    onboarding_owner_id = NULL
WHERE id = <tenant_id>;
```

---

## Rollback / De-provisioning

| Stage | Action |
|-------|--------|
| Before activation | Delete `tenants`, `tenant_memberships`, `tenant_module_entitlements`, `tenant_customizations` rows for the tenant. Drop uploaded storage files. |
| After activation | Set `tenants.status = 'suspended'` or `retirement_pending`; do not delete data until retirement is approved. |
| Retirement | Set `status = 'retired'`, `retired_at = now()`, and revoke all active memberships. |

---

## Audit Events Required

| Event | Action Code | Actor |
|-------|-------------|-------|
| Tenant created | `tenant_created` | Platform owner / admin |
| Tenant owner invited | `tenant_owner_invited` | Platform owner / admin |
| Tenant owner accepted | `tenant_owner_accepted` | New tenant owner |
| Module enabled/disabled | `module_enabled` / `module_disabled` | Tenant owner / admin |
| Admin/role granted | `role_granted` | Tenant owner / admin |
| Data import started | `import_started` | Tenant admin |
| Data import completed | `import_completed` | Tenant admin |
| Tenant activated | `tenant_activated` | Platform owner / admin |
