-- ============================================================================
-- TELEGRAM BOT WEBHOOK SETUP
-- Date: 2026-06-15
-- Purpose:
--   1. Create telegram_verification_tokens table for deep linking
--   2. Add RLS policies
--   3. Add cleanup function for expired tokens
-- ============================================================================

-- ============================================================================
-- 1. VERIFICATION TOKENS TABLE
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.telegram_verification_tokens (
  token uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  created_at timestamptz DEFAULT now(),
  expires_at timestamptz DEFAULT (now() + interval '10 minutes')
);

-- Index for fast token lookup
CREATE INDEX IF NOT EXISTS idx_telegram_tokens_user
  ON public.telegram_verification_tokens(user_id);

CREATE INDEX IF NOT EXISTS idx_telegram_tokens_expires
  ON public.telegram_verification_tokens(expires_at);

-- RLS: Users can only see their own tokens
ALTER TABLE public.telegram_verification_tokens ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'telegram_verification_tokens' AND policyname = 'tokens_select_own') THEN
    CREATE POLICY tokens_select_own ON public.telegram_verification_tokens
      FOR SELECT TO authenticated USING (user_id = auth.uid());
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'telegram_verification_tokens' AND policyname = 'tokens_insert_own') THEN
    CREATE POLICY tokens_insert_own ON public.telegram_verification_tokens
      FOR INSERT TO authenticated WITH CHECK (user_id = auth.uid());
  END IF;

  IF NOT EXISTS (SELECT 1 FROM pg_policies WHERE tablename = 'telegram_verification_tokens' AND policyname = 'tokens_delete_own') THEN
    CREATE POLICY tokens_delete_own ON public.telegram_verification_tokens
      FOR DELETE TO authenticated USING (user_id = auth.uid());
  END IF;
END $$;

-- ============================================================================
-- 2. CLEANUP EXPIRED TOKENS (cron or manual)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.cleanup_expired_telegram_tokens()
RETURNS void
LANGUAGE sql
SECURITY DEFINER
SET search_path = 'public'
AS $$
  DELETE FROM public.telegram_verification_tokens WHERE expires_at < now();
$$;

COMMENT ON FUNCTION public.cleanup_expired_telegram_tokens() IS
'Removes expired Telegram verification tokens. Run via pg_cron or manually.';

-- ============================================================================
-- 3. GRANT PERMISSIONS
-- ============================================================================

GRANT SELECT, INSERT, DELETE ON public.telegram_verification_tokens TO authenticated;
