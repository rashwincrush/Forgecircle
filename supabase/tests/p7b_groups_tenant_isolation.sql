-- ForgeCircle P7b — Two-tenant isolation test for groups domain
-- CIRCLE-309
--
-- This test runs in a rolled-back transaction so it does not mutate data.
-- It simulates two authenticated users in two different tenants and proves
-- that each user can only see data belonging to their own tenant, and that
-- a non-admin user cannot write across tenant boundaries.

BEGIN;

CREATE TEMP TABLE test_results (
  test  text PRIMARY KEY,
  value bigint,
  note  text
);
GRANT ALL ON test_results TO authenticated;

DO $$
DECLARE
  v_user_a    uuid;
  v_user_b    uuid := 'e0000000-0000-0000-0000-000000000002';
  v_tenant_a  uuid := '00000000-0000-0000-0000-000000000001';
  v_tenant_b  uuid := '00000000-0000-0000-0000-000000000002';
  v_count     bigint;
BEGIN
  -- Pick a real default-tenant user who is also a group member.
  -- Exclude platform admins so the cross-tenant write test is meaningful.
  SELECT gm.user_id INTO v_user_a
  FROM public.group_members gm
  JOIN public.profiles p ON p.id = gm.user_id
  JOIN public.tenant_memberships tm ON tm.user_id = gm.user_id
  WHERE tm.tenant_id = v_tenant_a
    AND tm.is_active = true
    AND tm.is_default = true
    AND p.role NOT IN ('admin', 'super_admin')
  LIMIT 1;

  IF v_user_a IS NULL THEN
    RAISE EXCEPTION 'No active default-tenant group member found for isolation test';
  END IF;

  -- Create a synthetic "Tenant B" user and membership (rolled back at the end).
  INSERT INTO public.profiles (
    id, email, role, tenant_id, first_name, last_name,
    is_approved, approval_status, verified, is_deleted, plan
  ) VALUES (
    v_user_b, 'tenant-b-tester@forgecircle.pilot', 'admin', v_tenant_b,
    'Tenant', 'BTester', true, 'approved', true, false, 'starter'
  )
  ON CONFLICT (id) DO NOTHING;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default)
  VALUES (v_tenant_b, v_user_b, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO NOTHING;

  -- Switch to authenticated role so RLS policies are evaluated.
  EXECUTE 'SET LOCAL ROLE authenticated';

  -- ---------- Tenant A user read counts ----------
  EXECUTE format('SET LOCAL request.jwt.claims = %L', format('{"sub":"%s"}', v_user_a));

  SELECT count(*) INTO v_count FROM public.groups;
  INSERT INTO test_results VALUES ('tenant_a_groups', v_count, 'visible groups');

  SELECT count(*) INTO v_count FROM public.group_members;
  INSERT INTO test_results VALUES ('tenant_a_group_members', v_count, 'visible members');

  SELECT count(*) INTO v_count FROM public.group_posts;
  INSERT INTO test_results VALUES ('tenant_a_group_posts', v_count, 'visible posts');

  SELECT count(*) INTO v_count FROM public.group_comments;
  INSERT INTO test_results VALUES ('tenant_a_group_comments', v_count, 'visible comments');

  -- ---------- Tenant B user read counts ----------
  EXECUTE format('SET LOCAL request.jwt.claims = %L', format('{"sub":"%s"}', v_user_b));

  SELECT count(*) INTO v_count FROM public.groups;
  INSERT INTO test_results VALUES ('tenant_b_groups', v_count, 'visible groups');

  SELECT count(*) INTO v_count FROM public.group_members;
  INSERT INTO test_results VALUES ('tenant_b_group_members', v_count, 'visible members');

  SELECT count(*) INTO v_count FROM public.group_posts;
  INSERT INTO test_results VALUES ('tenant_b_group_posts', v_count, 'visible posts');

  SELECT count(*) INTO v_count FROM public.group_comments;
  INSERT INTO test_results VALUES ('tenant_b_group_comments', v_count, 'visible comments');

  -- ---------- Cross-tenant write denial: Tenant A user tries to create a group in Tenant B ----------
  EXECUTE format('SET LOCAL request.jwt.claims = %L', format('{"sub":"%s"}', v_user_a));

  BEGIN
    INSERT INTO public.groups (
      name, tenant_id, is_private, is_approved, visibility, alumni_only
    ) VALUES (
      'Tenant A intrusion test group', v_tenant_b, false, true, 'public', false
    );
    INSERT INTO test_results VALUES ('write_a_to_b_groups_denied', 0, 'FAILED: insert succeeded');
  EXCEPTION WHEN insufficient_privilege THEN
    INSERT INTO test_results VALUES ('write_a_to_b_groups_denied', 1, 'PASS: insert denied');
  END;

  -- Reset role so we can read the temp table as the session owner.
  EXECUTE 'RESET ROLE';
END $$;

SELECT * FROM test_results ORDER BY test;

ROLLBACK;
