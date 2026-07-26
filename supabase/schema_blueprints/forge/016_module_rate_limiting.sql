-- 016_module_rate_limiting.sql
-- Module: distributed rate limiting for Edge Functions.
-- Replaces the missing public.check_rate_limit_db RPC with a canonical forge implementation.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- Table: rate_limit_buckets
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.rate_limit_buckets (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id     uuid NOT NULL,
  action      text NOT NULL,
  tokens      integer NOT NULL,
  last_refill timestamptz NOT NULL DEFAULT now(),
  created_at  timestamptz NOT NULL DEFAULT now(),
  UNIQUE (user_id, action)
);

ALTER TABLE forge.rate_limit_buckets ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='rate_limit_buckets'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.rate_limit_buckets', pol_name); END LOOP;
END $$;

CREATE POLICY rate_limit_buckets_service_only
  ON forge.rate_limit_buckets FOR ALL TO service_role
  USING (true) WITH CHECK (true);

CREATE INDEX IF NOT EXISTS idx_rate_limit_buckets_lookup ON forge.rate_limit_buckets(user_id, action);

-- ------------------------------------------------------------------------------
-- Function: check_rate_limit_db
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.check_rate_limit_db(
  p_action text,
  p_user_id uuid,
  p_max_tokens integer,
  p_refill_seconds integer
)
RETURNS TABLE(allowed boolean, remaining integer, reset_at timestamptz)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_bucket forge.rate_limit_buckets%ROWTYPE;
  v_now timestamptz := now();
  v_refill_interval interval := make_interval(secs => p_refill_seconds);
BEGIN
  -- Lock the bucket row for the user/action pair.
  SELECT * INTO v_bucket
  FROM forge.rate_limit_buckets
  WHERE user_id = p_user_id AND action = p_action
  FOR UPDATE;

  IF NOT FOUND THEN
    -- No bucket exists: create one with one token consumed.
    INSERT INTO forge.rate_limit_buckets(user_id, action, tokens, last_refill)
    VALUES (p_user_id, p_action, p_max_tokens - 1, v_now);
    RETURN QUERY SELECT true, p_max_tokens - 1, v_now + v_refill_interval;
    RETURN;
  END IF;

  -- Refill bucket if the window has elapsed.
  IF v_now - v_bucket.last_refill >= v_refill_interval THEN
    v_bucket.tokens := p_max_tokens - 1;
    v_bucket.last_refill := v_now;
    UPDATE forge.rate_limit_buckets
    SET tokens = v_bucket.tokens, last_refill = v_bucket.last_refill
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_now + v_refill_interval;
    RETURN;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    UPDATE forge.rate_limit_buckets
    SET tokens = v_bucket.tokens
    WHERE id = v_bucket.id;
    RETURN QUERY SELECT true, v_bucket.tokens, v_bucket.last_refill + v_refill_interval;
    RETURN;
  END IF;

  -- No tokens left, deny.
  RETURN QUERY SELECT false, 0, v_bucket.last_refill + v_refill_interval;
END;
$$;

-- Revoke defaults and grant only service role / authenticated with permission.
REVOKE ALL ON FUNCTION forge.check_rate_limit_db(text, uuid, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_rate_limit_db(text, uuid, integer, integer) TO service_role, authenticated;
