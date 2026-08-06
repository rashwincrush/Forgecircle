-- Migration: 20260807_050100_db_health_fixes
-- Purpose: Resolve the 3 remaining DB health check failures:
--   1. auth_rls_initplan — replace direct auth.uid() with wrapped (SELECT auth.uid() AS uid).
--   2. tenant_root_nullable_tenant_id — set platform_role_audit_log.tenant_id NOT NULL.
--   3. unindexed_fk — add covering indexes for the 4 flagged foreign keys.

-- ============================================================================
-- 1. Fix RLS policies that use direct auth.uid() / is_admin_like(auth.uid())
-- ============================================================================

-- landing_page_templates_manage (ALL, authenticated)
DROP POLICY IF EXISTS "landing_page_templates_manage" ON public.landing_page_templates;
CREATE POLICY "landing_page_templates_manage"
  ON public.landing_page_templates
  FOR ALL
  TO authenticated
  USING (public.is_admin_like((SELECT auth.uid() AS uid)))
  WITH CHECK (public.is_admin_like((SELECT auth.uid() AS uid)));

-- platform_role_audit_log_insert (INSERT, authenticated)
DROP POLICY IF EXISTS "platform_role_audit_log_insert" ON public.platform_role_audit_log;
CREATE POLICY "platform_role_audit_log_insert"
  ON public.platform_role_audit_log
  FOR INSERT
  TO authenticated
  WITH CHECK ((SELECT auth.uid() AS uid) = actor_user_id);

-- platform_role_audit_log_read_platform (SELECT, authenticated)
DROP POLICY IF EXISTS "platform_role_audit_log_read_platform" ON public.platform_role_audit_log;
CREATE POLICY "platform_role_audit_log_read_platform"
  ON public.platform_role_audit_log
  FOR SELECT
  TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.platform_memberships pm
    WHERE pm.user_id = (SELECT auth.uid() AS uid)
      AND pm.is_active = true
      AND pm.platform_role = ANY (ARRAY['platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum])
  ));

-- platform_settings_read (SELECT, authenticated)
DROP POLICY IF EXISTS "platform_settings_read" ON public.platform_settings;
CREATE POLICY "platform_settings_read"
  ON public.platform_settings
  FOR SELECT
  TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.platform_memberships pm
    WHERE pm.user_id = (SELECT auth.uid() AS uid)
      AND pm.is_active = true
      AND pm.platform_role = ANY (ARRAY['platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum])
  ));

-- platform_settings_write (ALL, authenticated)
DROP POLICY IF EXISTS "platform_settings_write" ON public.platform_settings;
CREATE POLICY "platform_settings_write"
  ON public.platform_settings
  FOR ALL
  TO authenticated
  USING (EXISTS (
    SELECT 1
    FROM public.platform_memberships pm
    WHERE pm.user_id = (SELECT auth.uid() AS uid)
      AND pm.is_active = true
      AND pm.platform_role = ANY (ARRAY['platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum])
      AND pm.platform_role = 'platform_admin'::public.platform_role_enum
  ))
  WITH CHECK (EXISTS (
    SELECT 1
    FROM public.platform_memberships pm
    WHERE pm.user_id = (SELECT auth.uid() AS uid)
      AND pm.is_active = true
      AND pm.platform_role = ANY (ARRAY['platform_owner'::public.platform_role_enum, 'platform_admin'::public.platform_role_enum])
  ));

-- ============================================================================
-- 2. Set platform_role_audit_log.tenant_id NOT NULL
-- ============================================================================

ALTER TABLE public.platform_role_audit_log
  ALTER COLUMN tenant_id SET NOT NULL;

-- ============================================================================
-- 3. Add covering indexes for unindexed foreign keys
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_platform_settings_updated_by
  ON public.platform_settings (updated_by);

CREATE INDEX IF NOT EXISTS idx_platform_owner_role_changes_resolved_by
  ON public.platform_owner_role_changes (resolved_by);

CREATE INDEX IF NOT EXISTS idx_platform_role_audit_log_actor_user_id
  ON public.platform_role_audit_log (actor_user_id);

CREATE INDEX IF NOT EXISTS idx_platform_role_audit_log_tenant_id
  ON public.platform_role_audit_log (tenant_id);
