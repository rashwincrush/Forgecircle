# Data Reconciliation Specification — ForgeCircle SSOT Migration

**Date:** 2026-07-28  
**Source schema:** `public` (current active)  
**Target schema:** `forge` (build) → `public` (post-promotion)

---

## 1. Reconciliation Principles

1. Preserve stable IDs where feasible to reduce FK and frontend migration complexity.
2. Every row must have a determinable tenant scope or be classified as global.
3. Unknown role values go to the exception queue; no silent fallback to privileged roles.
4. Historical audit records preserve provenance with explicit `source_system` label.
5. Soft-deleted and orphan records are reconciled before cutover.

---

## 2. Table-Level Checks

For each tenant-scoped table:

| Check | Method | Gate |
|-------|--------|------|
| Row count source vs target | `COUNT(*)` per schema | Must match ± approved exceptions |
| PK coverage | `SELECT id FROM source EXCEPT SELECT id FROM target` | Must be 0 |
| FK integrity | `pg_constraint` + sampled joins | No dangling FKs |
| `tenant_id` NOT NULL | `SELECT count(*) WHERE tenant_id IS NULL` | Must be 0 |
| Tenant distribution | `GROUP BY tenant_id` | Must match source distribution |

For global/catalog tables:

| Check | Method | Gate |
|-------|--------|------|
| Row count source vs target | `COUNT(*)` | Must match |
| Enum value coverage | Compare `pg_enum` / catalog rows | Must match or be explicitly expanded |
| Role catalog mappings | All `tenant_role` and `platform_role` values in target `role_catalog` | Must be 0 exceptions |

---

## 3. Domain-Specific Reconciliation

### 3.1 Identity — `profiles`

- Drop `role` and `is_admin` columns.
- Ensure every `id` has an `auth.users` match (orphans to exception queue).
- `default_tenant_id` must reference an active `tenant_memberships` row.
- `persona` retained only as non-authority classification.

### 3.2 Memberships — `platform_memberships`, `tenant_memberships`

- `platform_memberships.platform_role` and `tenant_memberships.tenant_role` must be canonical.
- `is_active = true` must align with `profiles.status` and approval state.
- Multi-tenant users: one `is_default = true` per user.
- Inactive/revoked memberships deny access.

### 3.3 Permissions and Entitlements

- `role_permissions`: every `(role_id, permission_id)` in target matches source effective grants.
- `feature_permission_requirements`: replaces `feature_role_permissions`; verify 105 source rows map correctly.
- `tenant_entitlements` → `package_features` → `feature_catalog`: entitlement count matches source.

### 3.4 Audit and Support

- Historical audit records copied with `source_system = 'legacy'`.
- New canonical audit events written for grants/revocations/tenant switches.
- `support_access_sessions`: time-limited, explicit, auditable.

---

## 4. Exception Handling

| Exception | Action | Queue Table |
|-----------|--------|-------------|
| Unknown role value | Manual adjudication | `migration_exception_queue` |
| Orphan profile (no auth user) | Quarantine | `migration_exception_queue` |
| Tenant cannot be inferred | Manual review | `migration_exception_queue` |
| Multi-tenant default conflict | Manual review | `migration_exception_queue` |
| FK target missing | Manual review | `migration_exception_queue` |

---

## 5. Pre-Cutover Gates

Before `ALTER SCHEMA` promotion:

- [ ] All exception queues empty or explicitly excluded
- [ ] Row counts, PK coverage, FK integrity verified
- [ ] Tenant distribution checks pass
- [ ] Role/permission/entitlement coverage verified
- [ ] Audit chain integrity verified
- [ ] Two-tenant isolation tests pass
- [ ] `database.types.ts` regenerated from target schema

---

## 6. Post-Cutover Validation

After promotion, re-run the same checks against the new `public` schema. Any drift indicates a delta migration issue.
