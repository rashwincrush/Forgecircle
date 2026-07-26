-- 021_infrastructure_tables.sql
-- Minimal infrastructure tables for security alerts, storage backups, and webhook logging.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- security_events
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.security_events (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES forge.tenants(id) ON DELETE CASCADE DEFAULT (forge.current_tenant_id()),
  event_type text NOT NULL,
  severity text NOT NULL DEFAULT 'low',
  user_id uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  details jsonb DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.security_events ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS security_events_service_all ON forge.security_events;
CREATE POLICY security_events_service_all ON forge.security_events
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS security_events_select_admin ON forge.security_events;
CREATE POLICY security_events_select_admin ON forge.security_events
  AS PERMISSIVE FOR SELECT TO authenticated
  USING (forge.has_platform_permission('platform.tenants.manage') OR tenant_id = forge.current_tenant_id());

CREATE INDEX IF NOT EXISTS idx_security_events_tenant_id ON forge.security_events(tenant_id);
CREATE INDEX IF NOT EXISTS idx_security_events_user_id ON forge.security_events(user_id);
CREATE INDEX IF NOT EXISTS idx_security_events_event_type ON forge.security_events(event_type);
CREATE INDEX IF NOT EXISTS idx_security_events_created_at ON forge.security_events(created_at DESC);

-- ------------------------------------------------------------------------------
-- storage_backup_log
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.storage_backup_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES forge.tenants(id) ON DELETE CASCADE DEFAULT (forge.current_tenant_id()),
  bucket_name text NOT NULL,
  file_name text NOT NULL,
  file_id text,
  file_size bigint DEFAULT 0,
  file_type text DEFAULT 'unknown',
  last_modified timestamptz,
  backup_timestamp timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.storage_backup_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS storage_backup_log_service_all ON forge.storage_backup_log;
CREATE POLICY storage_backup_log_service_all ON forge.storage_backup_log
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE INDEX IF NOT EXISTS idx_storage_backup_log_tenant_id ON forge.storage_backup_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_storage_backup_log_backup_timestamp ON forge.storage_backup_log(backup_timestamp DESC);

-- ------------------------------------------------------------------------------
-- storage_backup_summaries
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.storage_backup_summaries (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES forge.tenants(id) ON DELETE CASCADE DEFAULT (forge.current_tenant_id()),
  backup_timestamp timestamptz NOT NULL DEFAULT now(),
  bucket_count integer DEFAULT 0,
  file_count integer DEFAULT 0,
  total_size_bytes bigint DEFAULT 0,
  status text NOT NULL DEFAULT 'completed',
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.storage_backup_summaries ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS storage_backup_summaries_service_all ON forge.storage_backup_summaries;
CREATE POLICY storage_backup_summaries_service_all ON forge.storage_backup_summaries
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE INDEX IF NOT EXISTS idx_storage_backup_summaries_tenant_id ON forge.storage_backup_summaries(tenant_id);
CREATE INDEX IF NOT EXISTS idx_storage_backup_summaries_backup_timestamp ON forge.storage_backup_summaries(backup_timestamp DESC);

-- ------------------------------------------------------------------------------
-- whatsapp_webhook_log
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.whatsapp_webhook_log (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid REFERENCES forge.tenants(id) ON DELETE CASCADE DEFAULT (forge.current_tenant_id()),
  webhook_event_id text NOT NULL UNIQUE,
  raw_payload jsonb NOT NULL DEFAULT '{}'::jsonb,
  received_at timestamptz NOT NULL DEFAULT now(),
  processed boolean NOT NULL DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.whatsapp_webhook_log ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS whatsapp_webhook_log_service_all ON forge.whatsapp_webhook_log;
CREATE POLICY whatsapp_webhook_log_service_all ON forge.whatsapp_webhook_log
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

CREATE INDEX IF NOT EXISTS idx_whatsapp_webhook_log_webhook_event_id ON forge.whatsapp_webhook_log(webhook_event_id);
CREATE INDEX IF NOT EXISTS idx_whatsapp_webhook_log_processed ON forge.whatsapp_webhook_log(processed);
CREATE INDEX IF NOT EXISTS idx_whatsapp_webhook_log_tenant_id ON forge.whatsapp_webhook_log(tenant_id);
