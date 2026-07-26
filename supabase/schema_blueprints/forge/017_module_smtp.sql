-- 017_module_smtp.sql
-- Canonical SMTP settings for the forge schema.

SET search_path = forge, public;

CREATE TABLE IF NOT EXISTS forge.smtp_settings (
  id                    uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id             uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  provider_name         text NOT NULL,
  is_active             boolean NOT NULL DEFAULT true,
  smtp_host             text,
  smtp_port             integer,
  smtp_username         text,
  smtp_password         text,
  use_tls               boolean NOT NULL DEFAULT true,
  from_email            text NOT NULL,
  from_name             text,
  reply_to_email        text,
  api_key               text,
  webhook_secret        text,
  daily_limit           integer NOT NULL DEFAULT 1000,
  rate_limit_per_second integer NOT NULL DEFAULT 10,
  metadata              jsonb,
  created_at            timestamptz NOT NULL DEFAULT now(),
  updated_at            timestamptz NOT NULL DEFAULT now(),
  created_by            uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  UNIQUE(tenant_id, provider_name)
);

ALTER TABLE forge.smtp_settings ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='smtp_settings'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.smtp_settings', pol_name); END LOOP;
END $$;

CREATE POLICY smtp_settings_select_authenticated
  ON forge.smtp_settings FOR SELECT TO authenticated
  USING (tenant_id = (select auth.uid() as uid) OR forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY smtp_settings_manage_admin
  ON forge.smtp_settings FOR ALL TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.settings.manage') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE INDEX IF NOT EXISTS idx_smtp_settings_tenant_active ON forge.smtp_settings(tenant_id, is_active);

-- ------------------------------------------------------------------------------
-- Function: get_active_smtp_settings
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_active_smtp_settings(p_tenant_id uuid DEFAULT NULL)
RETURNS TABLE(
  id uuid,
  provider_name text,
  smtp_host text,
  smtp_port integer,
  smtp_username text,
  from_email text,
  from_name text,
  reply_to_email text,
  daily_limit integer,
  rate_limit_per_second integer,
  is_active boolean
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM forge.profiles WHERE id = auth.uid()
  ));

  IF NOT forge.has_tenant_permission(v_tenant_id, 'tenant.settings.manage')
     AND NOT forge.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Unauthorized: settings access required';
  END IF;

  RETURN QUERY
  SELECT
    s.id,
    s.provider_name,
    s.smtp_host,
    s.smtp_port,
    s.smtp_username,
    s.from_email,
    s.from_name,
    s.reply_to_email,
    s.daily_limit,
    s.rate_limit_per_second,
    s.is_active
  FROM forge.smtp_settings s
  WHERE s.tenant_id = v_tenant_id AND s.is_active = TRUE
  LIMIT 1;
END;
$$;

-- ------------------------------------------------------------------------------
-- Function: upsert_smtp_settings
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.upsert_smtp_settings(
  p_tenant_id uuid,
  p_provider_name text,
  p_is_active boolean,
  p_smtp_host text,
  p_smtp_port integer,
  p_smtp_username text,
  p_smtp_password text,
  p_use_tls boolean,
  p_from_email text,
  p_from_name text,
  p_reply_to_email text,
  p_api_key text,
  p_webhook_secret text,
  p_daily_limit integer,
  p_rate_limit_per_second integer
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_settings_id uuid;
  v_tenant_id uuid;
BEGIN
  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM forge.profiles WHERE id = auth.uid()
  ));

  IF NOT forge.has_tenant_permission(v_tenant_id, 'tenant.settings.manage')
     AND NOT forge.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Unauthorized: settings access required';
  END IF;

  IF p_is_active = TRUE THEN
    UPDATE forge.smtp_settings
    SET is_active = FALSE
    WHERE tenant_id = v_tenant_id;
  END IF;

  INSERT INTO forge.smtp_settings (
    tenant_id, provider_name, is_active, smtp_host, smtp_port, smtp_username, smtp_password,
    use_tls, from_email, from_name, reply_to_email, api_key, webhook_secret,
    daily_limit, rate_limit_per_second, created_by
  )
  VALUES (
    v_tenant_id, p_provider_name, p_is_active, p_smtp_host, p_smtp_port, p_smtp_username,
    p_smtp_password, p_use_tls, p_from_email, p_from_name, p_reply_to_email, p_api_key,
    p_webhook_secret, p_daily_limit, p_rate_limit_per_second, auth.uid()
  )
  ON CONFLICT (tenant_id, provider_name)
  DO UPDATE SET
    is_active = EXCLUDED.is_active,
    smtp_host = EXCLUDED.smtp_host,
    smtp_port = EXCLUDED.smtp_port,
    smtp_username = EXCLUDED.smtp_username,
    smtp_password = EXCLUDED.smtp_password,
    use_tls = EXCLUDED.use_tls,
    from_email = EXCLUDED.from_email,
    from_name = EXCLUDED.from_name,
    reply_to_email = EXCLUDED.reply_to_email,
    api_key = EXCLUDED.api_key,
    webhook_secret = EXCLUDED.webhook_secret,
    daily_limit = EXCLUDED.daily_limit,
    rate_limit_per_second = EXCLUDED.rate_limit_per_second,
    updated_at = now(),
    created_by = EXCLUDED.created_by
  RETURNING id INTO v_settings_id;

  RETURN v_settings_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.get_active_smtp_settings(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_active_smtp_settings(uuid) TO authenticated, service_role;

REVOKE ALL ON FUNCTION forge.upsert_smtp_settings(uuid, text, boolean, text, integer, text, text, boolean, text, text, text, text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.upsert_smtp_settings(uuid, text, boolean, text, integer, text, text, boolean, text, text, text, text, text, integer, integer) TO authenticated, service_role;
