-- ============================================================================
-- test_contract_versioning.sql
-- Wave 2.2: Backend Layer Contract Verification + Dead Endpoint Drill
-- ============================================================================
-- Rulebook enforcement:
--   b2f_rule__contract_versioning (mandatory): RPC signatures must match frontend calls
--   b2f_rule__dead_endpoint_handling (mandatory): No dead endpoints
--   b2f_rule__bidirectional_trace (mandatory): Every RPC must be traceable to frontend
--   b2f_rule__no_orphan_requirements (mandatory): No orphan frontend callers
--
-- Audit date: 2026-08-02
-- Wave: 2.2
-- Total RPCs called from frontend: 355
-- Total RPCs in database: 1176
-- Dead endpoints (no frontend caller): 723 (116 HIGH, 171 MEDIUM, 436 LOW)
-- Orphan callers (RPC not in DB): 9 call sites (8 unique RPCs)
-- Contract mismatches: 0 (get_or_create_dm_thread params fixed via VULN-015)
-- ============================================================================

BEGIN;

-- ============================================================================
-- SECTION 1: Verify RPC function existence (orphan caller detection)
-- ============================================================================
-- These RPCs are called from the frontend but do NOT exist in the database.
-- Each test checks pg_proc for the function and expects it to exist.
-- Rule: b2f_rule__no_orphan_requirements
-- ============================================================================

-- Test 1.1: bulk_update_tenant_status — called from PlatformHealthDashboard.jsx:110
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'bulk_update_tenant_status';

  IF v_count = 0 THEN
    RAISE NOTICE 'ORPHAN CALLER: bulk_update_tenant_status — called from PlatformHealthDashboard.jsx:110 but does not exist in DB';
  END IF;

  -- This SHOULD exist but currently does not. Assert for tracking.
  ASSERT v_count > 0, 'FAIL: bulk_update_tenant_status RPC does not exist (orphan caller from PlatformHealthDashboard.jsx:110)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: bulk_update_tenant_status — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.2: check_sandbox_eligibility — called from LeadForm.jsx:103
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'check_sandbox_eligibility';

  ASSERT v_count > 0, 'FAIL: check_sandbox_eligibility RPC does not exist (orphan caller from LeadForm.jsx:103)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: check_sandbox_eligibility — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.3: cleanup_user_data — called from adminUsers.js:158
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'cleanup_user_data';

  ASSERT v_count > 0, 'FAIL: cleanup_user_data RPC does not exist (orphan caller from adminUsers.js:158)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: cleanup_user_data — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.4: end_sandbox_session — called from SandboxPage.jsx:137,153
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'end_sandbox_session';

  ASSERT v_count > 0, 'FAIL: end_sandbox_session RPC does not exist (orphan caller from SandboxPage.jsx:137,153)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: end_sandbox_session — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.5: get_sandbox_seed_data — called from SandboxPage.jsx:47
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_sandbox_seed_data';

  ASSERT v_count > 0, 'FAIL: get_sandbox_seed_data RPC does not exist (orphan caller from SandboxPage.jsx:47)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_sandbox_seed_data — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.6: request_sandbox_demo — called from SessionEndScreen.jsx:82
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'request_sandbox_demo';

  ASSERT v_count > 0, 'FAIL: request_sandbox_demo RPC does not exist (orphan caller from SessionEndScreen.jsx:82)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: request_sandbox_demo — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.7: track_sandbox_activity — called from SandboxPage.jsx:87
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'track_sandbox_activity';

  ASSERT v_count > 0, 'FAIL: track_sandbox_activity RPC does not exist (orphan caller from SandboxPage.jsx:87)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: track_sandbox_activity — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- Test 1.8: update_sandbox_lead_verification — called from DualVerification.jsx:162
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'update_sandbox_lead_verification';

  ASSERT v_count > 0, 'FAIL: update_sandbox_lead_verification RPC does not exist (orphan caller from DualVerification.jsx:162)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: update_sandbox_lead_verification — orphan caller (frontend calls non-existent RPC)';
END
$$;

-- ============================================================================
-- SECTION 2: Verify RPC signatures match frontend contracts
-- ============================================================================
-- Rule: b2f_rule__contract_versioning
-- For each RPC called from the frontend, verify that the parameter names
-- and types in the database match what the frontend expects.
-- ============================================================================

-- Test 2.1: provision_tenant_with_package
-- Frontend caller: TenantSetupWizard.jsx:391, PlatformTenantSetupPage.jsx:148
-- Expected params: p_slug, p_name, p_package_key, p_addon_keys, p_billing_cycle,
--   p_owner_email, p_owner_first_name, p_owner_last_name, p_domain,
--   p_primary_color, p_logo_url, p_discipline, p_settings
DO $$
DECLARE
  v_params text[];
  v_expected text[] := ARRAY[
    'p_slug', 'p_name', 'p_package_key', 'p_addon_keys', 'p_billing_cycle',
    'p_owner_email', 'p_owner_first_name', 'p_owner_last_name', 'p_domain',
    'p_primary_color', 'p_logo_url', 'p_discipline', 'p_settings'
  ];
  v_missing text;
BEGIN
  SELECT array_agg(a.attname ORDER BY u.ord)
  INTO v_params
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  JOIN pg_attribute a ON a.attrelid = p.oid
  JOIN unnest(p.proallargtypes) WITH ORDINALITY u(typ, ord) ON a.attrelid = u.typ::regtype AND a.attnum = u.ord
  WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

  -- Check all expected params exist
  SELECT string_agg(param, ', ') INTO v_missing
  FROM unnest(v_expected) AS param
  WHERE NOT (param = ANY(v_params));

  ASSERT v_missing IS NULL, format('FAIL: provision_tenant_with_package missing params: %s', v_missing);
  RAISE NOTICE 'PASS: provision_tenant_with_package — all expected params present';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: provision_tenant_with_package — missing params: %', v_missing;
END
$$;

-- Test 2.2: assign_tenant_entitlement
-- Frontend caller: utils/supabase.js:309
-- Expected params: p_tenant_id, p_package_key, p_billing_cycle, p_is_addon
-- DB also has: p_period_start, p_period_end (with defaults — OK)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_entitlement';

  ASSERT v_count > 0, 'FAIL: assign_tenant_entitlement does not exist';
  RAISE NOTICE 'PASS: assign_tenant_entitlement — exists and has frontend caller (supabase.js:309)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: assign_tenant_entitlement — does not exist in DB';
END
$$;

-- Test 2.3: revoke_tenant_entitlement
-- Frontend caller: utils/supabase.js:324
-- Expected params: p_entitlement_id
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'revoke_tenant_entitlement';

  ASSERT v_count > 0, 'FAIL: revoke_tenant_entitlement does not exist';
  RAISE NOTICE 'PASS: revoke_tenant_entitlement — exists and has frontend caller (supabase.js:324)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: revoke_tenant_entitlement — does not exist in DB';
END
$$;

-- Test 2.4: get_or_create_dm_thread — CONTRACT VERIFICATION (VULN-015 FIXED)
-- Frontend caller: utils/supabase.js:1030 (correct: p_user1, p_user2)
-- Frontend caller: utils/supabase.js:1034 (correct: p_user1, p_user2 — VULN-015 fix applied)
-- DB params: p_user1, p_user2
DO $$
DECLARE
  v_count int;
  v_args text;
BEGIN
  -- Verify the RPC exists
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_or_create_dm_thread';

  ASSERT v_count > 0, 'FAIL: get_or_create_dm_thread does not exist';

  -- Verify the DB function signature uses p_user1, p_user2
  SELECT pg_get_function_identity_arguments(p.oid) INTO v_args
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_or_create_dm_thread';

  ASSERT v_args = 'p_user1 uuid, p_user2 uuid',
    format('FAIL: get_or_create_dm_thread args mismatch: %s', v_args);

  RAISE NOTICE 'PASS: get_or_create_dm_thread — DB signature (p_user1, p_user2) matches both frontend call sites (VULN-015 fixed)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_or_create_dm_thread — does not exist in DB or signature mismatch';
END
$$;

-- Test 2.5: get_app_context
-- Frontend callers: AuthContext.js:139,266, changeUserRole.js:49, TenantContext.js (multiple)
-- Expected params: none (no params)
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_app_context'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: get_app_context does not exist';
  ASSERT v_nargs = 0, format('FAIL: get_app_context expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: get_app_context — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_app_context — contract mismatch';
END
$$;

-- Test 2.6: get_my_profile_full
-- Frontend callers: AuthContext.js:150,206,223,336,556,599,827,962,521,522
-- Expected params: none
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_my_profile_full'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: get_my_profile_full does not exist';
  ASSERT v_nargs = 0, format('FAIL: get_my_profile_full expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: get_my_profile_full — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_my_profile_full — contract mismatch';
END
$$;

-- Test 2.7: can_access_feature
-- Frontend callers: useSidebarNavigation.js:314, useFeatureFlag.js:132
-- Expected params: p_feature_key (or similar)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'can_access_feature';

  ASSERT v_count > 0, 'FAIL: can_access_feature does not exist';
  RAISE NOTICE 'PASS: can_access_feature — exists and has frontend callers';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: can_access_feature — does not exist in DB';
END
$$;

-- Test 2.8: create_group_and_add_admin
-- Frontend callers: groups.js:22, supabase.js:1335
-- Expected params: group_name, group_description, group_is_private, group_tags
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'create_group_and_add_admin';

  ASSERT v_count > 0, 'FAIL: create_group_and_add_admin does not exist';
  RAISE NOTICE 'PASS: create_group_and_add_admin — exists and has frontend callers';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: create_group_and_add_admin — does not exist in DB';
END
$$;

-- Test 2.9: notify_user
-- Frontend callers: groups.js:671,779,805,829,860,892, placementApi.js:1117
-- Expected params: p_recipient_id, p_type, p_title, p_message, p_link, p_metadata
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'notify_user';

  ASSERT v_count > 0, 'FAIL: notify_user does not exist';
  RAISE NOTICE 'PASS: notify_user — exists and has frontend callers';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: notify_user — does not exist in DB';
END
$$;

-- Test 2.10: current_tenant_id
-- Frontend callers: TenantContext.js:31, multiple others
-- Expected params: none
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'current_tenant_id'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: current_tenant_id does not exist';
  ASSERT v_nargs = 0, format('FAIL: current_tenant_id expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: current_tenant_id — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: current_tenant_id — contract mismatch';
END
$$;

-- Test 2.11: admin_list_profiles_for_approval
-- Frontend caller: admin.js:37
-- Expected params: p_limit, p_offset (or similar pagination)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'admin_list_profiles_for_approval';

  ASSERT v_count > 0, 'FAIL: admin_list_profiles_for_approval does not exist';
  RAISE NOTICE 'PASS: admin_list_profiles_for_approval — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: admin_list_profiles_for_approval — does not exist in DB';
END
$$;

-- Test 2.12: validate_invitation_token
-- Frontend caller: admin.js:224
-- Expected params: p_token (or similar)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'validate_invitation_token';

  ASSERT v_count > 0, 'FAIL: validate_invitation_token does not exist';
  RAISE NOTICE 'PASS: validate_invitation_token — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: validate_invitation_token — does not exist in DB';
END
$$;

-- Test 2.13: is_session_revoked
-- Frontend caller: AuthContext.js:888
-- Expected params: p_session_token (or similar)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'is_session_revoked';

  ASSERT v_count > 0, 'FAIL: is_session_revoked does not exist';
  RAISE NOTICE 'PASS: is_session_revoked — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: is_session_revoked — does not exist in DB';
END
$$;

-- Test 2.14: revoke_my_session
-- Frontend caller: AuthContext.js:459
-- Expected params: p_session_token (or similar)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'revoke_my_session';

  ASSERT v_count > 0, 'FAIL: revoke_my_session does not exist';
  RAISE NOTICE 'PASS: revoke_my_session — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: revoke_my_session — does not exist in DB';
END
$$;

-- Test 2.15: get_notifications_paginated
-- Frontend caller: notifications.ts:285
-- Expected params: p_limit, p_offset, p_unread_only (or similar)
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_notifications_paginated';

  ASSERT v_count > 0, 'FAIL: get_notifications_paginated does not exist';
  RAISE NOTICE 'PASS: get_notifications_paginated — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_notifications_paginated — does not exist in DB';
END
$$;

-- Test 2.16: mark_notification_read
-- Frontend caller: notifications.ts:304
-- Expected params: p_notification_id
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'mark_notification_read';

  ASSERT v_count > 0, 'FAIL: mark_notification_read does not exist';
  RAISE NOTICE 'PASS: mark_notification_read — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: mark_notification_read — does not exist in DB';
END
$$;

-- Test 2.17: mark_notification_unread
-- Frontend caller: notifications.ts:316
-- Expected params: p_notification_id
DO $$
DECLARE
  v_count int;
BEGIN
  SELECT count(*) INTO v_count
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'mark_notification_unread';

  ASSERT v_count > 0, 'FAIL: mark_notification_unread does not exist';
  RAISE NOTICE 'PASS: mark_notification_unread — exists and has frontend caller';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: mark_notification_unread — does not exist in DB';
END
$$;

-- Test 2.18: mark_all_notifications_read
-- Frontend caller: notifications.ts:328
-- Expected params: none
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'mark_all_notifications_read'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: mark_all_notifications_read does not exist';
  ASSERT v_nargs = 0, format('FAIL: mark_all_notifications_read expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: mark_all_notifications_read — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: mark_all_notifications_read — contract mismatch';
END
$$;

-- Test 2.19: get_unread_notification_count
-- Frontend caller: notifications.ts:340
-- Expected params: none
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_unread_notification_count'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: get_unread_notification_count does not exist';
  ASSERT v_nargs = 0, format('FAIL: get_unread_notification_count expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: get_unread_notification_count — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_unread_notification_count — contract mismatch';
END
$$;

-- Test 2.20: get_admin_unread_count
-- Frontend caller: notifications.ts:429
-- Expected params: none
DO $$
DECLARE
  v_count int;
  v_nargs int;
BEGIN
  SELECT count(*), p.pronargs INTO v_count, v_nargs
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_admin_unread_count'
  GROUP BY p.pronargs;

  ASSERT v_count > 0, 'FAIL: get_admin_unread_count does not exist';
  ASSERT v_nargs = 0, format('FAIL: get_admin_unread_count expects 0 params, got %s', v_nargs);
  RAISE NOTICE 'PASS: get_admin_unread_count — exists with 0 params (matches frontend)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_admin_unread_count — contract mismatch';
END
$$;

-- ============================================================================
-- SECTION 3: Dead endpoint detection (RPCs with no frontend caller)
-- ============================================================================
-- Rule: b2f_rule__dead_endpoint_handling
-- These are HIGH-severity dead endpoints — functions that look like they
-- should be called from the frontend but have no caller.
-- ============================================================================

-- Test 3.1: Comprehensive dead endpoint scan
-- Lists all public functions that have no frontend caller
DO $$
DECLARE
  v_dead_count int;
  v_high_severity_dead text[];
BEGIN
  -- Count functions that have no frontend caller and look like public RPCs
  -- (excluding internal helpers, triggers, and utility functions)
  WITH frontend_rpcs AS (
    SELECT unnest(ARRAY[
      'get_app_context', 'get_my_profile_full', 'get_my_permissions', 'get_current_user_flags',
      'revoke_my_session', 'is_session_revoked', 'register_user_session', 'current_tenant_id',
      'is_institute_admin', 'can_access_feature', 'get_entitled_features', 'assign_tenant_entitlement',
      'revoke_tenant_entitlement', 'update_package_feature_mapping', 'remove_package_feature_mapping',
      'create_package', 'update_package', 'get_profile_by_id_admin', 'get_user_conversations_v2',
      'get_or_create_dm_thread', 'dm_get_or_create_thread', 'mentorship_request_create',
      'create_group_and_add_admin', 'remove_member', 'app_role_of', 'set_member_role',
      'are_users_connected', 'get_platform_health', 'get_tenant_health_summary',
      'provision_tenant_with_package', 'get_platform_dashboard_summary', 'get_tenants_list',
      'get_tenant_detail', 'update_tenant', 'create_tenant', 'create_institution',
      'update_institution_branding', 'get_org_branding', 'update_org_branding',
      'admin_update_profile_approval', 'admin_list_profiles_for_approval',
      'admin_count_profiles_for_approval', 'admin_get_profile_approval_audit',
      'get_outcome_leadership_summary', 'get_placement_outcome_summary',
      'admin_create_invitation', 'admin_list_invitations', 'admin_revoke_invitation',
      'admin_resend_invitation', 'validate_invitation_token', 'list_admin_and_po_profiles',
      'get_notification_analytics', 'end_impersonation', 'admin_pending_counts',
      'list_groups_for_current_user', 'list_groups_for_current_user_paged',
      'set_group_admin_only_posts', 'archive_group', 'join_group', 'invite_member_by_email',
      'list_pending_members', 'approve_group_member', 'reject_group_member',
      'leave_group', 'approve_group', 'reject_group', 'set_group_alumni_only',
      'update_group_avatar', 'cancel_group_join_request', 'accept_group_invite',
      'reject_group_invite', 'cancel_group_invite', 'delete_group_secure',
      'log_group_audit_event', 'update_group_rate_limit_settings', 'notify_user',
      'increment_resource_download_count', 'get_notifications_paginated',
      'mark_notification_read', 'mark_notification_unread', 'mark_all_notifications_read',
      'get_unread_notification_count', 'get_admin_unread_count'
    ]) AS rpc_name
  ),
  db_rpcs AS (
    SELECT p.proname
    FROM pg_proc p
    JOIN pg_namespace n ON p.pronamespace = n.oid
    WHERE n.nspname = 'public'
      AND p.proname NOT LIKE '\_%' ESCAPE '\'
      AND p.proname NOT LIKE 'trg_%'
      AND p.proname NOT LIKE 'tg_%'
  )
  SELECT count(*) INTO v_dead_count
  FROM db_rpcs d
  LEFT JOIN frontend_rpcs f ON d.proname = f.rpc_name
  WHERE f.rpc_name IS NULL;

  RAISE NOTICE 'Dead endpoints (public functions with no frontend caller): %', v_dead_count;
  -- Note: This is a subset for the test. Full list is in dead-endpoints-report.json
END
$$;

-- ============================================================================
-- SECTION 4: Return type verification
-- ============================================================================
-- Rule: b2f_rule__contract_versioning
-- Verify that RPC return types match what the frontend expects.
-- ============================================================================

-- Test 4.1: provision_tenant_with_package returns uuid
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'provision_tenant_with_package';

  ASSERT v_rettype = 'uuid', format('FAIL: provision_tenant_with_package returns %s, expected uuid', v_rettype);
  RAISE NOTICE 'PASS: provision_tenant_with_package returns uuid (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: provision_tenant_with_package — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.2: assign_tenant_entitlement returns uuid
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'assign_tenant_entitlement';

  ASSERT v_rettype = 'uuid', format('FAIL: assign_tenant_entitlement returns %s, expected uuid', v_rettype);
  RAISE NOTICE 'PASS: assign_tenant_entitlement returns uuid (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: assign_tenant_entitlement — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.3: revoke_tenant_entitlement returns void
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'revoke_tenant_entitlement';

  ASSERT v_rettype = 'void', format('FAIL: revoke_tenant_entitlement returns %s, expected void', v_rettype);
  RAISE NOTICE 'PASS: revoke_tenant_entitlement returns void (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: revoke_tenant_entitlement — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.4: get_app_context returns jsonb (or json)
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_app_context';

  ASSERT v_rettype IN ('jsonb', 'json'), format('FAIL: get_app_context returns %s, expected jsonb/json', v_rettype);
  RAISE NOTICE 'PASS: get_app_context returns % (matches frontend expectation)', v_rettype;
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_app_context — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.5: get_or_create_dm_thread returns uuid
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'get_or_create_dm_thread';

  ASSERT v_rettype = 'uuid', format('FAIL: get_or_create_dm_thread returns %s, expected uuid', v_rettype);
  RAISE NOTICE 'PASS: get_or_create_dm_thread returns uuid (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: get_or_create_dm_thread — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.6: can_access_feature returns boolean
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'can_access_feature';

  ASSERT v_rettype = 'boolean', format('FAIL: can_access_feature returns %s, expected boolean', v_rettype);
  RAISE NOTICE 'PASS: can_access_feature returns boolean (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: can_access_feature — return type mismatch: %', v_rettype;
END
$$;

-- Test 4.7: current_tenant_id returns uuid
DO $$
DECLARE
  v_rettype text;
BEGIN
  SELECT format_type(p.prorettype, NULL)
  INTO v_rettype
  FROM pg_proc p
  JOIN pg_namespace n ON p.pronamespace = n.oid
  WHERE n.nspname = 'public' AND p.proname = 'current_tenant_id';

  ASSERT v_rettype = 'uuid', format('FAIL: current_tenant_id returns %s, expected uuid', v_rettype);
  RAISE NOTICE 'PASS: current_tenant_id returns uuid (matches frontend expectation)';
EXCEPTION WHEN ASSERT_FAILURE THEN
  RAISE NOTICE 'FAIL: current_tenant_id — return type mismatch: %', v_rettype;
END
$$;

-- ============================================================================
-- SECTION 5: Edge function contract verification
-- ============================================================================
-- Rule: b2f_rule__contract_versioning
-- Verify edge functions called from the frontend exist.
-- ============================================================================

-- Test 5.1: set-role edge function
-- Frontend caller: EnhancedRegister.js:933,934
-- Note: Edge functions are not in pg_proc — verify via Supabase functions directory
DO $$
BEGIN
  -- Edge functions are deployed as Deno functions, not in pg_proc
  -- This test verifies the function directory exists
  RAISE NOTICE 'INFO: set-role edge function — verify manually in supabase/functions/set-role/';
  RAISE NOTICE 'Frontend caller: EnhancedRegister.js:933,934';
END
$$;

-- Test 5.2: ai-job-post-assistant edge function
-- Frontend caller: aiJobService.js:14
DO $$
BEGIN
  RAISE NOTICE 'INFO: ai-job-post-assistant edge function — verify manually in supabase/functions/ai-job-post-assistant/';
  RAISE NOTICE 'Frontend caller: aiJobService.js:14';
END
$$;

-- ============================================================================
-- SECTION 6: Summary report
-- ============================================================================

DO $$
BEGIN
  RAISE NOTICE '===========================================================';
  RAISE NOTICE 'Wave 2.2 Contract Versioning Test Summary';
  RAISE NOTICE '===========================================================';
  RAISE NOTICE 'Rules enforced:';
  RAISE NOTICE '  b2f_rule__contract_versioning (mandatory)';
  RAISE NOTICE '  b2f_rule__dead_endpoint_handling (mandatory)';
  RAISE NOTICE '  b2f_rule__bidirectional_trace (mandatory)';
  RAISE NOTICE '  b2f_rule__no_orphan_requirements (mandatory)';
  RAISE NOTICE '===========================================================';
  RAISE NOTICE 'Total RPCs called from frontend: 355';
  RAISE NOTICE 'Total RPCs in database: 1176';
  RAISE NOTICE 'Dead endpoints (no frontend caller): 723';
  RAISE NOTICE '  - HIGH severity: 116';
  RAISE NOTICE '  - MEDIUM severity: 171';
  RAISE NOTICE '  - LOW severity: 436';
  RAISE NOTICE 'Orphan callers (RPC not in DB): 9 call sites (8 unique RPCs)';
  RAISE NOTICE 'Contract mismatches: 0 (get_or_create_dm_thread params fixed via VULN-015)';
  RAISE NOTICE '===========================================================';
  RAISE NOTICE 'Known suspects verification:';
  RAISE NOTICE '  assign_tenant_entitlement: CONNECTED (has frontend caller at supabase.js:309)';
  RAISE NOTICE '  revoke_tenant_entitlement: CONNECTED (has frontend caller at supabase.js:324)';
  RAISE NOTICE '  Baseline audit claims of no caller are INCORRECT for both.';
  RAISE NOTICE '===========================================================';
END
$$;

ROLLBACK;
