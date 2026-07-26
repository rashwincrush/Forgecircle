-- 021m_check_rate_limit.sql
-- Forge-schema version of check_rate_limit used by job_apply and other RPCs.

SET search_path = forge, public;

CREATE OR REPLACE FUNCTION forge.check_rate_limit(
  p_user_id uuid,
  p_action text,
  p_max_tokens integer,
  p_refill_interval_seconds integer DEFAULT 60
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_bucket RECORD;
  v_now TIMESTAMPTZ := NOW();
  v_refill_amount INTEGER;
  v_allowed BOOLEAN := false;
BEGIN
  SELECT * INTO v_bucket
  FROM forge.rate_limit_buckets
  WHERE user_id = p_user_id::text AND action = p_action
  FOR UPDATE;

  IF v_bucket IS NULL THEN
    INSERT INTO forge.rate_limit_buckets (user_id, action, tokens, last_refill)
    VALUES (p_user_id::text, p_action, p_max_tokens - 1, v_now);
    RETURN jsonb_build_object('allowed', true, 'remaining', p_max_tokens - 1);
  END IF;

  v_refill_amount := FLOOR(EXTRACT(EPOCH FROM (v_now - v_bucket.last_refill)) / p_refill_interval_seconds);
  IF v_refill_amount > 0 THEN
    v_bucket.tokens := LEAST(v_bucket.tokens + v_refill_amount, p_max_tokens);
    v_bucket.last_refill := v_now;
  END IF;

  IF v_bucket.tokens > 0 THEN
    v_bucket.tokens := v_bucket.tokens - 1;
    v_allowed := true;
  END IF;

  UPDATE forge.rate_limit_buckets
  SET tokens = v_bucket.tokens, last_refill = v_bucket.last_refill
  WHERE id = v_bucket.id;

  RETURN jsonb_build_object('allowed', v_allowed, 'remaining', v_bucket.tokens, 'action', p_action);
END;
$$;

REVOKE ALL ON FUNCTION forge.check_rate_limit(uuid, text, integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.check_rate_limit(uuid, text, integer, integer) TO authenticated, service_role;
