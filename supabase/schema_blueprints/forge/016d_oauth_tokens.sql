-- 016d_oauth_tokens.sql
-- OAuth token storage for third-party integrations (Google Calendar, etc.).

SET search_path = forge, public;

CREATE TABLE IF NOT EXISTS forge.oauth_tokens (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id       uuid NOT NULL REFERENCES forge.profiles(id) ON DELETE CASCADE,
  provider      text NOT NULL,
  access_token  text,
  refresh_token text,
  expires_at    timestamptz,
  scope         text,
  updated_at    timestamptz NOT NULL DEFAULT now(),
  created_at    timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, provider)
);

ALTER TABLE forge.oauth_tokens ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='oauth_tokens'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.oauth_tokens', pol_name); END LOOP;
END $$;

CREATE POLICY oauth_tokens_select_owner_or_service
  ON forge.oauth_tokens FOR SELECT TO authenticated, service_role
  USING (user_id = auth.uid() OR auth.role() = 'service_role');

CREATE POLICY oauth_tokens_write_owner_or_service
  ON forge.oauth_tokens FOR ALL TO authenticated, service_role
  USING (user_id = auth.uid() OR auth.role() = 'service_role')
  WITH CHECK (user_id = auth.uid() OR auth.role() = 'service_role');

CREATE INDEX IF NOT EXISTS idx_oauth_tokens_user_provider ON forge.oauth_tokens(user_id, provider);
