-- ============================================================
-- PRODUCTION WIPE SCRIPT v5
-- Fixes: Disables ALL user triggers on ALL public tables before wipe
-- This prevents audit triggers from firing during deletion.
-- Admin: ashwinproject2024@gmail.com
-- Admin ID: 6bc13e35-c00b-4985-9e38-8cc6b183ba32
-- Run as ONE block. Irreversible.
-- ============================================================

DO $$
DECLARE
  admin_uuid UUID := '6bc13e35-c00b-4985-9e38-8cc6b183ba32';
  super_admin_role_id UUID;
  trigger_table RECORD;
  t RECORD;
  rows_deleted INT;
BEGIN
  RAISE NOTICE '===== PRODUCTION WIPE START =====';

  -- PHASE 0: Disable ALL user triggers on ALL public tables
  FOR trigger_table IN
    SELECT tablename FROM pg_tables WHERE schemaname = 'public'
  LOOP
    BEGIN
      EXECUTE format('ALTER TABLE public.%I DISABLE TRIGGER USER', trigger_table.tablename);
    EXCEPTION WHEN OTHERS THEN
      NULL; -- Some tables may not have user triggers; ignore
    END;
  END LOOP;
  RAISE NOTICE 'Disabled all user triggers on public tables';

  -- PHASE 1: Null FK references in config tables (NO ACTION constraints)
  UPDATE public.email_templates SET created_by = NULL
  WHERE created_by IS NOT NULL AND created_by != admin_uuid;

  UPDATE public.email_template_versions SET changed_by = NULL
  WHERE changed_by IS NOT NULL AND changed_by != admin_uuid;

  -- PHASE 2: Null self-referencing profile FKs
  UPDATE public.profiles SET deleted_by = NULL
  WHERE deleted_by IS NOT NULL AND deleted_by != admin_uuid;

  UPDATE public.profiles SET verification_reviewed_by = NULL
  WHERE verification_reviewed_by IS NOT NULL AND verification_reviewed_by != admin_uuid;

  -- PHASE 3: Delete ALL user-data tables in dependency order (deepest first)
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
      -- CONFIG TABLES TO PRESERVE (DO NOT DELETE)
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
    RAISE NOTICE 'Deleted from %: % rows', t.tbl, rows_deleted;
  END LOOP;

  -- PHASE 4: Delete all non-admin profiles
  DELETE FROM public.profiles WHERE id != admin_uuid;

  -- PHASE 5: Restore admin role assignment
  SELECT id INTO super_admin_role_id FROM public.roles WHERE name = 'super_admin' LIMIT 1;
  IF super_admin_role_id IS NOT NULL THEN
    INSERT INTO public.user_roles (profile_id, role_id, assigned_by)
    VALUES (admin_uuid, super_admin_role_id, admin_uuid);
    RAISE NOTICE 'Re-assigned super_admin role';
  END IF;

  -- PHASE 6: Delete auth data (except admin)
  DELETE FROM auth.identities WHERE user_id != admin_uuid;
  DELETE FROM auth.mfa_amr_claims WHERE user_id != admin_uuid;
  DELETE FROM auth.refresh_tokens WHERE user_id != admin_uuid;
  DELETE FROM auth.sessions WHERE user_id != admin_uuid;
  DELETE FROM auth.users WHERE id != admin_uuid;

  -- PHASE 7: Delete storage objects (non-admin)
  DELETE FROM storage.objects WHERE owner != admin_uuid::text;

  -- PHASE 8: Re-enable ALL user triggers on ALL public tables
  FOR trigger_table IN
    SELECT tablename FROM pg_tables WHERE schemaname = 'public'
  LOOP
    BEGIN
      EXECUTE format('ALTER TABLE public.%I ENABLE TRIGGER USER', trigger_table.tablename);
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END LOOP;
  RAISE NOTICE 'Re-enabled all user triggers on public tables';

  RAISE NOTICE '===== WIPE COMPLETE =====';

EXCEPTION WHEN OTHERS THEN
  -- Re-enable triggers even on failure
  FOR trigger_table IN
    SELECT tablename FROM pg_tables WHERE schemaname = 'public'
  LOOP
    BEGIN
      EXECUTE format('ALTER TABLE public.%I ENABLE TRIGGER USER', trigger_table.tablename);
    EXCEPTION WHEN OTHERS THEN
      NULL;
    END;
  END LOOP;
  RAISE NOTICE 'ERROR: %', SQLERRM;
  RAISE;
END $$;
