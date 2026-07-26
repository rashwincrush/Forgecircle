-- 014_module_service_logs.sql
-- Module: service and analytics logs needed by Edge Functions before full canonical migration.
-- These tables/views are compatibility surfaces while the product migrates to
-- forge.audit_events and forge.tenant_module_entitlements as the SSOT.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- View: activity_events (compatibility projection over canonical audit_events)
-- ------------------------------------------------------------------------------
CREATE OR REPLACE VIEW forge.activity_events AS
SELECT
  id,
  actor_id,
  actor_platform_role AS actor_role,
  action_code,
  action_code AS action_label,
  entity_type,
  entity_id,
  NULLIF(metadata->>'entity_name', '') AS entity_name,
  metadata,
  before_data AS old_values,
  after_data AS new_values,
  request_id AS route,
  'system' AS source,
  metadata->'impact' AS impact,
  NULL::inet AS ip_address,
  user_agent_hash AS user_agent,
  created_at,
  metadata->>'idempotency_key' AS idempotency_key,
  tenant_id,
  scope_type
FROM forge.audit_events;

COMMENT ON VIEW forge.activity_events IS 'Read-only compatibility view over forge.audit_events for legacy Edge Functions';

-- ------------------------------------------------------------------------------
-- Table: ai_usage_logs
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.ai_usage_logs (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id         uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  feature         text NOT NULL,
  action          text NOT NULL,
  model_used      text,
  status          text NOT NULL DEFAULT 'success',
  input_length    integer,
  output_summary  text,
  metadata        jsonb,
  error_message   text,
  input_tokens    integer,
  output_tokens   integer,
  created_at      timestamptz NOT NULL DEFAULT now(),
  college_id      uuid,
  tenant_id       uuid REFERENCES forge.tenants(id) ON DELETE SET NULL
);

COMMENT ON TABLE forge.ai_usage_logs IS 'Audit log for AI feature usage. Compatibility surface for Edge Functions.';

ALTER TABLE forge.ai_usage_logs ENABLE ROW LEVEL SECURITY;

-- Drop any existing policies to allow re-application
DO $$
DECLARE
  pol_name text;
BEGIN
  FOR pol_name IN
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'forge' AND tablename = 'ai_usage_logs'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON forge.ai_usage_logs', pol_name);
  END LOOP;
END $$;

CREATE POLICY ai_usage_logs_read_own
  ON forge.ai_usage_logs
  FOR SELECT
  TO authenticated
  USING (user_id = auth.uid() OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY ai_usage_logs_insert_service
  ON forge.ai_usage_logs
  FOR INSERT
  TO service_role
  WITH CHECK (true);

CREATE POLICY ai_usage_logs_manage_service
  ON forge.ai_usage_logs
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ------------------------------------------------------------------------------
-- Table: admin_analytics_audit_log
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.admin_analytics_audit_log (
  id              uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  admin_id        uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  function_name   text NOT NULL,
  parameters      jsonb,
  created_at      timestamptz NOT NULL DEFAULT now(),
  tenant_id       uuid REFERENCES forge.tenants(id) ON DELETE SET NULL
);

COMMENT ON TABLE forge.admin_analytics_audit_log IS 'Audit log for admin analytics RPC access. Compatibility surface.';

ALTER TABLE forge.admin_analytics_audit_log ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE
  pol_name text;
BEGIN
  FOR pol_name IN
    SELECT policyname
    FROM pg_policies
    WHERE schemaname = 'forge' AND tablename = 'admin_analytics_audit_log'
  LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON forge.admin_analytics_audit_log', pol_name);
  END LOOP;
END $$;

CREATE POLICY admin_analytics_audit_log_read_own_or_admin
  ON forge.admin_analytics_audit_log
  FOR SELECT
  TO authenticated
  USING (admin_id = auth.uid() OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY admin_analytics_audit_log_insert_service
  ON forge.admin_analytics_audit_log
  FOR INSERT
  TO service_role
  WITH CHECK (true);

CREATE POLICY admin_analytics_audit_log_manage_service
  ON forge.admin_analytics_audit_log
  FOR ALL
  TO service_role
  USING (true)
  WITH CHECK (true);

-- ------------------------------------------------------------------------------
-- Indexes
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_user_id ON forge.ai_usage_logs(user_id);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_feature ON forge.ai_usage_logs(feature);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_created_at ON forge.ai_usage_logs(created_at);

CREATE INDEX IF NOT EXISTS idx_activity_events_actor_id ON forge.audit_events(actor_id);
CREATE INDEX IF NOT EXISTS idx_activity_events_entity_type ON forge.audit_events(entity_type);
CREATE INDEX IF NOT EXISTS idx_activity_events_created_at ON forge.audit_events(created_at);

CREATE INDEX IF NOT EXISTS idx_admin_analytics_audit_log_admin_id ON forge.admin_analytics_audit_log(admin_id);
CREATE INDEX IF NOT EXISTS idx_admin_analytics_audit_log_created_at ON forge.admin_analytics_audit_log(created_at);
