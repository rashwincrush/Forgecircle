# Taint Path Documentation — Wave 2.3

**Rulebook:** b2f_rule__taint_path_documentation (mandatory), INJ-008 (SSRF Prevention), INJ-004 (XSS Prevention), LOG-008 (Audit Trails)
**Date:** 2026-08-02
**Scope:** RPC function bodies in ForgeCircle Supabase migrations — privilege escalation + business logic abuse audit

---

## 1. provision_tenant_with_package

**Source:** `supabase/migrations/20260730_410000_v1_canonical_packages.sql`, lines 387-462
**Signature:** `(p_slug text, p_name text, p_package_key text, p_addon_keys text[], p_billing_cycle text, p_owner_email text, p_owner_first_name text, p_owner_last_name text, p_domain text, p_primary_color text, p_logo_url text, p_discipline text, p_settings jsonb) RETURNS uuid`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_slug` | `lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'))` then strip leading/trailing hyphens, min length 2 check (lines 425-429) | `SELECT id FROM tenants WHERE slug = v_slug` (line 431); `INSERT INTO tenants (slug, ...)` (line 436) | `tenants.slug` | No (SECURITY DEFINER bypasses RLS) | **SANITIZED** — slug is regex-sanitized before any SQL use |
| 2 | `p_name` | No sanitization | `INSERT INTO tenants (name, ...)` (line 439) | `tenants.name` | No (SD) | **UNSANITIZED** — raw text inserted directly; relies on text column (no XSS risk at DB layer, but XSS risk if rendered in frontend without escaping) |
| 3 | `p_package_key` | Validated via `SELECT FROM packages WHERE package_key = p_package_key AND package_type = 'base'` (lines 190-195); if not found, raises 23514 (line 198) | `SELECT id, package_type FROM packages WHERE package_key = p_package_key` (line 190) | `packages.package_key` (indirect — used to look up `package_id`) | No (SD) | **VALIDATED** — must match an existing active base package |
| 4 | `p_addon_keys` | Each key validated via `SELECT FROM packages WHERE package_key = v_addon_key AND package_type = 'addon'` (lines 228-233); if not found, raises 23514 (line 236) | `SELECT * FROM packages WHERE package_key = v_addon_key` (line 228) | `packages.package_key` (indirect) | No (SD) | **VALIDATED** — each add-on key must match an existing active addon package |
| 5 | `p_billing_cycle` | Validated: must be `'monthly'` or `'annual'` (lines 181-183); if not, raises exception | Used in `CASE WHEN p_billing_cycle = 'monthly'` (line 186) | N/A (control flow) | No (SD) | **VALIDATED** — whitelist check |
| 6 | `p_owner_email` | `lower(trim(p_owner_email))` (line 452); no duplicate email check | `INSERT INTO tenant_invitations (email, ...)` (line 448) | `tenant_invitations.email` | No (SD) | **PARTIALLY SANITIZED** — normalized but no duplicate check; no email format validation |
| 7 | `p_domain` | No sanitization | `INSERT INTO tenants (domain, ...)` (line 439) | `tenants.domain` | No (SD) | **UNSANITIZED** — raw text; no domain format validation |
| 8 | `p_primary_color` | No sanitization; default `'#2563EB'` | `INSERT INTO tenants (primary_color, ...)` (line 439) | `tenants.primary_color` | No (SD) | **UNSANITIZED** — no hex color format validation |
| 9 | `p_logo_url` | No sanitization | `INSERT INTO tenants (logo_url, ...)` (line 439) | `tenants.logo_url` | No (SD) | **UNSANITIZED** — no URL format validation (INJ-008 SSRF risk if used for server-side fetch) |
| 10 | `p_discipline` | No sanitization; default `'generic'` | Used in `jsonb_build_object('discipline', p_discipline)` (line 440) | `tenants.settings->discipline` | No (SD) | **UNSANITIZED** — no whitelist check against valid disciplines |
| 11 | `p_settings` | No sanitization; default `'{}'` | `p_settings || jsonb_build_object(...)` (line 440) | `tenants.settings` | No (SD) | **UNSANITIZED** — arbitrary JSONB accepted |

### Permission Check
- **auth.uid() IS NULL check:** YES (line 414)
- **Permission gate:** `has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR is_super_admin()` (lines 418-419)
- **Gate position:** BEFORE action (line 421 raises before INSERT at line 436)
- **Audit logging:** NONE — no INSERT into `role_assignment_log` or `audit_events` (LOG-008 gap)

---

## 2. create_tenant

**Source:** `supabase/migrations/20260730_410000_v1_canonical_packages.sql`, lines 465-516
**Signature:** `(p_slug text, p_name text, p_plan text, p_primary_color text, p_domain text, p_logo_url text, p_settings jsonb, p_addon_keys text[], p_billing_cycle text) RETURNS uuid`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_slug` | `lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'))` then strip, min length 2 (lines 494-498) | `SELECT id FROM tenants WHERE slug = v_slug` (line 500); `INSERT INTO tenants (slug, ...)` (line 505) | `tenants.slug` | No (SD) | **SANITIZED** |
| 2 | `p_name` | No sanitization | `INSERT INTO tenants (name, ...)` (line 507) | `tenants.name` | No (SD) | **UNSANITIZED** |
| 3 | `p_plan` | Validated indirectly via `assign_tenant_package` which checks package existence | `PERFORM assign_tenant_package(v_tenant_id, p_plan, ...)` (line 512) | `tenants.plan` (line 507) | No (SD) | **VALIDATED** — must match existing base package |
| 4 | `p_domain` | No sanitization | `INSERT INTO tenants (domain, ...)` (line 507) | `tenants.domain` | No (SD) | **UNSANITIZED** |
| 5 | `p_logo_url` | No sanitization | `INSERT INTO tenants (logo_url, ...)` (line 507) | `tenants.logo_url` | No (SD) | **UNSANITIZED** — SSRF risk |
| 6 | `p_settings` | No sanitization | `INSERT INTO tenants (settings, ...)` (line 507) | `tenants.settings` | No (SD) | **UNSANITIZED** |

### Permission Check
- **auth.uid() IS NULL check:** YES (line 486)
- **Permission gate:** `has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR is_super_admin()` (line 490)
- **Gate position:** BEFORE action
- **Audit logging:** NONE (LOG-008 gap)

---

## 3. update_tenant

**Source:** `supabase/migrations/20260730_408100_v1_tenant_is_active.sql`, lines 14-62
**Signature:** `(p_tenant_id uuid, p_name text, p_plan text, p_primary_color text, p_domain text, p_logo_url text, p_is_active boolean, p_settings jsonb) RETURNS void`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_tenant_id` | UUID type (type-safe) | `SELECT plan FROM tenants WHERE id = p_tenant_id` (line 36); `UPDATE tenants SET ... WHERE id = p_tenant_id` (line 42) | `tenants.id` | No (SD) | **SAFE** — UUID type prevents injection |
| 2 | `p_name` | No sanitization | `UPDATE tenants SET name = COALESCE(p_name, name)` (line 44) | `tenants.name` | No (SD) | **UNSANITIZED** |
| 3 | `p_plan` | Validated indirectly via `change_tenant_package` (line 38) | `PERFORM change_tenant_package(p_tenant_id, p_plan, '{}', 'monthly', false)` (line 38) | `tenants.plan` (line 47) | No (SD) | **VALIDATED** — routed through change_tenant_package |
| 4 | `p_domain` | No sanitization | `UPDATE tenants SET domain = COALESCE(p_domain, domain)` (line 50) | `tenants.domain` | No (SD) | **UNSANITIZED** |
| 5 | `p_logo_url` | No sanitization | `UPDATE tenants SET logo_url = COALESCE(p_logo_url, logo_url)` (line 49) | `tenants.logo_url` | No (SD) | **UNSANITIZED** — SSRF risk |
| 6 | `p_settings` | No sanitization | `UPDATE tenants SET settings = COALESCE(p_settings, settings)` (line 58) | `tenants.settings` | No (SD) | **UNSANITIZED** |

### Permission Check
- **auth.uid() IS NULL check:** NO explicit check (relies on `is_super_admin()` returning false for unauthenticated)
- **Permission gate:** `is_super_admin()` (line 31)
- **Gate position:** BEFORE action
- **Audit logging:** NONE (LOG-008 gap)

---

## 4. assign_platform_role

**Source:** `supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql`, lines 118-168
**Signature:** `(p_target_user_id uuid, p_new_role public.platform_role_enum, p_assigned_tenant_id uuid, p_reason text) RETURNS void`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_target_user_id` | UUID type (type-safe) | `SELECT platform_role FROM platform_memberships WHERE user_id = p_target_user_id` (line 139); `UPDATE platform_memberships SET ... WHERE user_id = p_target_user_id` (line 147); `INSERT INTO platform_memberships (user_id, ...)` (line 153) | `platform_memberships.user_id` | No (SD) | **SAFE** — UUID type |
| 2 | `p_new_role` | Enum type (type-safe); validated via `can_manage_platform_role(p_new_role::text)` (line 133) | `INSERT INTO platform_memberships (platform_role, ...)` (line 153); `INSERT INTO role_assignment_log (assigned_role, ...)` (line 163) | `platform_memberships.platform_role`, `role_assignment_log.assigned_role` | No (SD) | **SAFE** — enum type + hierarchy gate |
| 3 | `p_assigned_tenant_id` | UUID type (nullable) | `INSERT INTO platform_memberships (assigned_tenant_id, ...)` (line 153) | `platform_memberships.assigned_tenant_id` | No (SD) | **SAFE** — UUID type |
| 4 | `p_reason` | No sanitization | `INSERT INTO role_assignment_log (reason, ...)` (line 165) | `role_assignment_log.reason` | No (SD) | **UNSANITIZED** — free text; stored as-is in audit log |

### Permission Check
- **auth.uid() IS NULL check:** NO explicit check (relies on `can_manage_platform_role` returning false for unauthenticated)
- **Permission gate:** `is_service_role() OR can_manage_platform_role(p_new_role::text)` (line 133)
- **Gate position:** BEFORE action
- **Self-assignment prevention:** NO — no check for `p_target_user_id = auth.uid()` (hierarchy gate mitigates escalation)
- **Audit logging:** YES — INSERT into `role_assignment_log` with `assignment_type='platform_grant'` (lines 159-166) — LOG-008 compliant

---

## 5. assign_tenant_role

**Source:** `supabase/migrations/20260730_411100_v1_canonical_tenant_role_enum.sql`, lines 209-255
(also `20260730_411000_v1_eliminate_deprecated_tenant_roles.sql`, lines 231-280 — identical body)
**Signature:** `(p_tenant_id uuid, p_target_user_id uuid, p_new_role public.tenant_role_enum, p_reason text) RETURNS void`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_tenant_id` | UUID type (type-safe) | `UPDATE tenant_memberships SET ... WHERE tenant_id = p_tenant_id` (line 237); `INSERT INTO tenant_memberships (tenant_id, ...)` (line 244) | `tenant_memberships.tenant_id` | No (SD) | **SAFE** — UUID type |
| 2 | `p_target_user_id` | UUID type (type-safe) | `UPDATE tenant_memberships SET ... WHERE user_id = p_target_user_id` (line 240); `INSERT INTO tenant_memberships (user_id, ...)` (line 244) | `tenant_memberships.user_id` | No (SD) | **SAFE** — UUID type |
| 3 | `p_new_role` | Enum type (type-safe); validated against 7-value whitelist (lines 228-230); hierarchy gate via `can_assign_tenant_role` (line 232) | `INSERT INTO tenant_memberships (tenant_role, ...)` (line 247) | `tenant_memberships.tenant_role` | No (SD) | **SAFE** — enum type + whitelist + hierarchy gate |
| 4 | `p_reason` | No sanitization | NOT USED in any SQL query — parameter is accepted but never persisted | N/A | N/A | **UNUSED** — p_reason is accepted but never written to any table (LOG-008 gap: reason is lost) |

### Permission Check
- **auth.uid() IS NULL check:** YES (line 224)
- **Permission gate:** `is_service_role() OR can_assign_tenant_role(p_tenant_id, p_new_role::text)` (line 232)
- **Gate position:** BEFORE action
- **Self-assignment prevention:** NO explicit check (hierarchy gate mitigates: target priority must be strictly less than assignor priority)
- **Audit logging:** **NONE** — no INSERT into `role_assignment_log` (LOG-008 VIOLATION). The baseline version (`20260728000000`, lines 1234-1260) did log, but the recreated versions in migrations 411000 and 411100 dropped the logging. Additionally, `p_reason` is accepted but never persisted.

---

## 6. assign_tenant_package

**Source:** `supabase/migrations/20260730_410000_v1_canonical_packages.sql`, lines 161-263
**Signature:** `(p_tenant_id uuid, p_package_key text, p_addon_keys text[], p_billing_cycle text, p_configured_by uuid) RETURNS void`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_tenant_id` | UUID type (type-safe) | `INSERT INTO tenant_entitlements (tenant_id, ...)` (line 213) | `tenant_entitlements.tenant_id` | No (SD) | **SAFE** — UUID type |
| 2 | `p_package_key` | Validated via `SELECT FROM packages WHERE package_key = p_package_key AND package_type = 'base' AND is_active = true` (lines 190-195); if not found, raises 23514 | `SELECT id, package_type FROM packages WHERE package_key = p_package_key` (line 190) | `packages.package_key` (indirect) | No (SD) | **VALIDATED** — must match existing active base package |
| 3 | `p_addon_keys` | Each key validated via `SELECT FROM packages WHERE package_key = v_addon_key AND package_type = 'addon' AND is_active = true` (lines 228-233) | `SELECT * FROM packages WHERE package_key = v_addon_key` (line 228) | `packages.package_key` (indirect) | No (SD) | **VALIDATED** |
| 4 | `p_billing_cycle` | Whitelist: `'monthly'` or `'annual'` (lines 181-183) | Used in CASE expression (line 186) | N/A (control flow) | No (SD) | **VALIDATED** |
| 5 | `p_configured_by` | UUID type (nullable) | `INSERT INTO tenant_entitlements (configured_by, ...)` (line 216) | `tenant_entitlements.configured_by` | No (SD) | **SAFE** — UUID type |

### Permission Check
- **auth.uid() IS NULL check:** **NO**
- **Permission gate:** **NONE** — no `has_platform_permission`, `has_tenant_permission`, or `is_super_admin` check
- **Gate position:** N/A — no gate exists
- **CRITICAL:** This function is SECURITY DEFINER and callable by any authenticated user. Any authenticated user can call it to grant any package to any tenant by directly inserting into `tenant_entitlements`. This is a **privilege escalation vector**.
- **Audit logging:** NONE

---

## 7. change_tenant_package

**Source:** `supabase/migrations/20260730_410000_v1_canonical_packages.sql`, lines 266-384
**Signature:** `(p_tenant_id uuid, p_new_package_key text, p_addon_keys text[], p_billing_cycle text, p_force boolean) RETURNS void`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_tenant_id` | UUID type | `SELECT te.* FROM tenant_entitlements te ... WHERE te.tenant_id = p_tenant_id` (line 310); `UPDATE tenant_entitlements SET ... WHERE id = v_current_entitlement.id` (line 359); `UPDATE tenants SET ... WHERE id = p_tenant_id` (line 379) | `tenant_entitlements.tenant_id`, `tenants.id` | No (SD) | **SAFE** — UUID type |
| 2 | `p_new_package_key` | Validated via `SELECT FROM packages WHERE package_key = p_new_package_key AND package_type = 'base' AND is_active = true` (lines 298-303); if not found, raises 23514 | `SELECT * FROM packages WHERE package_key = p_new_package_key` (line 298) | `packages.package_key` (indirect) | No (SD) | **VALIDATED** |
| 3 | `p_addon_keys` | Validated via `assign_tenant_package` (line 377) | Passed to `assign_tenant_package` | N/A | No (SD) | **VALIDATED** (delegated) |
| 4 | `p_billing_cycle` | Validated via `assign_tenant_package` (line 377) | Passed to `assign_tenant_package` | N/A | No (SD) | **VALIDATED** (delegated) |
| 5 | `p_force` | Boolean type; used in two guard conditions (lines 347, 354) | `IF NOT p_force AND ...` | N/A (control flow) | No (SD) | **SAFE** — boolean type |

### Permission Check
- **auth.uid() IS NULL check:** YES (line 286)
- **Permission gate:** `is_super_admin() OR has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') OR has_tenant_permission(p_tenant_id, 'tenant.settings.manage')` (lines 290-292)
- **Gate position:** BEFORE action
- **Audit logging:** NONE (LOG-008 gap)

---

## 8. get_tenants_list

**Source:** `supabase/migrations/20260730_413100_v1_platform_ops_rpcs.sql`, lines 107-172
**Signature:** `(p_query text, p_limit integer, p_offset integer) RETURNS jsonb`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_query` | No sanitization; used in ILIKE with string concatenation | `WHERE name ILIKE '%' || p_query || '%' OR slug ILIKE '%' || p_query || '%' OR display_name ILIKE '%' || p_query || '%'` (lines 131-136, 161-165) | `tenants.name`, `tenants.slug`, `tenants.display_name` (read-only) | No (SD) | **PARAMETERIZED** — not dynamic SQL (no EXECUTE); not SQLi. However, wildcard chars (`%`, `_`) in p_query are not escaped, allowing wildcard injection in search (minor, not security-critical) |
| 2 | `p_limit` | No bounds validation | `LIMIT p_limit OFFSET p_offset` (line 167) | N/A (pagination) | No (SD) | **UNVALIDATED** — negative or very large values accepted |
| 3 | `p_offset` | No bounds validation | `LIMIT p_limit OFFSET p_offset` (line 167) | N/A (pagination) | No (SD) | **UNVALIDATED** — negative values accepted |

### Permission Check
- **auth.uid() IS NULL check:** NO explicit check (relies on `has_platform_permission` returning false for unauthenticated)
- **Permission gate:** `has_platform_permission('platform.tenants.manage') OR has_platform_permission('platform.entitlements.manage')` (lines 121-125)
- **Gate position:** BEFORE action

---

## 9. get_tenant_detail

**Source:** `supabase/migrations/20260730_413100_v1_platform_ops_rpcs.sql`, lines 175-229
**Signature:** `(p_tenant_id uuid) RETURNS jsonb`

### Taint Paths

| # | Parameter | Sanitization | SQL Query | Table.Column | RLS Applies? | Status |
|---|-----------|-------------|-----------|--------------|--------------|--------|
| 1 | `p_tenant_id` | UUID type (type-safe) | `SELECT jsonb_build_object(...) FROM tenants t WHERE t.id = p_tenant_id` (lines 191-225) | `tenants.id` (read-only) | No (SD) | **SAFE** — UUID type |

### Permission Check
- **Permission gate:** `has_platform_permission('platform.tenants.manage') OR has_platform_permission('platform.entitlements.manage')` (lines 184-188)
- **Gate position:** BEFORE action

---

## Summary of Findings

### CRITICAL Findings

1. **assign_tenant_package has NO authorization check** (`20260730_410000`, lines 161-263)
   - Any authenticated user can call this SECURITY DEFINER function to grant any package to any tenant.
   - No `auth.uid()` check, no `has_platform_permission` check, no `has_tenant_permission` check.
   - Directly INSERTs into `tenant_entitlements`, bypassing all authorization.
   - **Impact:** Privilege escalation — any user can activate paid packages for any tenant.

### LOG-008 Violations (Audit Trail Gaps)

2. **assign_tenant_role does NOT log to role_assignment_log** (`20260730_411100`, lines 209-255; `20260730_411000`, lines 231-280)
   - The canonical version dropped the audit logging that existed in the baseline version.
   - `p_reason` parameter is accepted but never persisted — the reason is silently discarded.
   - **Impact:** Role assignments are not auditable; violates LOG-008 (blocking).

3. **provision_tenant_with_package does NOT log** (`20260730_410000`, lines 387-462)
   - No INSERT into `role_assignment_log` or `audit_events`.
   - **Impact:** Tenant provisioning and institute_owner invitation are not auditable.

4. **change_tenant_package does NOT log** (`20260730_410000`, lines 266-384)
   - No INSERT into `role_assignment_log` or `audit_events`.
   - **Impact:** Package changes are not auditable.

5. **update_tenant does NOT log** (`20260730_408100`, lines 14-62)
   - No INSERT into `role_assignment_log` or `audit_events`.
   - **Impact:** Tenant updates are not auditable.

### Business Logic Gaps

6. **No duplicate email check in provision_tenant_with_package** (`20260730_410000`, lines 447-458)
   - `p_owner_email` is normalized with `lower(trim())` but not checked for duplicates.
   - **Impact:** Duplicate invitations can be created for the same email.

7. **No self-assignment prevention in assign_platform_role** (`20260731_100000`, lines 118-168)
   - No check for `p_target_user_id = auth.uid()`.
   - Hierarchy gate (`can_manage_platform_role`) prevents escalation to higher roles, but same-level self-assignment is not explicitly blocked.

8. **No self-assignment prevention in assign_tenant_role** (`20260730_411100`, lines 209-255)
   - No check for `p_target_user_id = v_assignor_id`.
   - Hierarchy gate (`can_assign_tenant_role`) prevents escalation via strict priority ordering.

9. **No bounds validation on get_tenants_list pagination** (`20260730_413100`, lines 107-172)
   - `p_limit` and `p_offset` are not bounds-checked.

### Unsanitized Taint Paths (Non-Critical)

10. **p_name, p_domain, p_logo_url, p_settings, p_primary_color, p_discipline** — across provision_tenant_with_package, create_tenant, update_tenant
    - These parameters are inserted into `tenants` columns without sanitization.
    - `p_logo_url` is an SSRF risk (INJ-008) if used for server-side image fetching.
    - `p_name` is an XSS risk (INJ-004) if rendered in frontend without escaping.
    - `p_settings` accepts arbitrary JSONB without validation.
    - These are mitigated by: (a) text columns don't execute SQL, (b) frontend should escape output, (c) RLS applies on direct table access (but not via SD functions).

### Safe Patterns Confirmed

- **All RPCs use parameterized queries** — no `EXECUTE` or dynamic SQL with user input.
- **All RPCs are SECURITY DEFINER** with explicit `search_path` (`'public', 'pg_temp'` or `'public', 'auth', 'extensions', 'pg_temp'`).
- **UUID and enum parameters are type-safe** — no SQL injection risk.
- **Role hierarchy is enforced** via `can_assign_tenant_role` and `can_manage_platform_role` with strict priority ordering.
- **Duplicate slug is checked** in all tenant creation RPCs.
- **Package downgrade is guarded** by `p_force` parameter in `change_tenant_package`.
- **RLS on tenant_entitlements** restricts direct INSERTs to platform admins with `platform.entitlements.manage`.
