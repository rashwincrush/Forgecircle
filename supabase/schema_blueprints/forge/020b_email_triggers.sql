-- 020b_email_triggers.sql
-- Recreate email/audit triggers in forge after helper functions exist.

SET search_path = forge, public;

DROP TRIGGER IF EXISTS trg_email_queue_updated_at ON forge.email_queue;
CREATE TRIGGER trg_email_queue_updated_at
  BEFORE UPDATE ON forge.email_queue
  FOR EACH ROW EXECUTE FUNCTION forge.update_timestamp();

DROP TRIGGER IF EXISTS email_queue_trigger ON forge.email_queue;
CREATE TRIGGER email_queue_trigger
  AFTER INSERT ON forge.email_queue
  FOR EACH ROW EXECUTE FUNCTION forge.trigger_send_email();

DROP TRIGGER IF EXISTS trg_email_preferences_updated_at ON forge.email_preferences;
CREATE TRIGGER trg_email_preferences_updated_at
  BEFORE UPDATE ON forge.email_preferences
  FOR EACH ROW EXECUTE FUNCTION forge.update_timestamp();

DROP TRIGGER IF EXISTS trg_hard_bounce_auto_suppress ON forge.email_logs;
CREATE TRIGGER trg_hard_bounce_auto_suppress
  AFTER INSERT OR UPDATE ON forge.email_logs
  FOR EACH ROW EXECUTE FUNCTION forge.auto_suppress_hard_bounce();
