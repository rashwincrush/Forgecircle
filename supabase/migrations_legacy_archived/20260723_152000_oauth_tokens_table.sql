-- Dedicated table for storing OAuth tokens (Google Calendar, etc.)
-- Replaces storing tokens in auth.users.app_metadata
-- Security audit chunk BO fix (2026-07-23)

CREATE TABLE IF NOT EXISTS public.oauth_tokens (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES auth.users(id) ON DELETE CASCADE,
  provider text NOT NULL CHECK (provider IN ('google', 'linkedin', 'microsoft')),
  access_token text NOT NULL,
  refresh_token text,
  expires_at timestamptz,
  scope text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id, provider)
);

-- Enable RLS
ALTER TABLE public.oauth_tokens ENABLE ROW LEVEL SECURITY;

-- Policy: Users can only access their own OAuth tokens
CREATE POLICY oauth_tokens_owner_select ON public.oauth_tokens
  FOR SELECT TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY oauth_tokens_owner_insert ON public.oauth_tokens
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid());

CREATE POLICY oauth_tokens_owner_update ON public.oauth_tokens
  FOR UPDATE TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY oauth_tokens_owner_delete ON public.oauth_tokens
  FOR DELETE TO authenticated
  USING (user_id = auth.uid());

-- Index for fast lookups
CREATE INDEX IF NOT EXISTS idx_oauth_tokens_user_provider ON public.oauth_tokens(user_id, provider);

-- Revoke anon access
REVOKE ALL ON public.oauth_tokens FROM anon, PUBLIC;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.oauth_tokens TO authenticated;
GRANT ALL ON public.oauth_tokens TO service_role;
