# B2F Reverse Trace Report — Wave 4.2

**Direction:** DB → Backend (RPC) → Frontend (Component → Render)
**Rulebook:** b2f_rule__bidirectional_trace, b2f_rule__evidence_citation, b2f_rule__no_orphan_requirements
**Date:** 2026-08-01
**Scope:** 14 core platform tables

---

## Summary

| Verdict | Count | Tables |
|---------|-------|--------|
| CONNECTED | 13 | tenants, tenant_memberships, platform_memberships, tenant_entitlements, tenant_invitations, feature_flags, packages, package_features, feature_catalog, role_catalog, role_permissions, permission_catalog, feature_permission_requirements |
| ORPHAN | 1 | role_assignment_log |
| PHANTOM | 0 | — |

**Tables with no read RPC:** `role_assignment_log` (written to by `assign_platform_role` and `assign_tenant_role` but never read by any RPC or frontend component).

---

## Table 1: tenants — CONNECTED

### DB → RPC
- **`get_tenants_list`** — reads `public.tenants` with search/pagination.
  - Evidence: `supabase/migrations/20260730_413100_v1_platform_ops_rpcs.sql:128-168` — `SELECT COUNT(*) FROM public.tenants` and `SELECT ... FROM public.tenants t WHERE ...`
- **`get_tenant_detail`** — reads `public.tenants` for the tenant row.
  - Evidence: `supabase/migrations/20260731_110100_v1_fix_tenant_detail.sql:62` — `FROM public.tenants t WHERE t.id = p_tenant_id`
- **`get_platform_dashboard_summary`** — reads `public.tenants` for counts and recent tenants.
  - Evidence: `supabase/migrations/20260731_110000_v1_platform_dashboard_health_sync.sql:32-35` — `SELECT COUNT(*), COUNT(*) FILTER (WHERE status = 'active') ... FROM public.tenants`
- **Direct frontend reads** — `getTenants()` and `getAllTenants()` query `tenants` directly via Supabase client.
  - Evidence: `apps/web/src/api/tenants.js:42-49` — `supabase.from('tenants').select('id, name, slug, status, created_at, updated_at, settings')`
  - Evidence: `apps/web/src/api/tenants.js:9-16` — `supabase.from('tenants').select('id, name, status')`

### RPC → Frontend
- **`get_tenants_list`** → `TenantListPage.jsx`
  - Evidence: `apps/web/src/components/Platform/TenantListPage.jsx:67` — `await supabase.rpc('get_tenants_list', { p_query, p_limit, p_offset })`
- **`get_tenant_detail`** → `TenantDetailPage.jsx`
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:56` — `await supabase.schema('public').rpc('get_tenant_detail', { p_tenant_id: id })`
- **`get_platform_dashboard_summary`** → `PlatformDashboard.jsx` (via `getPlatformDashboardSummary()`)
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:109` — `getPlatformDashboardSummary()`
  - Evidence: `apps/web/src/api/dashboard.js:9-12` — `supabase.rpc('get_platform_dashboard_summary')`
- **`getTenants()`** → `TenantManagementPanel.jsx`
  - Evidence: `apps/web/src/components/Founder/TenantManagementPanel.jsx:353` — `getTenants()`

### Frontend → Render
- **TenantListPage.jsx** — renders tenant cards with name, slug, status, member count.
  - Evidence: `apps/web/src/components/Platform/TenantListPage.jsx:26-52` — `TenantCard` component renders `tenant.name`, `tenant.slug`, `tenant.status`, `tenant.member_count`
- **TenantDetailPage.jsx** — renders tenant detail card with slug, domain, plan, created date.
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:141-150` — overview tab renders `tenant.slug`, `tenant.domain`, `tenant.plan`, `tenant.created_at`
- **PlatformDashboard.jsx** — renders total/active tenant counts, recent tenants table.
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:191-193` — `stats.total_tenants`, `stats.active_tenants`
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:299-316` — recent tenants table renders `t.name`, `t.slug`, `t.plan`, `t.status`

**Verdict: CONNECTED** ✅

---

## Table 2: tenant_memberships — CONNECTED

### DB → RPC
- **`get_app_context`** — reads `public.tenant_memberships` for user's tenant roles.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2495-2496` — `from public.tenant_memberships tm where tm.user_id = v_uid and tm.is_active = true`
- **`get_tenant_detail`** — reads `public.tenant_memberships` for tenant members.
  - Evidence: `supabase/migrations/20260731_110100_v1_fix_tenant_detail.sql:33-35` — `FROM public.tenant_memberships tm JOIN public.profiles p ON p.id = tm.user_id WHERE tm.tenant_id = p_tenant_id AND tm.is_active = true`
- **`get_my_permissions`** — reads `public.tenant_memberships` for permission resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2855-2860` — `from public.tenant_memberships tm join public.role_permissions rp ...`
- **`can_access_feature`** — reads `public.tenant_memberships` for feature permission check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:65-68` — `JOIN public.tenant_memberships tm ON tm.tenant_id = p_tenant_id AND tm.user_id = auth.uid() AND tm.is_active = true`
- **Direct frontend reads** — `getTenantMemberships()` and `getMyTenantMemberships()` query directly.
  - Evidence: `apps/web/src/api/tenants.js:51-70` — `supabase.from('tenant_memberships').select('id, tenant_id, user_id, tenant_role, created_at')`
  - Evidence: `apps/web/src/api/tenants.js:18-25` — `supabase.from('tenant_memberships').select('tenant_id, tenant_role, tenants(id, name, status)').eq('is_active', true)`

### RPC → Frontend
- **`get_app_context`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:139` — `await supabase.schema('public').rpc('get_app_context')`
  - Evidence: `apps/web/src/contexts/AuthContext.js:266` — `await supabase.schema('public').rpc('get_app_context')`
- **`get_tenant_detail`** → `TenantDetailPage.jsx` (members tab)
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:56` — RPC call returns `data.members`
- **`get_my_permissions`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:276` — `await supabase.schema('public').rpc('get_my_permissions')`
- **`getTenantMemberships()`** → `TenantManagementPanel.jsx`
  - Evidence: `apps/web/src/components/Founder/TenantManagementPanel.jsx:356` — `getTenantMemberships()`
- **Direct `.from('tenant_memberships')`** → `InstitutionAdminPage.jsx`
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:22-26` — `supabase.from('tenant_memberships').select(...)`

### Frontend → Render
- **TenantDetailPage.jsx** — members tab renders table with name, email, role, joined date.
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:200-207` — `data?.members.map((m) => ...)` renders `m.full_name`, `m.email`, `m.tenant_role`, `m.created_at`
- **AuthContext.js** — stores tenant_roles in appContext, used by `getEffectiveTenantRole`.
  - Evidence: `apps/web/src/contexts/AuthContext.js:1083` — `getEffectiveTenantRole(appContext, appContext?.active_tenant_id)`
- **InstitutionAdminPage.jsx** — renders member list with role, default badge.
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:133-148` — `members.map((m) => ...)` renders `m.profiles?.full_name`, `m.tenant_role`, `m.is_default`

**Verdict: CONNECTED** ✅

---

## Table 3: platform_memberships — CONNECTED

### DB → RPC
- **`get_app_context`** — reads `public.platform_memberships` for user's platform roles.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2485-2486` — `from public.platform_memberships pm where pm.user_id = v_uid and pm.is_active = true`
- **`get_my_permissions`** — reads `public.platform_memberships` for permission resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2847-2852` — `from public.platform_memberships pm join public.role_permissions rp ...`
- **`can_access_feature`** — reads `public.platform_memberships` for platform-level permission check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:80-84` — `JOIN public.platform_memberships pm ON pm.user_id = auth.uid() AND pm.is_active = true`

### RPC → Frontend
- **`get_app_context`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:139` — `await supabase.schema('public').rpc('get_app_context')`
- **`get_my_permissions`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:276` — `await supabase.schema('public').rpc('get_my_permissions')`

### Frontend → Render
- **AuthContext.js** — stores `platform_roles` in appContext, used by `getEffectivePlatformRole`.
  - Evidence: `apps/web/src/contexts/AuthContext.js:1084` — `getEffectivePlatformRole(appContext)`
- **PlatformDashboard.jsx** — uses `platformRole` from `useAuth()` for role label display.
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:88` — `const { user, profile, platformRole } = useAuth()`
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:91-93` — `ROLE_LABELS[platformRole]` renders role badge

**Verdict: CONNECTED** ✅

---

## Table 4: tenant_entitlements — CONNECTED

### DB → RPC
- **`get_entitled_features`** — reads `public.tenant_entitlements` joined with `package_features` and `feature_catalog`.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:140-146` — `FROM public.tenant_entitlements te JOIN public.package_features pf ON pf.package_id = te.package_id JOIN public.feature_catalog fc ON fc.id = pf.feature_id WHERE te.tenant_id = v_tenant_id`
- **`get_tenant_detail`** — reads `public.tenant_entitlements` joined with `packages`.
  - Evidence: `supabase/migrations/20260731_110100_v1_fix_tenant_detail.sql:55-57` — `FROM public.tenant_entitlements te JOIN public.packages pkg ON pkg.id = te.package_id WHERE te.tenant_id = p_tenant_id`
- **`get_platform_dashboard_summary`** — reads `public.tenant_entitlements` for MRR and churn risk.
  - Evidence: `supabase/migrations/20260731_110000_v1_platform_dashboard_health_sync.sql:43` — `FROM public.tenant_entitlements te JOIN public.packages p ON p.id = te.package_id`
- **`get_app_context`** — reads `public.tenant_entitlements` for entitlements in context.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2526-2531` — `from public.tenant_entitlements te join public.package_features pf on pf.package_id = te.package_id left join public.feature_catalog fc on fc.feature_key = pf.feature_key`
- **`can_access_feature`** — reads `public.tenant_entitlements` for entitlement check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:39-44` — `FROM public.tenant_entitlements te JOIN public.package_features pf ON pf.package_id = te.package_id WHERE te.tenant_id = p_tenant_id`
- **Direct frontend reads** — `getTenantEntitlements()` queries directly.
  - Evidence: `apps/web/src/api/tenants.js:89-96` — `supabase.from('tenant_entitlements').select('id, tenant_id, status, billing_cycle, packages:packages!tenant_entitlements_package_id_fkey(package_key, display_name)')`
  - Evidence: `apps/web/src/utils/supabase.js:244-248` — `supabase.from('tenant_entitlements').select('*, packages (...)')`

### RPC → Frontend
- **`get_entitled_features`** → `useEntitledFeatures` hook
  - Evidence: `apps/web/src/hooks/usePayments.js:204` — `await supabase.rpc('get_entitled_features')`
- **`get_tenant_detail`** → `TenantDetailPage.jsx` (package tab)
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:56` — RPC returns `data.entitlements`
- **`getTenantEntitlements()`** → `TenantManagementPanel.jsx`
  - Evidence: `apps/web/src/components/Founder/TenantManagementPanel.jsx:357` — `getTenantEntitlements()`

### Frontend → Render
- **TenantDetailPage.jsx** — package tab renders base package and add-ons.
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:166-185` — renders `base?.display_name`, `base?.billing_cycle`, add-on cards
- **PlatformDashboard.jsx** — MRR stat card and package distribution.
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:198` — `formatCurrency(stats.mrr_cents ?? 0, stats.mrr_currency)`
- **useFeatureFlag.js** — entitlements override feature flags.
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:61-63` — `if (entitledFeatures && flagName in entitledFeatures) { return entitledFeatures[flagName] === true; }`

**Verdict: CONNECTED** ✅

---

## Table 5: tenant_invitations — CONNECTED

### DB → RPC
- **`create_tenant_invitation`** — writes to `public.tenant_invitations` (INSERT).
  - Evidence: `supabase/applied_migrations_log.sql:2814` — `CREATE OR REPLACE FUNCTION public.create_tenant_invitation(p_tenant_id uuid, p_email text, ...)`
- **No dedicated read RPC** — `tenant_invitations` is read directly via Supabase client SELECT, not via an RPC.
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:28-31` — `supabase.from('tenant_invitations').select('*').eq('tenant_id', tenant.id)`
- **Note:** `admin_list_invitations` reads from `user_invitations` (a different table), NOT `tenant_invitations`.
  - Evidence: `supabase/migrations/20260729000000_rpc_gap_closure.sql:1085` — `FROM public.user_invitations i`

### RPC → Frontend
- **Direct `.from('tenant_invitations')`** → `InstitutionAdminPage.jsx`
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:27-31` — direct Supabase client query

### Frontend → Render
- **InstitutionAdminPage.jsx** — renders pending invitations list with email, role, status, expiry.
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:160-171` — `invites.map((inv) => ...)` renders `inv.email`, `inv.role`, `inv.status`, `inv.expires_at`
  - Evidence: `apps/web/src/pages/InstitutionAdminPage.jsx:115-116` — Invites count stat card

**Verdict: CONNECTED** ✅ (read via direct Supabase client SELECT, not via a dedicated RPC — but the data IS rendered in the frontend)

---

## Table 6: feature_flags — CONNECTED

### DB → RPC
- **`get_feature_flags`** — reads `public.feature_flags` for the current tenant.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:110-113` — `FROM public.feature_flags WHERE tenant_id = v_tenant_id`
- **`get_entitled_features`** — reads `public.feature_flags` for tenant overrides.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:154-157` — `FROM public.feature_flags WHERE tenant_id = v_tenant_id`
- **Direct frontend reads** — `getFeatureFlags()` and `TenantFeatureFlags` query directly.
  - Evidence: `apps/web/src/api/admin.js:239-242` — `supabase.from('feature_flags').select('key, enabled')`
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:261` — `supabase.from('feature_flags').select('*')`

### RPC → Frontend
- **`get_feature_flags`** → `useFeatureFlags` hook
  - Evidence: `apps/web/src/hooks/usePayments.js:152` — `await supabase.rpc('get_feature_flags')`
- **Direct `.from('feature_flags')`** → `TenantDetailPage.jsx` (feature-flags tab)
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:261` — direct query for global flags
- **`getFeatureFlags()`** → admin feature flag management
  - Evidence: `apps/web/src/api/admin.js:238-243` — `getFeatureFlags()` function

### Frontend → Render
- **TenantDetailPage.jsx** — feature-flags tab renders toggle switches for each flag.
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:331-361` — `globalFlags.map((gf) => ...)` renders toggle switch with `gf.key`, `gf.enabled`
- **useFeatureFlag.js** — uses feature flags for gate decisions.
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:66` — `return featureFlags?.[flagName] === true`

**Verdict: CONNECTED** ✅

---

## Table 7: packages — CONNECTED

### DB → RPC
- **`get_tenant_detail`** — reads `public.packages` joined with `tenant_entitlements`.
  - Evidence: `supabase/migrations/20260731_110100_v1_fix_tenant_detail.sql:56` — `JOIN public.packages pkg ON pkg.id = te.package_id`
- **`get_platform_dashboard_summary`** — reads `public.packages` for MRR, package distribution, churn risk.
  - Evidence: `supabase/migrations/20260731_110000_v1_platform_dashboard_health_sync.sql:44` — `JOIN public.packages p ON p.id = te.package_id`
  - Evidence: `supabase/migrations/20260731_110000_v1_platform_dashboard_health_sync.sql:69` — `FROM public.packages p`
- **`get_tenants_list`** — reads `public.packages` for base_package display.
  - Evidence: `supabase/migrations/20260730_413100_v1_platform_ops_rpcs.sql:153-156` — `JOIN public.packages p ON p.id = te.package_id WHERE te.tenant_id = t.id AND te.is_active = true AND p.package_type = 'base'`
- **Direct frontend reads** — `getPackages()` queries directly.
  - Evidence: `apps/web/src/utils/supabase.js:225-236` — `supabase.from('packages').select('*, package_features (...)')`
  - Evidence: `apps/web/src/components/Platform/TenantSetupWizard.jsx:342-343` — `supabase.from('packages').select('*')`

### RPC → Frontend
- **`get_tenant_detail`** → `TenantDetailPage.jsx` (package tab)
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:56` — RPC returns entitlements with package data
- **`get_platform_dashboard_summary`** → `PlatformDashboard.jsx`
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:109` — `getPlatformDashboardSummary()`
- **`getPackages()`** → `PlatformPackagesPage.jsx`
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:125` — `getPackages()`

### Frontend → Render
- **TenantDetailPage.jsx** — package tab renders base package name and add-on cards.
  - Evidence: `apps/web/src/components/Platform/TenantDetailPage.jsx:169-170` — `base?.display_name`
- **PlatformDashboard.jsx** — package distribution bar chart.
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:228` — `<PackageBar dist={stats.package_distribution || []} />`
  - Evidence: `apps/web/src/components/Platform/PlatformDashboard.jsx:62-80` — `PackageBar` renders `pkg.display_name`, `pkg.count`
- **PlatformPackagesPage.jsx** — renders package cards with features.
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:128` — `setPackages(pkgRes.data || [])`

**Verdict: CONNECTED** ✅

---

## Table 8: package_features — CONNECTED

### DB → RPC
- **`get_entitled_features`** — reads `public.package_features` joined with `tenant_entitlements` and `feature_catalog`.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:141-142` — `JOIN public.package_features pf ON pf.package_id = te.package_id JOIN public.feature_catalog fc ON fc.id = pf.feature_id`
- **`get_app_context`** — reads `public.package_features` for entitlements.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2527` — `join public.package_features pf on pf.package_id = te.package_id`
- **`can_access_feature`** — reads `public.package_features` for entitlement check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:40` — `JOIN public.package_features pf ON pf.package_id = te.package_id`
- **Direct frontend reads** — `getPackages()` includes `package_features` via nested select.
  - Evidence: `apps/web/src/utils/supabase.js:229-233` — `package_features (feature_key, is_included, is_addon)`
  - Evidence: `apps/web/src/pages/PricingPage.js:88-90` — `supabase.from('package_features').select('package_id, feature_key, feature_label')`

### RPC → Frontend
- **`get_entitled_features`** → `useEntitledFeatures` hook
  - Evidence: `apps/web/src/hooks/usePayments.js:204` — `await supabase.rpc('get_entitled_features')`
- **`getPackages()`** → `PlatformPackagesPage.jsx`
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:125` — `getPackages()` returns packages with nested `package_features`
- **Direct `.from('package_features')`** → `PricingPage.js`
  - Evidence: `apps/web/src/pages/PricingPage.js:87-90` — direct query

### Frontend → Render
- **useFeatureFlag.js** — entitlements from `package_features` determine feature access.
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:61-63` — `entitledFeatures[flagName] === true`
- **PricingPage.js** — renders feature lists per package tier.
  - Evidence: `apps/web/src/pages/PricingPage.js:106` — `features: featureMap[pkg.id] || []` mapped to pricing tier cards
- **PlatformPackagesPage.jsx** — renders package feature mappings.
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:128` — packages with nested features rendered

**Verdict: CONNECTED** ✅

---

## Table 9: feature_catalog — CONNECTED

### DB → RPC
- **`get_entitled_features`** — reads `public.feature_catalog` joined with `package_features`.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:142` — `JOIN public.feature_catalog fc ON fc.id = pf.feature_id`
- **`get_app_context`** — reads `public.feature_catalog` for entitlement display names.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2528` — `left join public.feature_catalog fc on fc.feature_key = pf.feature_key`
- **`can_access_feature`** — reads `public.feature_catalog` for feature existence check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:29-30` — `FROM public.feature_catalog WHERE feature_key = p_feature_key AND is_active = true`
- **Direct frontend reads** — `getFeatureCatalog()` queries directly.
  - Evidence: `apps/web/src/utils/supabase.js:181-191` — `supabase.from('feature_catalog').select('*, feature_role_permissions (role, permission_key)')`

### RPC → Frontend
- **`get_entitled_features`** → `useEntitledFeatures` hook
  - Evidence: `apps/web/src/hooks/usePayments.js:204` — `await supabase.rpc('get_entitled_features')`
- **`getFeatureCatalog()`** → `FeatureCoverageConsole.jsx`
  - Evidence: `apps/web/src/components/Admin/FeatureCoverageConsole.jsx:210` — `await getFeatureCatalog()`
- **`getFeatureCatalog()`** → `PlatformPackagesPage.jsx`
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:125` — `getFeatureCatalog()`
- **`getFeatureCatalog()`** → `PackageBuilder.jsx`
  - Evidence: `apps/web/src/components/Admin/PackageBuilder.jsx:65` — `await getFeatureCatalog()`

### Frontend → Render
- **FeatureCoverageConsole.jsx** — renders feature catalog with modules, dependencies, coverage status.
  - Evidence: `apps/web/src/components/Admin/FeatureCoverageConsole.jsx:212` — `setFeatures(data || [])` rendered in coverage table
- **PlatformPackagesPage.jsx** — renders feature catalog for package feature mapping.
  - Evidence: `apps/web/src/components/Platform/PlatformPackagesPage.jsx:129` — `setCatalog(catRes.data || [])`
- **useFeatureFlag.js** — feature keys from catalog used for flag resolution.
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:61` — `entitledFeatures && flagName in entitledFeatures`

**Verdict: CONNECTED** ✅

---

## Table 10: role_catalog — CONNECTED

### DB → RPC
- **`get_app_context`** — reads `public.role_catalog` for role ID resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2504` — `select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text`
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2512` — `select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text`
- **`get_my_permissions`** — reads `public.role_catalog` for role ID resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2849` — `select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text`
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2857` — `select rc.id from public.role_catalog rc where rc.name = tm.tenant_role::text`
- **`can_access_feature`** — reads `public.role_catalog` for role ID resolution.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:70` — `SELECT rc.id FROM public.role_catalog rc WHERE rc.name = tm.tenant_role::text`
- **Direct frontend reads** — `PermissionMatrixViewer.jsx` queries directly.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:47-51` — `supabase.from('role_catalog').select('name,display_name,layer,priority').eq('is_tenant_role', true)`

### RPC → Frontend
- **`get_app_context`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:139` — `await supabase.schema('public').rpc('get_app_context')`
- **`get_my_permissions`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:276` — `await supabase.schema('public').rpc('get_my_permissions')`
- **Direct `.from('role_catalog')`** → `PermissionMatrixViewer.jsx`
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:48` — direct query

### Frontend → Render
- **AuthContext.js** — role names resolved via `getEffectiveRole`, `getEffectiveTenantRole`, `getEffectivePlatformRole`.
  - Evidence: `apps/web/src/contexts/AuthContext.js:993` — `getEffectiveRole(appContext, appContext.active_tenant_id)`
  - Evidence: `apps/web/src/contexts/AuthContext.js:1083` — `getEffectiveTenantRole(appContext, ...)`
  - Evidence: `apps/web/src/contexts/AuthContext.js:1084` — `getEffectivePlatformRole(appContext)`
- **PermissionMatrixViewer.jsx** — renders role names in permission matrix grid.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:53-54` — `setCatalogRoles(roleList)` rendered as matrix columns

**Verdict: CONNECTED** ✅

---

## Table 11: role_permissions — CONNECTED

### DB → RPC
- **`get_app_context`** — reads `public.role_permissions` for permission resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2503-2506` — `join public.role_permissions rp on rp.role_id = (select rc.id from public.role_catalog rc where rc.name = pm.platform_role::text)`
- **`get_my_permissions`** — reads `public.role_permissions` for permission resolution.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2848` — `join public.role_permissions rp on rp.role_id = (...)`
- **`can_access_feature`** — reads `public.role_permissions` for feature permission check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:69-70` — `JOIN public.role_permissions rp ON rp.role_id = (SELECT rc.id FROM public.role_catalog rc WHERE rc.name = tm.tenant_role::text)`
- **Direct frontend reads** — `PermissionMatrixViewer.jsx` queries directly.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:68-71` — `supabase.from('role_permissions').select('role,permission').eq('is_active', true)`

### RPC → Frontend
- **`get_app_context`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:139` — `await supabase.schema('public').rpc('get_app_context')`
- **`get_my_permissions`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:276` — `await supabase.schema('public').rpc('get_my_permissions')`
- **Direct `.from('role_permissions')`** → `PermissionMatrixViewer.jsx`
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:69` — direct query

### Frontend → Render
- **AuthContext.js** — permissions stored in `canonicalPermissions`, used by `hasPermission`.
  - Evidence: `apps/web/src/contexts/AuthContext.js:1090-1091` — `checkCanonicalPermission({ permissions: canonicalPermissions }, permission)`
- **usePermissions.js** — exposes `hasPermission`, `hasAnyPermission`, `hasAllPermissions`.
  - Evidence: `apps/web/src/hooks/usePermissions.js:38-41` — `permissions, hasPermission, hasAnyPermission, hasAllPermissions`
- **PermissionMatrixViewer.jsx** — renders role-permission mapping as a grid.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:74-79` — `rolePerms.forEach((rp) => { map[rp.role].add(rp.permission) })` rendered as matrix

**Verdict: CONNECTED** ✅

---

## Table 12: permission_catalog — CONNECTED

### DB → RPC
- **`get_app_context`** — reads `public.permission_catalog` for permission names.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2506` — `join public.permission_catalog pc on pc.id = rp.permission_id`
- **`get_my_permissions`** — reads `public.permission_catalog` for permission names.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:2851` — `join public.permission_catalog pc on pc.id = rp.permission_id`
- **Direct frontend reads** — `PermissionMatrixViewer.jsx` queries directly.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:58-61` — `supabase.from('permission_catalog').select('name,category')`

### RPC → Frontend
- **`get_app_context`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:139` — `await supabase.schema('public').rpc('get_app_context')`
- **`get_my_permissions`** → `AuthContext.js`
  - Evidence: `apps/web/src/contexts/AuthContext.js:276` — `await supabase.schema('public').rpc('get_my_permissions')`
- **Direct `.from('permission_catalog')`** → `PermissionMatrixViewer.jsx`
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:59` — direct query

### Frontend → Render
- **AuthContext.js** — permission names stored in `canonicalPermissions` array.
  - Evidence: `apps/web/src/contexts/AuthContext.js:73` — `const [canonicalPermissions, setCanonicalPermissions] = useState([])`
- **usePermissions.js** — `hasPermission(perm)` checks against permission names.
  - Evidence: `apps/web/src/hooks/usePermissions.js:38` — `permissions` from `useAuth()`
- **PermissionMatrixViewer.jsx** — renders permission names as matrix rows.
  - Evidence: `apps/web/src/components/Admin/PermissionMatrixViewer.jsx:63-64` — `setCatalogPermissions(permList)` rendered as matrix rows

**Verdict: CONNECTED** ✅

---

## Table 13: feature_permission_requirements — CONNECTED

### DB → RPC
- **`can_access_feature`** — reads `public.feature_permission_requirements` for feature+action permission check.
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:55-56` — `SELECT COUNT(*) ... FROM public.feature_permission_requirements WHERE feature_id = v_feature_id AND action = p_action`
  - Evidence: `supabase/migrations/20260728000003_feature_entitlement_surface.sql:64` — `FROM public.feature_permission_requirements fpr`
- **Original `can_access_feature` (baseline)** — also reads this table.
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:1344` — `from public.feature_permission_requirements fpr`

### RPC → Frontend
- **`can_access_feature`** → `useCanAccessFeature` hook
  - Evidence: `apps/web/src/hooks/useFeatureAccess.js:45-47` — `await supabase.rpc('can_access_feature', { p_feature_key: featureKey, p_action: action })`
- **`can_access_feature`** → `useFeatureFlagChecker` hook
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:132-134` — `await supabase.rpc('can_access_feature', { p_feature_key: flag, p_action: 'view' })`

### Frontend → Render
- **useFeatureFlag.js** — `accessEnabled` from `useCanAccessFeature` gates feature visibility.
  - Evidence: `apps/web/src/hooks/useFeatureFlag.js:46-48` — `if (!accessLoading && accessEnabled === false) { return false; }`
- **FeatureGate.jsx** — uses `useFeatureFlag` to conditionally render children.
  - Evidence: `apps/web/src/components/shared/FeatureGate.jsx:36-37` — `useFeatureFlag` result controls render
- **useSidebarNavigation.js** — uses `useFeatureFlagChecker` for sidebar item visibility.
  - Evidence: `apps/web/src/hooks/useSidebarNavigation.js:267-268` — `useFeatureFlagChecker` / `usePermissions`

**Verdict: CONNECTED** ✅

---

## Table 14: role_assignment_log — ORPHAN

### DB → RPC (WRITE ONLY)
- **`assign_platform_role`** — writes to `public.role_assignment_log` (INSERT).
  - Evidence: `supabase/migrations/20260731_100000_v1_add_missing_platform_roles.sql:160` — `INSERT INTO public.role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)`
- **`assign_tenant_role` (baseline)** — writes to `public.role_assignment_log` (INSERT).
  - Evidence: `supabase/migrations/20260728000000_canonical_public_baseline_pre.sql:1267` — `INSERT INTO role_assignment_log (tenant_id, target_user_id, assigned_role, previous_role, assigned_by, assignment_type, reason)`

### RPC → Frontend (READ)
- **No read RPC exists.** Searched all SQL migrations and function definitions for `SELECT ... FROM role_assignment_log` — no matches found in any RPC function body.
  - Evidence: grep for `SELECT.*FROM.*role_assignment_log` across `supabase/` returned zero matches in function definitions (only in test files `test_audit_log.sql:400,406` which are test assertions, not production RPCs).
- **No frontend component reads this table.** Searched all `.js`/`.jsx`/`.ts`/`.tsx` files for `role_assignment_log` — zero matches in `apps/web/src/`.
  - Evidence: grep for `role_assignment_log` in `apps/web/src/` returned "No matches found."

### Frontend → Render
- **None.** No UI exists to view the role assignment audit log.

**Verdict: ORPHAN** ❌ — Written to by `assign_platform_role` and `assign_tenant_role` but never read by any RPC or rendered by any frontend component. Violates `b2f_rule__no_orphan_requirements`.

---

## Rulebook Citations

- **b2f_rule__bidirectional_trace**: Every DB table must have a traceable path DB → RPC → Frontend → Render. 13 of 14 tables satisfy this. `role_assignment_log` fails — it has a write path but no read path.
- **b2f_rule__evidence_citation**: Every trace in this report cites specific `file:line` evidence for the DB read, RPC call, frontend component, and render location.
- **b2f_rule__no_orphan_requirements**: `role_assignment_log` is an ORPHAN — data is written but never consumed by the frontend. A read RPC (e.g., `get_role_assignment_log`) and a frontend audit log viewer component are needed to close this gap.

---

## Recommendations

1. **Create `get_role_assignment_log` RPC** — a SECURITY DEFINER function that reads from `role_assignment_log` with admin permission checks, returning paginated audit entries.
2. **Create `RoleAssignmentLogPage.jsx`** — a platform admin component that calls the new RPC and renders the audit trail table with columns: timestamp, actor, target user, role, assignment type, reason.
3. **Wire the route** — add `/platform/audit/role-assignments` to `AdminRoutes.jsx` with `platform.users.manage` permission gate.
