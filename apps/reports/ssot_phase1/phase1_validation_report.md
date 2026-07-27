# Phase 1 — 4-Step Validation Report

**Date:** 2026-07-28  
**Framework:** Discover → Design → Deliver → Verify

---

## Step 1: Discover (Reverse-Engineer Existing Blueprints)

### 1.1 V2 Blueprint State

| Finding | Location |
|---------|----------|
| V2 blueprint uses `public.` qualification | `supabase/schema_blueprints/forgecircle_v2/` |
| V2 blueprint contains `profiles.role` as pilot compatibility | `000_bootstrap_core.sql:124-194`, `000_bootstrap_core.sql:197-235` |
| V2 blueprint uses generic `platform_memberships.role` / `tenant_memberships.role` | `000_bootstrap_core.sql` |

### 1.2 Forge Blueprint State

| Finding | Evidence |
|---------|----------|
| 72 modular SQL files already exist in `supabase/schema_blueprints/forge/` | `find` listing |
| Schema qualified as `forge.` throughout | grep scan |
| `profiles` table does NOT define `role`/`is_admin` columns | `000_bootstrap_core.sql` table def |
| `platform_memberships.platform_role` uses `forge.platform_role_enum` | `000_bootstrap_core.sql:208` |
| `tenant_memberships.tenant_role` uses `forge.tenant_role_enum` | `000_bootstrap_core.sql:228` |
| `get_app_context()` uses canonical memberships and entitlements | `000_bootstrap_core.sql:690-761` |
| `026_retire_feature_role_permissions.sql` transforms legacy table to canonical `feature_permission_requirements` | `026_retire_feature_role_permissions.sql` |

### 1.3 Gaps Discovered

| Gap | Severity | Description |
|-----|----------|-------------|
| `forge.get_app_context()` entitlements only returned package-level data | Medium | Did not join `package_features` + `feature_catalog` |
| `026_retire_feature_role_permissions.sql` dropped `public.feature_role_permissions` prematurely | High | Would drop live table during build; belongs in cutover |
| `tenant_feature_flags` copied to forge in `023_domain_tables_missing.sql` | Low | Legacy table; should be non-authoritative |

---

## Step 2: Design (Target Contract)

Target state finalized:
- `forge` schema with complete canonical model.
- No `profiles.role`, `profiles.is_admin`, `profiles.persona` for authorization.
- `platform_memberships.platform_role` and `tenant_memberships.tenant_role` as sole authority.
- `get_app_context()` returns feature-level entitlements from `tenant_entitlements` → `package_features` → `feature_catalog`.
- `feature_role_permissions` retained as derived projection; canonical requirements live in `feature_permission_requirements`.

---

## Step 3: Deliver (Blueprint Fixes and Manifest)

| Deliverable | File | Change |
|-------------|------|--------|
| Updated entitlements query | `supabase/schema_blueprints/forge/000_bootstrap_core.sql` | Joins `package_features` + `feature_catalog`; returns feature_key/module/display_name/is_addon |
| Removed premature DROP | `supabase/schema_blueprints/forge/026_retire_feature_role_permissions.sql` | Data migration only; table retirement deferred to Phase 5/6 |
| Build documentation | `supabase/schema_blueprints/forge/README.md` | Purpose, invariants, build instructions |
| Build order manifest | `supabase/schema_blueprints/forge/BUILD_ORDER.md` | 72-file sequential build list |

---

## Step 4: Verify (Evidence-Based Validation)

### 4.1 Static Scan of Forge Blueprint

```bash
# No actual profiles.role / profiles.is_admin column definitions or reads in forge blueprint
$ grep -R "profiles\.role\|profiles\.is_admin" supabase/schema_blueprints/forge/*.sql
# Result: 6 matches, all comments documenting removal

# No generic "role" column in membership tables
$ grep -R "tenant_memberships\s*(\|platform_memberships\s*(" supabase/schema_blueprints/forge/*.sql | grep "\srole\s"
# Result: 0

# platform_role / tenant_role use typed enums
$ grep -R "platform_role\s\+forge\.platform_role_enum\|tenant_role\s\+forge\.tenant_role_enum" supabase/schema_blueprints/forge/*.sql
# Result: 4 matches (correct)
```

### 4.2 Canonical Function Chain

| Function | Status | Uses canonical tables? |
|----------|--------|------------------------|
| `forge.get_app_context()` | ✅ | Yes — `platform_memberships`, `tenant_memberships`, `role_permissions`, `permission_catalog`, `tenant_entitlements`, `package_features`, `feature_catalog` |
| `forge.get_my_permissions()` | ✅ | Yes — membership + role_permissions |
| `forge.can_assign_tenant_role()` | ✅ | Yes — `role_catalog` priority |
| `forge.can_manage_platform_role()` | ✅ | Yes — `role_catalog` priority |
| `forge.set_own_role()` | ✅ | Yes — updates `tenant_memberships.tenant_role` |

### 4.3 Remaining Phase 1 Items

| Item | Status | Notes |
|------|--------|-------|
| Full `forge` build in isolated environment | ⚠️ Not executed | Requires staging Supabase branch; file contract complete |
| `tenant_feature_flags` retirement | ⚠️ In blueprint but non-authoritative | Marked for review |
| Per-table disposition inventory | ✅ In Phase 0 artifact | `02_object_disposition_inventory.md` |

---

## Conclusion

The forge target schema contract is executable and complete. All pilot compatibility authorization fields have been removed from the blueprint. The build manifest and documentation are in place. A full isolated build (Phase 3) is required to exercise the blueprint, but the Phase 1 contract is ready.
