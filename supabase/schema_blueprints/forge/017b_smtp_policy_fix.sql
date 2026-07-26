-- 017b_smtp_policy_fix.sql
SET search_path = forge, public;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='smtp_settings'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.smtp_settings', pol_name); END LOOP;
END $$;

CREATE POLICY smtp_settings_select_authenticated
  ON forge.smtp_settings FOR SELECT TO authenticated
  USING (tenant_id = auth.uid() OR forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY smtp_settings_manage_admin
  ON forge.smtp_settings FOR ALL TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'));
