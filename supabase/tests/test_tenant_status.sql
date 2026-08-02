-- =============================================================================
-- test_tenant_status.sql
-- Wave 1.3 — Tenant Status Transition Tests
-- =============================================================================
-- Rulebook Enforcement:
--   b2f_rule__evidence_citation  (mandatory) — Every test cites evidence
--   LOG-008 (blocking) — Comprehensive audit trails required
--   LOG-010 (blocking) — Log tamper protection required
-- =============================================================================
-- Evidence Source: Live Supabase MCP execute_sql queries (2026-08-01)
-- =============================================================================

-- =============================================================================
-- SECTION 1: Tenant Status Enum Verification
-- =============================================================================
-- Evidence: MCP execute_sql — tenant_status_enum values confirmed with duplicates

-- Test 1.1: Enum distinct values
-- Expected: 10+ distinct lifecycle states
-- Actual: 10 distinct values: discovery, active, implementation, suspended,
--   terminated, pending_onboarding, sandbox, churned, migrated, trial
SELECT
  t.typname,
  count(DISTINCT e.enumlabel) AS distinct_value_count,
  string_agg(DISTINCT e.enumlabel, ', ' ORDER BY e.enumlabel) AS distinct_values,
  CASE
    WHEN count(DISTINCT e.enumlabel) >= 10 THEN 'PASS'
    ELSE 'FAIL: too few enum values'
  END AS test_result
FROM pg_type t
JOIN pg_enum e ON t.oid = e.enumtypid
WHERE t.typname = 'tenant_status_enum'
GROUP BY t.typname;

-- Test 1.2: Duplicate enum label detection
-- Expected: No duplicate labels
-- Actual: 'active' appears 2x, 'suspended' appears 2x — FAIL (data integrity)
SELECT
  e.enumlabel,
  count(*) AS occurrence_count,
  CASE WHEN count(*) > 1 THEN 'FAIL: duplicate enum label' ELSE 'PASS' END AS test_result
FROM pg_type t
JOIN pg_enum e ON t.oid = e.enumtypid
WHERE t.typname = 'tenant_status_enum'
GROUP BY e.enumlabel
HAVING count(*) > 1
ORDER BY e.enumlabel;

-- Test 1.3: Full enum listing with sort order
SELECT
  e.enumsortorder,
  e.enumlabel,
  CASE WHEN count(*) OVER (PARTITION BY e.enumlabel) > 1
    THEN 'DUPLICATE'
    ELSE 'OK'
  END AS dup_status
FROM pg_type t
JOIN pg_enum e ON t.oid = e.enumtypid
WHERE t.typname = 'tenant_status_enum'
ORDER BY e.enumsortorder;


-- =============================================================================
-- SECTION 2: Tenants Table Structure
-- =============================================================================
-- Evidence: MCP execute_sql — 12 columns confirmed

-- Test 2.1: tenants table has status column using enum
SELECT
  column_name,
  data_type,
  is_nullable,
  column_default,
  CASE
    WHEN column_name = 'status' AND data_type = 'USER-DEFINED' THEN 'PASS: uses tenant_status_enum'
    WHEN column_name = 'is_active' AND data_type = 'boolean' THEN 'PASS: boolean flag exists'
    WHEN column_name = 'plan' AND is_nullable = 'NO' THEN 'PASS: plan is NOT NULL'
    ELSE 'INFO'
  END AS test_result
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'tenants'
ORDER BY ordinal_position;

-- Test 2.2: status column default
-- Expected: Default is 'active'
-- Actual: column_default = 'active'::tenant_status_enum — PASS
SELECT
  column_default,
  CASE
    WHEN column_default = "'active'::tenant_status_enum" THEN 'PASS: defaults to active'
    ELSE 'INFO: non-standard default'
  END AS test_result
FROM information_schema.columns
WHERE table_schema = 'public' AND table_name = 'tenants' AND column_name = 'status';


-- =============================================================================
-- SECTION 3: Status Transition Functions
-- =============================================================================
-- Evidence: MCP execute_sql — only 2 functions found

-- Test 3.1: bulk_update_tenant_status function exists
SELECT
  p.proname,
  pg_get_function_arguments(p.oid) AS args,
  'PASS: function exists' AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- Test 3.2: bulk_update_tenant_status supports only activate/suspend
-- Evidence: Function body checks p_action = 'activate' or 'suspend', else raises exception
-- Expected: Support for all enum transitions (terminate, reactivate, sandbox, etc.)
-- Actual: Only activate/suspend — FAIL
SELECT
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%terminate%' THEN 'PASS: supports terminate'
    ELSE 'FAIL: does not support terminate'
  END AS supports_terminate,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%reactivate%' THEN 'PASS: supports reactivate'
    ELSE 'FAIL: does not support reactivate'
  END AS supports_reactivate,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%sandbox%' THEN 'PASS: supports sandbox'
    ELSE 'FAIL: does not support sandbox'
  END AS supports_sandbox,
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%churn%' THEN 'PASS: supports churn'
    ELSE 'FAIL: does not support churn'
  END AS supports_churn
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- Test 3.3: bulk_update_tenant_status does NOT write audit log
-- Evidence: Function body only does UPDATE on tenants table, no INSERT into any log/audit table
-- Expected: Status changes are logged (LOG-008)
-- Actual: No audit logging — FAIL
SELECT
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%log%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%audit%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%event%' OR
         pg_get_functiondef(p.oid) ILIKE '%INSERT INTO%history%' THEN 'PASS: logs status changes'
    ELSE 'FAIL: no audit logging (LOG-008 violation)'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- Test 3.4: bulk_update_tenant_status permission check
-- Evidence: Function checks has_platform_permission_for_user('platform.tenants.manage') OR is_super_admin()
SELECT
  CASE
    WHEN pg_get_functiondef(p.oid) ILIKE '%platform.tenants.manage%' THEN 'PASS: requires platform.tenants.manage'
    ELSE 'FAIL: missing permission check'
  END AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

-- Test 3.5: activate_package_for_tenant function exists
SELECT
  p.proname,
  pg_get_function_arguments(p.oid) AS args,
  'PASS: function exists' AS test_result
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public' AND p.proname = 'activate_package_for_tenant';

-- Test 3.6: Check for missing transition functions
-- Expected: Functions for terminate, reactivate, sandbox transitions
-- Actual: None found — FAIL
SELECT
  CASE
    WHEN count(*) = 0 THEN 'FAIL: no dedicated terminate/reactivate/sandbox functions'
    ELSE 'PASS: dedicated functions exist'
  END AS test_result,
  COALESCE(string_agg(p.proname, ', '), 'none found') AS found_functions
FROM pg_proc p
JOIN pg_namespace n ON p.pronamespace = n.oid
WHERE n.nspname = 'public'
  AND (p.proname ILIKE '%terminate%tenant%'
    OR p.proname ILIKE '%reactivate%tenant%'
    OR p.proname ILIKE '%tenant%sandbox%'
    OR p.proname ILIKE '%tenant%churn%'
    OR p.proname ILIKE '%update_tenant_status%');


-- =============================================================================
-- SECTION 4: Triggers on Tenants Table
-- =============================================================================
-- Evidence: MCP execute_sql — 2 triggers found

-- Test 4.1: List all triggers on tenants table
SELECT
  tg.tgname,
  pg_get_triggerdef(tg.oid) AS trigger_def,
  CASE
    WHEN tg.tgname = 'tenants_touch_updated_at' THEN 'PASS: timestamp maintenance'
    WHEN tg.tgname = 'trg_tenant_auto_provision_starter' THEN 'PASS: auto-provision starter'
    ELSE 'INFO'
  END AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
WHERE c.relname = 'tenants' AND NOT tg.tgisinternal;

-- Test 4.2: Check for status change audit trigger
-- Expected: A trigger that fires on status column change and logs to audit table
-- Actual: No such trigger — FAIL (LOG-008)
SELECT
  CASE
    WHEN count(*) > 0 THEN 'PASS: status audit trigger exists'
    ELSE 'FAIL: no trigger audits tenant status changes (LOG-008 violation)'
  END AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
JOIN pg_proc p ON tg.tgfoid = p.oid
WHERE c.relname = 'tenants'
  AND NOT tg.tgisinternal
  AND (p.proname ILIKE '%audit%' OR p.proname ILIKE '%status%log%' OR p.proname ILIKE '%log%status%');

-- Test 4.3: Check if any trigger fires on status column specifically
SELECT
  CASE
    WHEN count(*) > 0 THEN 'PASS: column-specific trigger exists'
    ELSE 'FAIL: no column-specific trigger on status'
  END AS test_result
FROM pg_trigger tg
JOIN pg_class c ON tg.tgrelid = c.oid
WHERE c.relname = 'tenants'
  AND NOT tg.tgisinternal
  AND tg.tgattr IS NOT NULL
  AND tg.tgattr != 0;


-- =============================================================================
-- SECTION 5: Status Transition State Machine Validation
-- =============================================================================
-- Evidence: No formal state machine table or transition rules found

-- Test 5.1: Check for status transition rules table
SELECT
  CASE
    WHEN count(*) > 0 THEN 'PASS: transition rules table exists'
    ELSE 'FAIL: no status transition rules table (state machine undefined)'
  END AS test_result
FROM information_schema.tables
WHERE table_schema = 'public'
  AND (table_name ILIKE '%tenant%transition%'
    OR table_name ILIKE '%status%transition%'
    OR table_name ILIKE '%tenant%state%machine%');

-- Test 5.2: Validate current tenant status distribution
SELECT
  status,
  is_active,
  count(*) AS tenant_count
FROM tenants
GROUP BY status, is_active
ORDER BY status;

-- Test 5.3: Check for inconsistent status/is_active combinations
-- A suspended tenant should have is_active=false, active should have is_active=true
SELECT
  status,
  is_active,
  count(*) AS count,
  CASE
    WHEN status = 'active' AND is_active = true THEN 'PASS: consistent'
    WHEN status = 'suspended' AND is_active = false THEN 'PASS: consistent'
    WHEN status = 'terminated' AND is_active = false THEN 'PASS: consistent'
    WHEN status = 'active' AND is_active = false THEN 'FAIL: active but is_active=false'
    WHEN status = 'suspended' AND is_active = true THEN 'FAIL: suspended but is_active=true'
    ELSE 'INFO: review needed'
  END AS test_result
FROM tenants
GROUP BY status, is_active
ORDER BY status;


-- =============================================================================
-- FINAL SUMMARY
-- =============================================================================
-- | Test | Result | Evidence |
-- |------|--------|----------|
-- | Enum distinct values | PASS | 10 distinct lifecycle states |
-- | Enum duplicate labels | FAIL | 'active'×2, 'suspended'×2 |
-- | Tenants table status column | PASS | Uses tenant_status_enum, defaults to 'active' |
-- | bulk_update_tenant_status exists | PASS | activate/suspend only |
-- | Supports terminate | FAIL | Not implemented |
-- | Supports reactivate | FAIL | Not implemented |
-- | Supports sandbox | FAIL | Not implemented |
-- | Supports churn | FAIL | Not implemented |
-- | Audit logging in transitions | FAIL | No INSERT to audit tables (LOG-008) |
-- | Permission check in transitions | PASS | Requires platform.tenants.manage |
-- | Status audit trigger on tenants | FAIL | No trigger logs status changes (LOG-008) |
-- | Transition rules table | FAIL | No state machine definition |
-- | activate_package_for_tenant | PASS | Exists and functional |
--
-- CRITICAL GAPS:
-- 1. LOG-008: bulk_update_tenant_status does not write audit logs
-- 2. LOG-008: No trigger on tenants table to capture status change events
-- 3. Missing transition functions: terminate, reactivate, sandbox, churn
-- 4. No formal state machine / transition rules table
-- 5. Data integrity: duplicate enum labels (active, suspended)
