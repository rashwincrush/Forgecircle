-- 020d_email_preferences_rls.sql
-- ForgeCircle forge Schema — Email preferences table and RLS.
-- User-scoped preference row; no tenant_id because it belongs to the auth identity.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- Table: email_preferences
-- -----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS forge.email_preferences (
  id                     uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id                uuid NOT NULL UNIQUE REFERENCES forge.profiles(id) ON DELETE CASCADE,
  email                  text,
  transactional_enabled  boolean NOT NULL DEFAULT true,
  marketing_enabled      boolean NOT NULL DEFAULT false,
  job_alerts_enabled     boolean NOT NULL DEFAULT true,
  event_updates_enabled  boolean NOT NULL DEFAULT true,
  mentorship_enabled     boolean NOT NULL DEFAULT true,
  messaging_enabled      boolean NOT NULL DEFAULT true,
  quiet_hours_enabled    boolean NOT NULL DEFAULT false,
  quiet_hours_start      time,
  quiet_hours_end        time,
  timezone               text,
  created_at             timestamptz NOT NULL DEFAULT now(),
  updated_at             timestamptz NOT NULL DEFAULT now(),
  newsletter_enabled     boolean NOT NULL DEFAULT false
);

CREATE INDEX IF NOT EXISTS idx_email_preferences_user_id
  ON forge.email_preferences(user_id);

-- -----------------------------------------------------------------------------
-- RLS
-- -----------------------------------------------------------------------------

ALTER TABLE forge.email_preferences ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS email_preferences_select_own ON forge.email_preferences;
DROP POLICY IF EXISTS email_preferences_insert_own ON forge.email_preferences;
DROP POLICY IF EXISTS email_preferences_update_own ON forge.email_preferences;
DROP POLICY IF EXISTS email_preferences_delete_own ON forge.email_preferences;

CREATE POLICY email_preferences_select_own
  ON forge.email_preferences FOR SELECT TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY email_preferences_insert_own
  ON forge.email_preferences FOR INSERT TO authenticated
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY email_preferences_update_own
  ON forge.email_preferences FOR UPDATE TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid))
  WITH CHECK (user_id = (SELECT auth.uid() AS uid));

CREATE POLICY email_preferences_delete_own
  ON forge.email_preferences FOR DELETE TO authenticated
  USING (user_id = (SELECT auth.uid() AS uid));

-- -----------------------------------------------------------------------------
-- Grants
-- -----------------------------------------------------------------------------

GRANT SELECT, INSERT, UPDATE, DELETE ON forge.email_preferences TO authenticated;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.email_preferences TO service_role;
