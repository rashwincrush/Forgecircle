-- 025_tenant_id_backfill.sql
-- Backfill nullable tenant_id on audit/log/ops tables and enforce the
-- tenant-owned root NOT NULL invariant.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- Backfill tenant_id from related profile/user columns where possible
-- -----------------------------------------------------------------------------

UPDATE forge.ai_usage_logs
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = ai_usage_logs.user_id
  AND ai_usage_logs.tenant_id IS NULL;

UPDATE forge.audit_events
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = audit_events.actor_id
  AND audit_events.tenant_id IS NULL;

UPDATE forge.mentorship_requests
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = mentorship_requests.requester_id
  AND mentorship_requests.tenant_id IS NULL;

UPDATE forge.notification_preferences
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = notification_preferences.user_id
  AND notification_preferences.tenant_id IS NULL;

UPDATE forge.rate_limits
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = rate_limits.user_id
  AND rate_limits.tenant_id IS NULL;

UPDATE forge.security_events
SET tenant_id = p.tenant_id
FROM forge.profiles p
WHERE p.id = security_events.user_id
  AND security_events.tenant_id IS NULL;

-- -----------------------------------------------------------------------------
-- Enforce tenant_id NOT NULL on all target tables
-- -----------------------------------------------------------------------------

ALTER TABLE forge.admin_analytics_audit_log  ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.ai_usage_logs              ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.audit_events               ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.mentorship_requests          ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.notification_preferences     ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.rate_limits                  ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.security_events              ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.storage_backup_log           ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.storage_backup_summaries     ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE forge.whatsapp_webhook_log         ALTER COLUMN tenant_id SET NOT NULL;
