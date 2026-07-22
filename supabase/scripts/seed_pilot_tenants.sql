-- ForgeCircle autonomous pilot — seeded test fixture
-- 3 tenants × 14 synthetic roles per tenant
-- Idempotent: safe to run multiple times on a disposable test database.
-- Do NOT run against a production database.

BEGIN;

DO $$
DECLARE
  v_ns           uuid := 'a0000000-0000-0000-0000-000000000000'::uuid;
  v_tenant_slug  text;
  v_tenant_name  text;
  v_tenant_id    uuid;
  v_role         text;
  v_user_id      uuid;
  v_email        text;
  v_display_role text;
  v_profile_role public.app_role_enum;
  v_is_active    boolean;
  v_is_employer  boolean;
  v_plan         text;
  v_tenant_index int;
  v_role_index   int;
  v_cross_employer_id uuid;

  -- Three realistic tenant shapes for cross-tenant isolation tests.
  v_tenants text[] := ARRAY['eng-institute', 'med-institute', 'mgmt-institute'];
  v_tenant_names text[] := ARRAY['Engineering Institute', 'Medical Institute', 'Management Institute'];
  v_tenant_plans text[] := ARRAY['starter', 'growth', 'enterprise'];

  -- 14 roles per tenant covering platform, institution, product persona, and edge cases.
  v_roles text[] := ARRAY[
    'alumni',
    'student',
    'faculty',
    'employer',
    'recruiter',
    'mentor',
    'placement_officer',
    'admin',
    'super_admin',
    'institute_owner',
    'guest',
    'suspended',
    'restricted',
    'module_scoped_admin'
  ];
BEGIN
  -- Tenants
  FOREACH v_tenant_slug SLICE 0 IN ARRAY v_tenants
  LOOP
    v_tenant_index := array_position(v_tenants, v_tenant_slug);
    v_tenant_name  := v_tenant_names[v_tenant_index];
    v_plan         := v_tenant_plans[v_tenant_index];
    v_tenant_id    := extensions.uuid_generate_v5(v_ns, 'tenant:' || v_tenant_slug);

    INSERT INTO public.tenants (id, slug, name, domain, plan, is_active, settings, created_at, updated_at)
    VALUES (
      v_tenant_id,
      v_tenant_slug,
      v_tenant_name,
      v_tenant_slug || '.forgecircle.test',
      v_plan,
      true,
      '{"pilot": true}'::jsonb,
      now(),
      now()
    )
    ON CONFLICT (id) DO UPDATE
      SET name = EXCLUDED.name,
          plan = EXCLUDED.plan,
          is_active = EXCLUDED.is_active,
          updated_at = now();

    -- Users for each role
    FOREACH v_role SLICE 0 IN ARRAY v_roles
    LOOP
      v_role_index := array_position(v_roles, v_role);
      v_user_id    := extensions.uuid_generate_v5(v_ns, 'user:' || v_tenant_slug || ':' || v_role);
      v_email      := v_role || '+' || v_tenant_slug || '@forgecircle.pilot';

      -- Active unless explicitly suspended.
      v_is_active := (v_role <> 'suspended');
      -- Employer and recruiter are employer personas.
      v_is_employer := (v_role IN ('employer', 'recruiter'));
      -- Map institutional authority labels onto tenant_memberships.role.
      v_display_role := CASE v_role
        WHEN 'institute_owner' THEN 'institute_owner'
        WHEN 'super_admin'     THEN 'super_admin'
        WHEN 'admin'           THEN 'admin'
        WHEN 'module_scoped_admin' THEN 'admin'
        ELSE 'member'
      END;

      -- app_role_enum is the legacy single role; map richer personas into existing values.
      v_profile_role := CASE v_role
        WHEN 'student'               THEN 'student'
        WHEN 'mentor'                THEN 'mentor'
        WHEN 'employer'              THEN 'employer'
        WHEN 'recruiter'             THEN 'employer'
        WHEN 'placement_officer'     THEN 'employer'
        WHEN 'admin'                 THEN 'admin'
        WHEN 'super_admin'           THEN 'admin'
        WHEN 'institute_owner'       THEN 'admin'
        WHEN 'module_scoped_admin'   THEN 'admin'
        ELSE 'alumni'
      END;

      -- Auth user (required for auth.uid() to resolve in tests/RPC).
      INSERT INTO auth.users (id, email, email_confirmed_at, created_at, updated_at, role, is_sso_user)
      VALUES (
        v_user_id,
        v_email,
        now(),
        now(),
        now(),
        'authenticated',
        false
      )
      ON CONFLICT (email) DO NOTHING;

      -- Profile
      INSERT INTO public.profiles (
        id, email, first_name, last_name, full_name,
        is_active, is_employer, role, is_mentor,
        is_available_for_mentorship, is_verified,
        created_at, updated_at
      )
      VALUES (
        v_user_id,
        v_email,
        initcap(v_role),
        'Pilot',
        initcap(v_role) || ' Pilot (' || v_tenant_name || ')',
        v_is_active,
        v_is_employer,
        v_profile_role,
        (v_role = 'mentor'),
        (v_role = 'mentor'),
        (v_role <> 'guest'),
        now(),
        now()
      )
      ON CONFLICT (id) DO UPDATE
        SET is_active = EXCLUDED.is_active,
            is_employer = EXCLUDED.is_employer,
            role = EXCLUDED.role,
            updated_at = now();

      -- Tenant membership
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, created_at)
      VALUES (v_tenant_id, v_user_id, v_display_role, now())
      ON CONFLICT (tenant_id, user_id) DO UPDATE
        SET role = EXCLUDED.role,
            created_at = EXCLUDED.created_at;
    END LOOP;
  END LOOP;

  -- Cross-tenant employer: one employer identity linked to all three tenants.
  -- This tests the `employer_tenant_links` vision without requiring schema changes yet.
  v_cross_employer_id := extensions.uuid_generate_v5(v_ns, 'user:cross-tenant-employer');
    INSERT INTO auth.users (id, email, email_confirmed_at, created_at, updated_at, role, is_sso_user)
    VALUES (
      v_cross_employer_id,
      'cross-tenant-employer@forgecircle.pilot',
      now(), now(), now(), 'authenticated', false
    )
    ON CONFLICT (email) DO NOTHING;

    INSERT INTO public.profiles (
      id, email, first_name, last_name, full_name,
      is_active, is_employer, role, is_verified, created_at, updated_at
    )
    VALUES (
      v_cross_employer_id,
      'cross-tenant-employer@forgecircle.pilot',
      'Cross',
      'Tenant Employer',
      'Cross-Tenant Employer',
      true,
      true,
      'employer'::public.app_role_enum,
      true,
      now(),
      now()
    )
    ON CONFLICT (id) DO UPDATE
      SET is_active = EXCLUDED.is_active,
          updated_at = now();

    FOREACH v_tenant_slug SLICE 0 IN ARRAY v_tenants
    LOOP
      v_tenant_id := extensions.uuid_generate_v5(v_ns, 'tenant:' || v_tenant_slug);
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, created_at)
      VALUES (v_tenant_id, v_cross_employer_id, 'member', now())
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    END LOOP;
END $$;

-- Optional: after the P7b groups migration adds tenant_id, this section can be uncommented.
-- It inserts one group per tenant with posts/comments/members for cross-tenant tests.
/*
DO $$
DECLARE
  v_ns uuid := 'a0000000-0000-0000-0000-000000000000'::uuid;
BEGIN
  INSERT INTO public.groups (id, tenant_id, name, description, is_private, is_approved, created_by, created_at)
  SELECT
    extensions.uuid_generate_v5(v_ns, 'group:' || t.slug),
    t.id,
    t.name || ' Alumni Group',
    'Pilot group for ' || t.name,
    false,
    true,
    (SELECT p.id FROM public.profiles p WHERE p.email = 'admin+' || t.slug || '@forgecircle.pilot' LIMIT 1),
    now()
  FROM public.tenants t
  WHERE t.slug IN ('eng-institute', 'med-institute', 'mgmt-institute')
  ON CONFLICT (id) DO NOTHING;
END $$;
*/

COMMIT;
