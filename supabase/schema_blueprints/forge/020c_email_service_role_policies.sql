-- 020c_email_service_role_policies.sql
-- Service-role permissive policies for email/notification infrastructure.
-- Authenticated users still access via the partial per-user/per-tenant policies.

SET search_path = forge, public;

DROP POLICY IF EXISTS email_queue_service_all ON forge.email_queue;
CREATE POLICY email_queue_service_all ON forge.email_queue
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS email_logs_service_all ON forge.email_logs;
CREATE POLICY email_logs_service_all ON forge.email_logs
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS email_suppression_service_all ON forge.email_suppression;
CREATE POLICY email_suppression_service_all ON forge.email_suppression
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS email_rate_limits_service_all ON forge.email_rate_limits;
CREATE POLICY email_rate_limits_service_all ON forge.email_rate_limits
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS email_webhook_events_service_all ON forge.email_webhook_events;
CREATE POLICY email_webhook_events_service_all ON forge.email_webhook_events
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS email_consent_audit_service_all ON forge.email_consent_audit;
CREATE POLICY email_consent_audit_service_all ON forge.email_consent_audit
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS alert_transition_suggestions_service_all ON forge.alert_transition_suggestions;
CREATE POLICY alert_transition_suggestions_service_all ON forge.alert_transition_suggestions
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS push_mock_outbox_service_all ON forge.push_mock_outbox;
CREATE POLICY push_mock_outbox_service_all ON forge.push_mock_outbox
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);

DROP POLICY IF EXISTS whatsapp_mock_outbox_service_all ON forge.whatsapp_mock_outbox;
CREATE POLICY whatsapp_mock_outbox_service_all ON forge.whatsapp_mock_outbox
  AS PERMISSIVE FOR ALL TO service_role USING (true) WITH CHECK (true);
