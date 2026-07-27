-- Object Disposition Inventory Generator
-- Run this against the target schema to produce a complete disposition inventory.
-- Output can be exported as CSV or copied into markdown.

WITH table_inventory AS (
  SELECT
    c.relname AS object_name,
    'table' AS object_type,
    CASE c.relkind
      WHEN 'r' THEN 'ordinary table'
      WHEN 'v' THEN 'view'
      WHEN 'm' THEN 'materialized view'
      ELSE c.relkind::text
    END AS kind,
    c.relrowsecurity AS rls_enabled,
    COALESCE(bool_or(a.attname = 'tenant_id'), false) AS has_tenant_id,
    COALESCE(bool_or(a.attname = 'id'), false) AS has_id,
    COUNT(a.attname) FILTER (WHERE a.attnum > 0 AND NOT a.attisdropped) AS column_count,
    CASE
      WHEN c.relname IN ('_migration_staging','_phase_d_cutover_manifest') THEN 'internal_migration_tooling'
      WHEN c.relname IN ('role_catalog','permission_catalog','role_permissions','feature_catalog','feature_permission_requirements','packages','package_features','api_versions','auth_config','consent_versions','platform_permission_bundles') THEN 'global_catalog_migrate_unchanged'
      WHEN c.relname IN ('tenants','tenant_entitlements','platform_memberships','tenant_memberships','invitations','onboarding_sessions') THEN 'membership_redesigned'
      WHEN c.relname = 'profiles' THEN 'identity_redesigned'
      WHEN c.relname LIKE '%_audit%' OR c.relname LIKE '%_log%' OR c.relname IN ('security_events','breach_access_audit','data_protection_officers','super_admin_role_changes') THEN 'audit_or_security_migrate'
      WHEN c.relname LIKE 'auth_%' OR c.relname IN ('failed_login_attempts','account_deletion_requests') THEN 'managed_externally_or_identity_lifecycle'
      WHEN COALESCE(bool_or(a.attname = 'tenant_id'), false) THEN 'tenant_scoped_migrate'
      ELSE 'review_required'
    END AS proposed_disposition,
    CASE
      WHEN c.relname IN ('profiles','tenant_memberships','platform_memberships') THEN 'no_direct_role_columns'
      WHEN COALESCE(bool_or(a.attname = 'tenant_id'), false) THEN 'tenant_id NOT NULL FK to tenants'
      ELSE NULL
    END AS validation_rule
  FROM pg_class c
  JOIN pg_namespace n ON n.oid = c.relnamespace
  LEFT JOIN pg_attribute a ON a.attrelid = c.oid
  WHERE n.nspname = 'public'
    AND c.relkind IN ('r','v','m')
  GROUP BY c.oid, c.relname, c.relkind, c.relrowsecurity
),
function_inventory AS (
  SELECT
    p.proname AS object_name,
    'function' AS object_type,
    CASE WHEN p.prosecdef THEN 'SECURITY DEFINER' ELSE 'non-SECURITY DEFINER' END AS kind,
    false AS rls_enabled,
    false AS has_tenant_id,
    false AS has_id,
    0 AS column_count,
    CASE
      WHEN p.proname IN ('get_app_context','has_platform_permission','has_tenant_permission','can_access_feature','authorize','is_platform_admin','is_admin_like') THEN 'canonical_authorization_migrate_unchanged'
      WHEN p.proname IN ('derive_legacy_role','sync_profile_role','admin_set_user_role_legacy','set_user_role_legacy') THEN 'retire'
      WHEN p.prosecdef THEN 'protected_rpc_review_search_path'
      ELSE 'api_rpc_review'
    END AS proposed_disposition,
    CASE
      WHEN p.prosecdef THEN 'SET search_path TO ''public'', ''auth'', ''extensions'', ''pg_temp'''
      ELSE NULL
    END AS validation_rule
  FROM pg_proc p
  JOIN pg_namespace n ON n.oid = p.pronamespace
  WHERE n.nspname = 'public'
    AND p.prokind = 'f'
)
SELECT
  object_name,
  object_type,
  kind,
  rls_enabled,
  has_tenant_id,
  has_id,
  column_count,
  proposed_disposition,
  validation_rule
FROM table_inventory
UNION ALL
SELECT
  object_name,
  object_type,
  kind,
  rls_enabled,
  has_tenant_id,
  has_id,
  column_count,
  proposed_disposition,
  validation_rule
FROM function_inventory
ORDER BY object_type, object_name;
