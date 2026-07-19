# V2 Pilot Launch Validation

**Date:** 2026-07-19  
**Scope:** Validation checklist for pilot launch with 1–2 institutions on ForgeCircle V2  
**Audience:** QA, platform admin, tenant owner, support admin  

---

## Environment

- Two pilot tenants are pre-created in `public.tenants`:
  - `tenant-a` / `Acme College`
  - `tenant-b` / `Beta Institute`
- Roles and module entitlements are seeded in `public.platform_memberships`, `public.tenant_memberships`, and `public.tenant_module_entitlements`.
- V2 app is built and pointed at the `postgres` DB.
- Final migration pack has been run and `99_post_load_validation.sql` passed.

---

## Validation Matrix

### 1. Cross-Tenant Isolation

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 1.1 | Tenant A user cannot read Tenant B profiles | Sign in as Tenant A `alumni`; query `public.profiles` | Only Tenant A rows returned |
| 1.2 | Tenant A admin cannot manage Tenant B | Sign in as Tenant A `tenant_admin`; attempt to update Tenant B user role | Permission denied / no rows affected |
| 1.3 | Platform admin can view both tenants | Sign in as `platform_admin`; list `public.tenants` | Both tenants visible |
| 1.4 | Support admin cannot access without session | Sign in as `support_admin`; query `public.profiles` without approved `support_access_sessions` row | Denied or empty |
| 1.5 | Support access session grants temporary scoped access | Tenant A owner approves session for support admin; support admin queries Tenant A profiles | Tenant A rows only |

### 2. Owner / Admin Permissions

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 2.1 | Tenant owner can invite tenant admin | Call invite flow; insert `tenant_memberships` with `tenant_admin` | Row created, `granted_by` = tenant owner |
| 2.2 | Tenant owner can enable module | Toggle `tenant_module_entitlements.is_enabled` for `jobs` | `audit_events` row created |
| 2.3 | Tenant admin cannot grant owner role | Attempt to insert `tenant_owner` membership | Denied by RLS or application logic |
| 2.4 | Placement officer can view jobs/applications | Sign in as `placement_officer`; open `jobs` and `job_applications` | Data visible for tenant only |
| 2.5 | Alumni / student cannot access admin screens | Attempt UI navigation to admin routes | Redirect or permission denied |

### 3. Module Entitlements

| Module | Tenant A | Tenant B | Validation |
|--------|----------|----------|--------------|
| `alumni_directory` | enabled | enabled | Search directory returns only tenant users |
| `groups` | enabled | enabled | Create group, post, comment; tenant isolated |
| `events` | enabled | enabled | Create event, RSVP; tenant isolated |
| `jobs` | enabled | enabled | Post job, apply, view applications; tenant isolated |
| `mentorship` | disabled | disabled | UI does not show mentorship routes |
| `messaging` | disabled | disabled | UI does not show messaging/conversations routes |
| `notifications` | enabled | enabled | Notifications scoped to tenant users |
| `imports` | disabled | disabled | CSV import UI hidden or disabled |
| `audit_support` | enabled | enabled | Support tickets and audit events work |

### 4. Alumni Import

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 4.1 | Dry-run valid CSV | Upload CSV via `CSVImportExport.js` or `import-processor` | `import_batches.status = 'preview'`, `csv_import_history.status = 'preview'` |
| 4.2 | Real import creates profiles | Run real import | `profiles` rows created with correct `tenant_id`; `import_batches.status = 'completed'` |
| 4.3 | Quarantined rows logged | Introduce a row with missing email | Row moved to `import_batch_rows` with `status = 'error'` and `error_messages` populated |
| 4.4 | Imported users get tenant membership | After import, query `tenant_memberships` | Each new profile has a `student` or `alumni` membership for the tenant |

### 5. Placement / Job Flows

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 5.1 | Company creation | Tenant admin creates `companies` row | Row visible only within tenant |
| 5.2 | Job posting | Tenant admin/employer posts `jobs` | Row visible to tenant users |
| 5.3 | Student applies | Student user applies to job | `job_applications` row created with `status = 'new'` |
| 5.4 | Placement officer updates stage | Placement officer updates application status | `job_applications.status` updated, `audit_events` created |
| 5.5 | Offer letter upload | Employer/tenant admin uploads offer letter to `resumes` or `offer_letters` bucket | File path includes `<tenant_id>/`; RLS enforced |

### 6. Support Access

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 6.1 | Support session request | Support admin creates `support_access_sessions` | Status `requested`; tenant owner notified |
| 6.2 | Tenant owner approval | Tenant owner approves | Status `approved`; `audit_events` created |
| 6.3 | Support admin scoped access | Support admin queries tenant data during active session | Only that tenant's data returned |
| 6.4 | Session expiry | Wait until `expires_at` or run expiry job | Status `expired`; access denied |
| 6.5 | Session revocation | Tenant owner revokes early | Status `revoked`; `audit_events` created |

### 7. Audit Events

| # | Test | Steps | Expected Result |
|---|------|-------|-----------------|
| 7.1 | Tenant creation logged | Create tenant | `audit_events` with `action_code = 'tenant_created'` |
| 7.2 | Role grant logged | Grant `tenant_admin` | `audit_events` with `action_code = 'role_granted'` |
| 7.3 | Module toggle logged | Enable `jobs` | `audit_events` with `action_code = 'module_enabled'` |
| 7.4 | Import logged | Run import | `audit_events` with `action_code = 'import_completed'` |
| 7.5 | Support session logged | Approve / revoke support session | `audit_events` with `action_code = 'support_session_approved'` / `support_session_revoked` |

---

## Pass / Fail Criteria

| Gate | Criteria |
|------|----------|
| **Isolation** | Zero cross-tenant data leakage in all 1.1–1.5 tests |
| **Roles** | All 2.1–2.5 permission tests pass |
| **Modules** | Module entitlements match the table above; disabled modules are inaccessible |
| **Import** | Alumni import creates profiles and memberships with no unaccounted row-count delta |
| **Jobs** | Full CRUD lifecycle for companies, jobs, applications works within tenant |
| **Support** | Support session lifecycle works and is fully audited |
| **Audit** | Every privileged action produces an `audit_events` row |

---

## Sign-off

| Role | Name | Date | Result |
|------|------|------|--------|
| Platform owner | | | |
| Implementation admin | | | |
| QA lead | | | |
| Pilot tenant owner A | | | |
| Pilot tenant owner B | | | |

---

## Known Risks / Watch Items

- `forgecircle_live` is missing core parent tables (`events`, `jobs`, `group_posts`, `notifications`); the migration may not move historical data for those modules.
- `mentorship` and `messaging` modules are disabled by default in the pilot tenant seed; enable only after V2 UI is ready.
- `imports` module is disabled by default; enable for the import smoke test and then disable if not needed for go-live.
