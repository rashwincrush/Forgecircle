-- ============================================================
-- PRODUCTION WIPE SCRIPT
-- Project: sjksibkuxvduuuvakwqx (Alumni- Standalone)
-- Objective: Remove ALL users and data except Super Admin
-- Admin: ashwinproject2024@gmail.com
-- Admin Auth ID: 6bc13e35-c00b-4985-9e38-8cc6b183ba32
-- SAFETY: This script runs on PRODUCTION. Irreversible.
-- ============================================================

DO $$
DECLARE
  admin_uuid UUID := '6bc13e35-c00b-4985-9e38-8cc6b183ba32';
  super_admin_role_id UUID;
  t RECORD;
  rows_deleted INT;
BEGIN
  RAISE NOTICE '===== PRODUCTION WIPE START =====';
  RAISE NOTICE 'Admin UUID: %', admin_uuid;

  -- ============================================================
  -- PHASE 1: Break FKs to profiles from config tables we want to KEEP
  -- These have NO ACTION delete rules, so we must null them first
  -- ============================================================
  RAISE NOTICE 'Phase 1: Nulling config table FKs to non-admin profiles...';

  UPDATE public.email_templates SET created_by = NULL
  WHERE created_by IS NOT NULL AND created_by != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  email_templates.created_by nulled: %', rows_deleted;

  UPDATE public.email_template_versions SET changed_by = NULL
  WHERE changed_by IS NOT NULL AND changed_by != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  email_template_versions.changed_by nulled: %', rows_deleted;

  -- ============================================================
  -- PHASE 2: Break self-referencing FKs on profiles
  -- deleted_by and verification_reviewed_by reference profiles.id
  -- ============================================================
  RAISE NOTICE 'Phase 2: Nulling profile self-references for non-admin...';

  UPDATE public.profiles SET deleted_by = NULL
  WHERE deleted_by IS NOT NULL AND deleted_by != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  profiles.deleted_by nulled: %', rows_deleted;

  UPDATE public.profiles SET verification_reviewed_by = NULL
  WHERE verification_reviewed_by IS NOT NULL AND verification_reviewed_by != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  profiles.verification_reviewed_by nulled: %', rows_deleted;

  -- ============================================================
  -- PHASE 3: Delete from ALL public user-data tables in dependency order
  -- Tables with higher dependency depth are deleted first.
  -- Config tables are preserved (whitelisted).
  -- profiles is handled separately (keep admin only).
  -- ============================================================
  RAISE NOTICE 'Phase 3: Deleting user data from public tables...';

  FOR t IN
    WITH RECURSIVE deps AS (
      SELECT c.oid::regclass::text AS tbl, 0 AS lvl
      FROM pg_class c JOIN pg_namespace n ON n.oid = c.relnamespace
      WHERE n.nspname = 'public' AND c.relkind = 'r'
      UNION ALL
      SELECT c.oid::regclass::text, d.lvl + 1
      FROM pg_constraint pgc
      JOIN pg_class c ON c.oid = pgc.conrelid
      JOIN pg_namespace n ON n.oid = c.relnamespace
      JOIN deps d ON d.tbl = pgc.confrelid::regclass::text
      WHERE n.nspname = 'public' AND pgc.contype = 'f'
        AND c.oid::regclass::text != d.tbl AND d.lvl < 50
    )
    SELECT tbl, MAX(lvl) as max_lvl
    FROM deps
    WHERE tbl NOT IN (
      -- CONFIG / REFERENCE TABLES TO PRESERVE
      'feature_flags', 'roles', 'permissions', 'role_permissions',
      'departments', 'degrees', 'degree_programs', 'programs',
      'news_categories', 'auth_config', 'environment_marker',
      'email_templates', 'email_template_versions', 'system_analytics',
      'resources', 'payment_settings', 'payment_rate_limits',
      'registration_rate_limits', 'smtp_settings', 'email_rate_limits'
    )
    AND tbl != 'profiles'
    GROUP BY tbl
    ORDER BY MAX(lvl) DESC
  LOOP
    EXECUTE format('DELETE FROM %I', t.tbl);
    GET DIAGNOSTICS rows_deleted = ROW_COUNT;
    RAISE NOTICE '  Deleted from %: % rows', t.tbl, rows_deleted;
  END LOOP;

  -- ============================================================
  -- PHASE 4: Delete non-admin profiles (keep admin)
  -- ============================================================
  RAISE NOTICE 'Phase 4: Deleting non-admin profiles...';
  DELETE FROM public.profiles WHERE id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  profiles deleted (non-admin): %', rows_deleted;

  -- ============================================================
  -- PHASE 5: Re-assign super_admin role to admin
  -- user_roles was wiped above; restore admin's role
  -- ============================================================
  RAISE NOTICE 'Phase 5: Restoring admin role assignment...';

  SELECT id INTO super_admin_role_id FROM public.roles WHERE name = 'super_admin' LIMIT 1;

  IF super_admin_role_id IS NOT NULL THEN
    INSERT INTO public.user_roles (profile_id, role_id, assigned_by)
    VALUES (admin_uuid, super_admin_role_id, admin_uuid);
    RAISE NOTICE '  Re-assigned super_admin role to admin';
  ELSE
    RAISE NOTICE '  WARNING: super_admin role not found in roles table';
  END IF;

  -- ============================================================
  -- PHASE 6: Clean auth schema — delete everything except admin
  -- Order: child tables first, then users last
  -- ============================================================
  RAISE NOTICE 'Phase 6: Cleaning auth schema...';

  DELETE FROM auth.identities WHERE user_id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  auth.identities deleted: %', rows_deleted;

  DELETE FROM auth.mfa_amr_claims WHERE user_id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  auth.mfa_amr_claims deleted: %', rows_deleted;

  DELETE FROM auth.refresh_tokens WHERE user_id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  auth.refresh_tokens deleted: %', rows_deleted;

  DELETE FROM auth.sessions WHERE user_id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  auth.sessions deleted: %', rows_deleted;

  DELETE FROM auth.users WHERE id != admin_uuid;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  auth.users deleted: %', rows_deleted;

  -- ============================================================
  -- PHASE 7: Clean storage objects owned by non-admin users
  -- ============================================================
  RAISE NOTICE 'Phase 7: Cleaning storage objects...';

  DELETE FROM storage.objects WHERE owner != admin_uuid::text;
  GET DIAGNOSTICS rows_deleted = ROW_COUNT;
  RAISE NOTICE '  storage.objects deleted: %', rows_deleted;

  RAISE NOTICE '===== PRODUCTION WIPE COMPLETE =====';

EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'ERROR: %', SQLERRM;
  RAISE;
END $$;
