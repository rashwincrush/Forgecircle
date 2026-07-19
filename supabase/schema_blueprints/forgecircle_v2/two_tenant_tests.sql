-- =============================================================================
-- ForgeCircle V2 Two-Tenant RLS Test Script
-- =============================================================================
-- Mode: Blueprint / QA only.  NEVER run against the live production database.
-- Target: An isolated Supabase V2 branch/project after applying (in order):
--   - supabase/schema_blueprints/forgecircle_v2/000_bootstrap_core.sql
--   - supabase/schema_blueprints/forgecircle_v2/001_module_identity_admin.sql through 011_module_audit_support.sql
--   - supabase/schema_blueprints/forgecircle_v2/seed_data.sql
--
-- UUIDs and counts below are taken from seed_data.sql.
--
-- Run with:
--   psql -v ON_ERROR_STOP=1 -f supabase/schema_blueprints/forgecircle_v2/two_tenant_tests.sql <v2_connection>
--
-- Each test is wrapped in BEGIN ... ROLLBACK so the script stays read-only at
-- commit.  Deliberate write attempts that are expected to be denied are caught
-- and rolled back.
-- =============================================================================

-- Seed UUIDs. These MUST match seed_data.sql.
\set tenant_a_id '00000000-0000-0000-0000-000000000001'
\set tenant_b_id '00000000-0000-0000-0000-000000000002'

\set platform_owner_id '00000000-0000-0000-0000-000000000003'
\set platform_admin_id '00000000-0000-0000-0000-000000000004'
\set support_requester '00000000-0000-0000-0000-000000000005'
\set support_approver '00000000-0000-0000-0000-000000000003'
\set unknown_user '00000000-0000-0000-0000-000000000999'

\set tenant_a_owner_id '00000000-0000-0000-0000-000000000005'
\set tenant_a_admin_id '00000000-0000-0000-0000-000000000006'
\set tenant_a_member_id '00000000-0000-0000-0000-00000000000a'

\set tenant_b_owner_id '00000000-0000-0000-0000-00000000000b'
\set tenant_b_admin_id '00000000-0000-0000-0000-00000000000c'
\set tenant_b_member_id '00000000-0000-0000-0000-000000000010'

-- Known data row IDs from seed_data.sql.
\set tenant_a_group_id '00000000-0000-0000-0000-00000000003a'
\set tenant_b_group_id '00000000-0000-0000-0000-00000000003b'

-- JWT claim shortcuts for SET LOCAL ROLE authenticated sessions.
\set owner_claims {"sub":"00000000-0000-0000-0000-000000000003","role":"authenticated"}
\set platform_admin_claims {"sub":"00000000-0000-0000-0000-000000000004","role":"authenticated"}
\set support_requester_claims {"sub":"00000000-0000-0000-0000-000000000005","role":"authenticated"}
\set unknown_user_claims {"sub":"00000000-0000-0000-0000-000000000999","role":"authenticated"}
\set a_owner_claims {"sub":"00000000-0000-0000-0000-000000000005","role":"authenticated"}
\set a_admin_claims {"sub":"00000000-0000-0000-0000-000000000006","role":"authenticated"}
\set a_member_claims {"sub":"00000000-0000-0000-0000-00000000000a","role":"authenticated"}
\set b_owner_claims {"sub":"00000000-0000-0000-0000-00000000000b","role":"authenticated"}
\set b_admin_claims {"sub":"00000000-0000-0000-0000-00000000000c","role":"authenticated"}
\set b_member_claims {"sub":"00000000-0000-0000-0000-000000000010","role":"authenticated"}

-- Expected seed counts. Update these if seed_data.sql changes.
\set tenant_a_group_count 1
\set tenant_b_group_count 1
\set tenant_a_group_member_count 2
\set tenant_a_profile_count 1
\set tenant_b_profile_count 1
\set tenant_a_membership_count 7
\set tenant_b_membership_count 7
\set active_module_count 9
\set tenant_a_entitlement_count 9
\set tenant_b_entitlement_count 9
\set tenant_a_audit_count 2
\set tenant_b_audit_count 1
\set platform_audit_count 1

-- Load psql variables into transaction-local GUCs for use inside DO blocks
\o /dev/null
SELECT
  set_config('test.tenant_a_id', :'tenant_a_id', false) AS tenant_a_id,
  set_config('test.tenant_b_id', :'tenant_b_id', false) AS tenant_b_id,
  set_config('test.platform_owner_id', :'platform_owner_id', false) AS platform_owner_id,
  set_config('test.platform_admin_id', :'platform_admin_id', false) AS platform_admin_id,
  set_config('test.support_requester', :'support_requester', false) AS support_requester,
  set_config('test.support_approver', :'support_approver', false) AS support_approver,
  set_config('test.unknown_user', :'unknown_user', false) AS unknown_user,
  set_config('test.tenant_a_owner_id', :'tenant_a_owner_id', false) AS tenant_a_owner_id,
  set_config('test.tenant_a_admin_id', :'tenant_a_admin_id', false) AS tenant_a_admin_id,
  set_config('test.tenant_a_member_id', :'tenant_a_member_id', false) AS tenant_a_member_id,
  set_config('test.tenant_b_owner_id', :'tenant_b_owner_id', false) AS tenant_b_owner_id,
  set_config('test.tenant_b_admin_id', :'tenant_b_admin_id', false) AS tenant_b_admin_id,
  set_config('test.tenant_b_member_id', :'tenant_b_member_id', false) AS tenant_b_member_id,
  set_config('test.tenant_a_group_id', :'tenant_a_group_id', false) AS tenant_a_group_id,
  set_config('test.tenant_b_group_id', :'tenant_b_group_id', false) AS tenant_b_group_id,
  set_config('test.owner_claims', :'owner_claims', false) AS owner_claims,
  set_config('test.platform_admin_claims', :'platform_admin_claims', false) AS platform_admin_claims,
  set_config('test.support_requester_claims', :'support_requester_claims', false) AS support_requester_claims,
  set_config('test.unknown_user_claims', :'unknown_user_claims', false) AS unknown_user_claims,
  set_config('test.a_owner_claims', :'a_owner_claims', false) AS a_owner_claims,
  set_config('test.a_admin_claims', :'a_admin_claims', false) AS a_admin_claims,
  set_config('test.a_member_claims', :'a_member_claims', false) AS a_member_claims,
  set_config('test.b_owner_claims', :'b_owner_claims', false) AS b_owner_claims,
  set_config('test.b_admin_claims', :'b_admin_claims', false) AS b_admin_claims,
  set_config('test.b_member_claims', :'b_member_claims', false) AS b_member_claims,
  set_config('test.tenant_a_group_count', :'tenant_a_group_count', false) AS tenant_a_group_count,
  set_config('test.tenant_b_group_count', :'tenant_b_group_count', false) AS tenant_b_group_count,
  set_config('test.tenant_a_group_member_count', :'tenant_a_group_member_count', false) AS tenant_a_group_member_count,
  set_config('test.tenant_a_profile_count', :'tenant_a_profile_count', false) AS tenant_a_profile_count,
  set_config('test.tenant_b_profile_count', :'tenant_b_profile_count', false) AS tenant_b_profile_count,
  set_config('test.tenant_a_membership_count', :'tenant_a_membership_count', false) AS tenant_a_membership_count,
  set_config('test.tenant_b_membership_count', :'tenant_b_membership_count', false) AS tenant_b_membership_count,
  set_config('test.active_module_count', :'active_module_count', false) AS active_module_count,
  set_config('test.tenant_a_entitlement_count', :'tenant_a_entitlement_count', false) AS tenant_a_entitlement_count,
  set_config('test.tenant_b_entitlement_count', :'tenant_b_entitlement_count', false) AS tenant_b_entitlement_count,
  set_config('test.tenant_a_audit_count', :'tenant_a_audit_count', false) AS tenant_a_audit_count,
  set_config('test.tenant_b_audit_count', :'tenant_b_audit_count', false) AS tenant_b_audit_count,
  set_config('test.platform_audit_count', :'platform_audit_count', false) AS platform_audit_count;
\o

-- =============================================================================
-- 1. POSITIVE ACCESS — Tenant A user can read Tenant A data
-- =============================================================================

-- 1.1 Tenant A member can read Tenant A groups.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_count = current_setting('test.tenant_a_group_count', true)::bigint, 'Tenant A member should see all A groups';
END $$;
ROLLBACK;

-- 1.2 Tenant A member can read own profile.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.profiles WHERE id = current_setting('test.tenant_a_member_id', true)::uuid;
  ASSERT v_count = 1, 'Tenant A member should see own profile';

  SELECT count(*) INTO v_count FROM public.profiles WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_count = 1, 'Tenant A member should see exactly one profile (own)';
END $$;
ROLLBACK;

-- 1.3 Tenant A member can read group members of Tenant A groups (Tier 2 parent join).
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.group_members;
  ASSERT v_count = current_setting('test.tenant_a_group_member_count', true)::bigint, 'Tenant A member should see A group members';
END $$;
ROLLBACK;

-- 1.4 Tenant A admin can read all Tenant A tenant memberships.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.tenant_memberships WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_count = current_setting('test.tenant_a_membership_count', true)::bigint, 'Tenant A admin should see all A tenant memberships';
END $$;
ROLLBACK;

-- 1.5 Tenant A admin can read Tenant A tenant-scoped audit events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.audit_events
  WHERE scope_type = 'tenant' AND tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_count = current_setting('test.tenant_a_audit_count', true)::bigint, 'Tenant A admin should see A tenant audit events';
END $$;
ROLLBACK;

-- 1.6 Tenant A admin can read Tenant A module entitlements.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.tenant_module_entitlements WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_count = current_setting('test.tenant_a_entitlement_count', true)::bigint, 'Tenant A admin should see A module entitlements';
END $$;
ROLLBACK;

-- 1.7 Any authenticated user can read the active global module catalog.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.module_catalog WHERE is_active = true;
  ASSERT v_count = current_setting('test.active_module_count', true)::bigint, 'Authenticated user should see active module catalog';
END $$;
ROLLBACK;

-- =============================================================================
-- 2. NEGATIVE ACCESS — Tenant A user cannot read Tenant B data
-- =============================================================================

-- 2.1 Tenant A member cannot read Tenant B groups.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A member must not see Tenant B groups';
END $$;
ROLLBACK;

-- 2.2 Tenant A member cannot read Tenant B profiles.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.profiles WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A member must not see Tenant B profiles';
END $$;
ROLLBACK;

-- 2.3 Tenant A member cannot read Tenant B group members.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.group_members gm
  WHERE EXISTS (
    SELECT 1 FROM public.groups g
    WHERE g.id = gm.group_id AND g.tenant_id = current_setting('test.tenant_b_id', true)::uuid
  );
  ASSERT v_count = 0, 'Tenant A member must not see Tenant B group members';
END $$;
ROLLBACK;

-- 2.4 Tenant A admin cannot read Tenant B tenant memberships.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.tenant_memberships WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A admin must not see Tenant B tenant memberships';
END $$;
ROLLBACK;

-- 2.5 Tenant A admin cannot read Tenant B module entitlements.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.tenant_module_entitlements WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A admin must not see Tenant B module entitlements';
END $$;
ROLLBACK;

-- 2.6 Tenant A admin cannot read Tenant B audit events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.audit_events WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A admin must not see Tenant B audit events';
END $$;
ROLLBACK;

-- 2.7 Tenant A admin cannot read platform-scoped audit events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.audit_events WHERE scope_type = 'platform';
  ASSERT v_count = 0, 'Tenant A admin must not see platform-scoped audit events';
END $$;
ROLLBACK;

-- =============================================================================
-- 3. WRITE ISOLATION — Tenant A user cannot write into Tenant B
-- =============================================================================

-- 3.1 Tenant A admin cannot INSERT a group into Tenant B.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.groups (tenant_id, name, created_by)
    VALUES (current_setting('test.tenant_b_id', true)::uuid, 'Injected by A admin', current_setting('test.tenant_a_admin_id', true)::uuid);
    RAISE EXCEPTION 'Cross-tenant group insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during cross-tenant group insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant A admin must not be able to insert a group into Tenant B';
END $$;

-- Verify the Tenant B row count is unchanged using an RLS-bypass role.
SET LOCAL ROLE service_role;
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = current_setting('test.tenant_b_group_count', true)::bigint, 'Tenant B group count must remain unchanged after insert attempt';
END $$;
ROLLBACK;

-- 3.2 Tenant A admin cannot UPDATE an existing Tenant B group.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_row_count int;
BEGIN
  UPDATE public.groups
  SET name = name || '-x'
  WHERE id = current_setting('test.tenant_b_group_id', true)::uuid AND tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  GET DIAGNOSTICS v_row_count = ROW_COUNT;
  ASSERT v_row_count = 0, 'Tenant A admin must not update any Tenant B group';
END $$;
ROLLBACK;

-- 3.3 Tenant A admin cannot DELETE an existing Tenant B group.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_row_count int;
  v_caught boolean := false;
BEGIN
  BEGIN
    DELETE FROM public.groups WHERE id = current_setting('test.tenant_b_group_id', true)::uuid;
    GET DIAGNOSTICS v_row_count = ROW_COUNT;
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during cross-tenant group delete: %', SQLERRM;
  END;
  IF NOT v_caught THEN
    ASSERT v_row_count = 0, 'Tenant A admin must not delete any Tenant B group';
  END IF;
END $$;
ROLLBACK;

-- 3.4 Tenant A member without admin role cannot INSERT a group into Tenant A.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.groups (tenant_id, name, created_by)
    VALUES (current_setting('test.tenant_a_id', true)::uuid, 'Member injected group', current_setting('test.tenant_a_member_id', true)::uuid);
    RAISE EXCEPTION 'Non-admin group insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during non-admin group insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant member must not be able to insert a group';
END $$;
ROLLBACK;

-- 3.5 Tenant A member cannot tamper own profile tenant_id to Tenant B.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_member_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    UPDATE public.profiles
    SET tenant_id = current_setting('test.tenant_b_id', true)::uuid
    WHERE id = current_setting('test.tenant_a_member_id', true)::uuid;
    RAISE EXCEPTION 'Profile tenant_id tampering was not blocked';
  EXCEPTION
    WHEN insufficient_privilege OR check_violation THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during profile tenant_id tamper: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant member must not be able to change own profile tenant_id to another tenant';
END $$;
ROLLBACK;

-- 3.6 Tenant A admin cannot INSERT a Tenant B tenant membership.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default)
    VALUES (current_setting('test.tenant_b_id', true)::uuid, current_setting('test.tenant_a_member_id', true)::uuid, 'alumni', true, false);
    RAISE EXCEPTION 'Cross-tenant tenant membership insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during cross-tenant tenant membership insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant A admin must not be able to insert a Tenant B membership';
END $$;
ROLLBACK;

-- 3.7 Tenant A admin cannot INSERT a group member into a Tenant B group.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.group_members (group_id, user_id, role)
    VALUES (current_setting('test.tenant_b_group_id', true)::uuid, current_setting('test.tenant_a_member_id', true)::uuid, 'member');
    RAISE EXCEPTION 'Cross-tenant group member insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during cross-tenant group member insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant A admin must not be able to add a member to a Tenant B group';
END $$;
ROLLBACK;

-- =============================================================================
-- 4. ROLE ISOLATION — Tenant admin cannot act as platform admin
--                   Platform admin cannot impersonate tenant owner
-- =============================================================================

-- 4.1 Tenant A admin is not a platform admin or owner.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_is_platform_admin boolean;
  v_is_platform_owner boolean;
  v_count bigint;
BEGIN
  SELECT public.is_platform_admin() INTO v_is_platform_admin;
  SELECT public.is_platform_owner() INTO v_is_platform_owner;
  ASSERT v_is_platform_admin = false, 'Tenant admin must not be platform admin';
  ASSERT v_is_platform_owner = false, 'Tenant admin must not be platform owner';

  SELECT count(*) INTO v_count FROM public.platform_memberships;
  ASSERT v_count = 0, 'Tenant admin must not be able to read platform_memberships';
END $$;
ROLLBACK;

-- 4.2 Tenant A admin cannot create platform memberships.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.platform_memberships (user_id, role, is_active)
    VALUES (current_setting('test.tenant_a_admin_id', true)::uuid, 'platform_admin', true);
    RAISE EXCEPTION 'Tenant admin platform membership insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during tenant admin platform membership insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Tenant admin must not be able to create platform memberships';
END $$;
ROLLBACK;

-- 4.3 Platform admin is not platform owner.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_is_platform_owner boolean;
BEGIN
  SELECT public.is_platform_owner() INTO v_is_platform_owner;
  ASSERT v_is_platform_owner = false, 'Platform admin must not be platform owner';
END $$;
ROLLBACK;

-- 4.4 Platform admin cannot create platform memberships (owner only).
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.platform_memberships (user_id, role, is_active)
    VALUES (current_setting('test.platform_admin_id', true)::uuid, 'platform_admin', true);
    RAISE EXCEPTION 'Platform admin platform membership insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during platform admin platform membership insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Platform admin must not be able to create platform memberships';
END $$;
ROLLBACK;

-- 4.5 Platform admin cannot retire a tenant without owner approval.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_row_count int;
  v_caught boolean := false;
BEGIN
  BEGIN
    UPDATE public.tenants
    SET status = 'retired',
        retirement_approved_by = current_setting('test.platform_owner_id', true)::uuid
    WHERE id = current_setting('test.tenant_a_id', true)::uuid;
    GET DIAGNOSTICS v_row_count = ROW_COUNT;
  EXCEPTION
    WHEN insufficient_privilege OR check_violation THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during tenant retire attempt by platform admin: %', SQLERRM;
  END;
  IF NOT v_caught THEN
    ASSERT v_row_count = 0, 'Platform admin must not be able to retire a tenant';
  END IF;
END $$;
ROLLBACK;

-- 4.6 Tenant A admin cannot read platform-scoped audit events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.audit_events WHERE scope_type = 'platform';
  ASSERT v_count = 0, 'Tenant admin must not see platform audit events';
END $$;
ROLLBACK;

-- =============================================================================
-- 5. PLATFORM ACCESS — Platform admin can access approved support/admin surfaces
-- =============================================================================

-- 5.1 Platform admin is recognized as platform admin.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_is_platform_admin boolean;
BEGIN
  SELECT public.is_platform_admin() INTO v_is_platform_admin;
  ASSERT v_is_platform_admin = true, 'Platform admin should be recognized as platform admin';
END $$;
ROLLBACK;

-- 5.2 Platform admin can read all tenant module entitlements.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_total bigint;
  v_a_count bigint;
  v_b_count bigint;
BEGIN
  SELECT count(*) INTO v_total FROM public.tenant_module_entitlements;
  SELECT count(*) INTO v_a_count FROM public.tenant_module_entitlements WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  SELECT count(*) INTO v_b_count FROM public.tenant_module_entitlements WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;

  ASSERT v_a_count = current_setting('test.tenant_a_entitlement_count', true)::bigint, 'Platform admin should see tenant A entitlements';
  ASSERT v_b_count = current_setting('test.tenant_b_entitlement_count', true)::bigint, 'Platform admin should see tenant B entitlements';
  ASSERT v_total = v_a_count + v_b_count, 'Platform admin should see all tenant module entitlements';
END $$;
ROLLBACK;

-- 5.3 Platform admin can read all tenant memberships.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_total bigint;
  v_a_count bigint;
  v_b_count bigint;
BEGIN
  SELECT count(*) INTO v_total FROM public.tenant_memberships;
  SELECT count(*) INTO v_a_count FROM public.tenant_memberships WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  SELECT count(*) INTO v_b_count FROM public.tenant_memberships WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;

  ASSERT v_a_count = current_setting('test.tenant_a_membership_count', true)::bigint, 'Platform admin should see tenant A memberships';
  ASSERT v_b_count = current_setting('test.tenant_b_membership_count', true)::bigint, 'Platform admin should see tenant B memberships';
  ASSERT v_total = v_a_count + v_b_count, 'Platform admin should see all tenant memberships';
END $$;
ROLLBACK;

-- 5.4 Platform admin can read platform-scoped audit events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.audit_events WHERE scope_type = 'platform';
  ASSERT v_count = current_setting('test.platform_audit_count', true)::bigint, 'Platform admin should see platform audit events';
END $$;
ROLLBACK;

-- 5.5 Platform admin cannot read tenant groups without an approved support session.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_total bigint;
  v_a_count bigint;
  v_b_count bigint;
BEGIN
  SELECT count(*) INTO v_total FROM public.groups;
  SELECT count(*) INTO v_a_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  SELECT count(*) INTO v_b_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;

  ASSERT v_total = 0, 'Platform admin without support session must not see any tenant groups';
  ASSERT v_a_count = 0, 'Platform admin without support session must not see tenant A groups';
  ASSERT v_b_count = 0, 'Platform admin without support session must not see tenant B groups';
END $$;
ROLLBACK;

-- 5.5b Platform admin with an approved active support session can read tenant groups.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_session_id uuid;
  v_total bigint;
BEGIN
  -- Create an active, non-expired support session for tenant A approved by the platform admin.
  INSERT INTO public.support_access_sessions (
    tenant_id, requested_by, approved_by, status, access_reason, sensitivity_level, starts_at, expires_at
  )
  VALUES (
    current_setting('test.tenant_a_id', true)::uuid,
    current_setting('test.platform_admin_id', true)::uuid,
    current_setting('test.platform_admin_id', true)::uuid,
    'active',
    'RLS test support session',
    'metadata',
    now() - interval '1 minute',
    now() + interval '1 hour'
  )
  RETURNING id INTO v_session_id;

  SELECT count(*) INTO v_total FROM public.groups WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_total = current_setting('test.tenant_a_group_count', true)::bigint,
    'Platform admin with an active approved support session should see tenant A groups';
END $$;
ROLLBACK;

-- 5.5c Tenant B groups are inaccessible when the groups module is disabled for tenant B.
BEGIN;
SET LOCAL ROLE service_role;
UPDATE public.tenant_module_entitlements
SET is_enabled = false
WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid
  AND module_key = 'groups';

SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.b_member_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant B member must not see groups when the groups module is disabled';
END $$;
ROLLBACK;

-- 5.6 Platform admin cannot write tenant groups.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_row_count int;
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.groups (tenant_id, name, created_by)
    VALUES (current_setting('test.tenant_a_id', true)::uuid, 'Platform admin injected group', current_setting('test.platform_admin_id', true)::uuid);
    RAISE EXCEPTION 'Platform admin group insert was not blocked';
  EXCEPTION
    WHEN insufficient_privilege THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during platform admin group write test: %', SQLERRM;
  END;
  IF NOT v_caught THEN
    ASSERT v_row_count = 0, 'Platform admin must not be able to insert tenant groups';
  END IF;
END $$;
ROLLBACK;

-- 5.7 Platform owner can read platform memberships.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.owner_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.platform_memberships;
  ASSERT v_count >= 1, 'Platform owner should be able to read platform memberships';
END $$;
ROLLBACK;

-- 5.8 Platform admin cannot read platform memberships (owner only).
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.platform_memberships;
  ASSERT v_count = 0, 'Platform admin must not be able to read platform memberships';
END $$;
ROLLBACK;

-- =============================================================================
-- 6. AUDIT — Tenant audit and platform audit are separated
-- =============================================================================

-- 6.1 Tenant A admin sees only Tenant A tenant-scope audit.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_a_count bigint;
  v_b_count bigint;
  v_platform_count bigint;
BEGIN
  SELECT count(*) INTO v_a_count
  FROM public.audit_events
  WHERE scope_type = 'tenant' AND tenant_id = current_setting('test.tenant_a_id', true)::uuid;

  SELECT count(*) INTO v_b_count
  FROM public.audit_events
  WHERE scope_type = 'tenant' AND tenant_id = current_setting('test.tenant_b_id', true)::uuid;

  SELECT count(*) INTO v_platform_count
  FROM public.audit_events
  WHERE scope_type = 'platform';

  ASSERT v_a_count = current_setting('test.tenant_a_audit_count', true)::bigint, 'Tenant A admin should see tenant A audit events';
  ASSERT v_b_count = 0, 'Tenant A admin must not see tenant B audit events';
  ASSERT v_platform_count = 0, 'Tenant A admin must not see platform audit events';
END $$;
ROLLBACK;

-- 6.2 Platform admin sees platform audit and all tenant audit, but scopes are distinct.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_platform_count bigint;
  v_tenant_count bigint;
BEGIN
  SELECT count(*) INTO v_platform_count FROM public.audit_events WHERE scope_type = 'platform';
  SELECT count(*) INTO v_tenant_count FROM public.audit_events WHERE scope_type = 'tenant';

  ASSERT v_platform_count = current_setting('test.platform_audit_count', true)::bigint, 'Platform admin should see platform audit events';
  ASSERT v_tenant_count = current_setting('test.tenant_a_audit_count', true)::bigint + current_setting('test.tenant_b_audit_count', true)::bigint,
    'Platform admin should see all tenant audit events';
END $$;
ROLLBACK;

-- 6.3 Tenant A admin cannot see any Tenant B audit.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.a_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count FROM public.audit_events WHERE tenant_id = current_setting('test.tenant_b_id', true)::uuid;
  ASSERT v_count = 0, 'Tenant A admin must not see any Tenant B audit events';
END $$;
ROLLBACK;

-- =============================================================================
-- 7. SUPPORT SESSION — Time-bound support access is approved and logged
-- =============================================================================

-- 7.1 Support session rejects invalid expiry (expires_at <= starts_at).
BEGIN;
SET LOCAL ROLE service_role;
DO $$
DECLARE
  v_caught boolean := false;
BEGIN
  BEGIN
    INSERT INTO public.support_access_sessions (
      id, tenant_id, requested_by, approved_by, status, access_reason,
      sensitivity_level, starts_at, expires_at
    ) VALUES (
      gen_random_uuid(),
      current_setting('test.tenant_a_id', true)::uuid,
      current_setting('test.support_requester', true)::uuid,
      current_setting('test.platform_owner_id', true)::uuid,
      'approved',
      'QA invalid expiry test',
      'metadata',
      now(),
      now() - interval '1 hour'
    );
    RAISE EXCEPTION 'Invalid support session (expires_at <= starts_at) was accepted';
  EXCEPTION
    WHEN check_violation THEN
      v_caught := true;
    WHEN OTHERS THEN
      RAISE EXCEPTION 'Unexpected error during invalid support session insert: %', SQLERRM;
  END;
  ASSERT v_caught, 'Support session expiry constraint must reject expires_at <= starts_at';
END $$;
ROLLBACK;

-- 7.2 Approved active support session exists in seed data.
BEGIN;
SET LOCAL ROLE service_role;
DO $$
DECLARE
  v_total bigint;
  v_active bigint;
BEGIN
  SELECT count(*) INTO v_total
  FROM public.support_access_sessions
  WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;

  SELECT count(*) INTO v_active
  FROM public.support_access_sessions
  WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid
    AND status = 'active'
    AND approved_by IS NOT NULL
    AND starts_at < now()
    AND expires_at > now();

  ASSERT v_total >= 1, 'Seed data should contain support sessions for tenant A';
  ASSERT v_active >= 1, 'Seed data should contain an active, approved-by-owner, time-bound support session';
END $$;
ROLLBACK;

-- 7.3 Support session approval is logged in audit_events.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.platform_admin_claims', true), true);
DO $$
DECLARE
  v_count bigint;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.audit_events
  WHERE scope_type = 'support_session'
    AND tenant_id = current_setting('test.tenant_a_id', true)::uuid
    AND action_code = 'support_session_approved';
  ASSERT v_count >= 1, 'Support session approval must be logged as a support_session audit event';
END $$;
ROLLBACK;

-- 7.4 Unknown authenticated user without tenant membership cannot read tenant data.
BEGIN;
SET LOCAL ROLE authenticated;
SELECT set_config('request.jwt.claims', current_setting('test.unknown_user_claims', true), true);
DO $$
DECLARE
  v_is_platform_admin boolean;
  v_group_count bigint;
  v_audit_count bigint;
BEGIN
  SELECT public.is_platform_admin() INTO v_is_platform_admin;
  ASSERT v_is_platform_admin = false, 'Support admin must not be platform admin';

  SELECT count(*) INTO v_group_count FROM public.groups WHERE tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_group_count = 0, 'Support admin without approved session must not see tenant groups';

  SELECT count(*) INTO v_audit_count
  FROM public.audit_events
  WHERE scope_type = 'tenant' AND tenant_id = current_setting('test.tenant_a_id', true)::uuid;
  ASSERT v_audit_count = 0, 'Support admin without approved session must not see tenant audit';
END $$;
ROLLBACK;

-- 7.5 Support-session-aware tenant data access is implemented in
-- 007_module_messaging.sql (fc_support_can_read_messages). Skipped in core suite.


-- =============================================================================
-- Suite completion marker
-- =============================================================================
SELECT 'V2 two-tenant RLS test suite completed' AS status;
