-- 016b_rate_limit_user_id_text.sql
-- rate_limit_buckets.user_id must accept both UUID user ids and string IP/client identifiers.

SET search_path = forge, public;

ALTER TABLE forge.rate_limit_buckets ALTER COLUMN user_id TYPE text;

CREATE OR REPLACE FUNCTION forge.check_rate_limit_db(
  p_action text,
  p_user_id text,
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
  SELECT * INTO v_bucket
  FROM forge.rate_limit_buckets
  WHERE user_id = p_user_id AND action = p_action
  FOR UPDATE;

  IF NOT FOUND THEN
    INSERT INTO forge.rate_limit_buckets(user_id, action, tokens, last_refill)
    VALUES (p_user_id, p_action, p_max_tokens - 1, v_now);
    RETURN QUERY SELECT true, p_max_tokens - 1, v_now + v_refill_interval;
    RETURN;
  END IF;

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

  RETURN QUERY SELECT false, 0, v_bucket.last_refill + v_refill_interval;
END;
$$;

REVOKE ALL ON FUNCTION forge.check_rate_limit_db(text, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_rate_limit_db(text, text, integer, integer) TO service_role, authenticated;
