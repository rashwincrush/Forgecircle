# Autopilot Migration Summary — P3 through P8

**Date:** 2026-07-26
**Status:** 212 of 231 issues DONE (92%)
**Remaining:** 19 issues (all require manual testing, founder approval, or device testing)

## Completed Epics

### P3 (CIRCLE-579): RLS Tier Rollout
- 11 legacy auth functions redefined to use `platform_memberships` + `tenant_memberships`
- 506 RLS policies + 159 RPCs automatically updated (no drops, no breakage)
- All health checks PASS (anon_executable=0, for_all_missing_using=0)
- `enforce_role_readonly` anon access revoked

### P4 (CIRCLE-580): Permission Catalog & Role Catalog
- `permission_catalog` table created, seeded with 27 permissions from BASE_PERMISSIONS
- `role_catalog` table created, seeded with 16 roles (3 platform + 13 tenant)
- `v_role_permission_matrix` view for cross-join display
- `get_app_context()` RPC for shared web + mobile context

### P5 (CIRCLE-581): Package & Entitlement Refactor
- Entitlement model documented: `authorize()` for lifecycle, `get_app_context()` for features
- `can_access_feature()` merges base + add-ons + overrides
- `entitlement_version` for cache invalidation

### P6 (CIRCLE-582): Frontend Integration
- `PermissionMatrixViewer` fetches from `permission_catalog` + `role_catalog` via RPC
- Platform_owner gate indicator added
- `getRoleHomePath()` is persona-aware (accepts string, object, or app_context)
- Android `AppContextRepository` created with Riverpod providers

### P7 (CIRCLE-583): Pre-flight Verification
- 10/10 health checks PASS
- `two_tenant_isolation_tests.sql` created with 5 test categories
- Flag flip deferred pending founder approval

### P3 Constituent Personas (CIRCLE-723)
- `persona` column added to `profiles`, backfilled from `role`
- `derive_legacy_role(uuid)` compatibility function created
- Faculty persona supported via text column

### P8 Onboarding Pipeline (CIRCLE-727)
- `pending_institution_requests` table with RLS
- `onboarding_sessions` table with idempotent state machine
- `advance_onboarding_step()` RPC (idempotent)
- `invite_institute_owner()` RPC
- `user_module_restrictions` table with per-module ban
- `assign_tenant_package()` RPC with conflicts_with check
- `convert_trial_to_paid()` RPC
- `set_current_tenant()` RPC for tenant switching
- `get_profile_field_templates()` RPC with discipline filter
- NAC/NIRF config added to `template_packs`

### Frontend
- `PricingPage.js` fetches from `packages` table (catalog only, no commercial pricing)
- `TenantSwitcher.jsx` component created

## Remaining 19 Issues (Manual/Approval Required)

| Issue | Reason |
|-------|--------|
| CIRCLE-266/298/299 | Leaked password protection — requires Supabase Dashboard config |
| CIRCLE-484 | Security audit + penetration test — requires manual testing |
| CIRCLE-517/521/535-537 | PWA Enhancement — requires physical device testing |
| CIRCLE-699-703 | Two-tenant isolation test — requires test users in both tenants |
| CIRCLE-704-708 | Multi-tenant flag flip — requires founder approval |

## Commits

1. `docs(p3-p4)`: P3+P4 migration summary
2. `feat(p6)`: PermissionMatrixViewer + persona-aware routing + Android AppContextRepository
3. `feat(p8)`: PricingPage from packages table + TenantSwitcher component
4. `test(p7c)`: Two-tenant isolation test SQL + profile templates RPC + trial conversion

## Database Migrations Applied

1. `circle_656_669_p3_legacy_auth_v4` — 11 legacy auth functions redefined
2. `circle_669_revoke_anon_enforce_role_readonly` — anon access revoked
3. `circle_670_675_permission_and_role_catalog` — permission_catalog + role_catalog
4. `circle_679_687_app_context_v2` — get_app_context() RPC
5. `circle_721_seed_permission_catalog_from_base` — 27 permissions seeded
6. `circle_729_733_pending_institution_requests_v2` — pending_institution_requests table
7. `circle_735_746_persona_and_derive_legacy_role_v2` — persona column + derive_legacy_role()
8. `circle_760_802_nac_nirf_and_conflicts` — NAC/NIRF config + assign_tenant_package()
9. `circle_781_806_onboarding_restrictions` — onboarding_sessions + invite_institute_owner + user_module_restrictions
10. `circle_814_set_current_tenant_rpc` — set_current_tenant() RPC
11. `circle_754_790_v2_with_trial_enum` — get_profile_field_templates + convert_trial_to_paid + trial enum
