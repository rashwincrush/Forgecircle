-- ============================================================================
-- IP-Based Rate Limiting
-- Prevents brute force attacks and API abuse from specific IPs
-- ============================================================================

BEGIN;

-- IP rate limit tracking table
CREATE TABLE IF NOT EXISTS public.ip_rate_limits (
  ip_address    text        NOT NULL,
  endpoint      text        NOT NULL,
  window_start  timestamptz NOT NULL DEFAULT now(),
  request_count int         NOT NULL DEFAULT 1,
  blocked_until timestamptz,
  PRIMARY KEY (ip_address, endpoint, window_start)
);

-- Index for fast lookups
CREATE INDEX IF NOT EXISTS idx_ip_rate_limits_ip_endpoint 
  ON public.ip_rate_limits(ip_address, endpoint);

-- Only service_role can write; no direct user access
ALTER TABLE public.ip_rate_limits ENABLE ROW LEVEL SECURITY;
CREATE POLICY "ip_rate_limits_no_direct_access" ON public.ip_rate_limits
  FOR ALL USING (false);

-- Function: check and increment IP rate limit
-- Returns true if request is allowed, false if rate limited
CREATE OR REPLACE FUNCTION public.check_ip_rate_limit(
  p_endpoint   text,
  p_max_req    int     DEFAULT 100,
  p_window_min int     DEFAULT 15
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_ip          text;
  v_window_start timestamptz;
  v_count       int;
  v_blocked_until timestamptz;
BEGIN
  -- Extract IP from request headers (Supabase sets this from x-forwarded-for)
  v_ip := coalesce(
    current_setting('request.headers', true)::jsonb->>'x-forwarded-for',
    current_setting('request.headers', true)::jsonb->>'x-real-ip',
    'unknown'
  );
  
  -- Use 'unknown' IP as a special case — don't block, just log
  IF v_ip = 'unknown' THEN
    RETURN true;
  END IF;
  
  -- Take first IP if comma-separated (proxy chain)
  v_ip := split_part(v_ip, ',', 1);
  v_ip := trim(v_ip);
  
  v_window_start := date_trunc('minute', now()) - 
    ((extract(minute FROM now())::int % p_window_min) * interval '1 minute');

  -- Check if currently blocked
  SELECT blocked_until INTO v_blocked_until
  FROM public.ip_rate_limits
  WHERE ip_address = v_ip 
    AND endpoint = p_endpoint
    AND blocked_until > now()
  LIMIT 1;
  
  IF v_blocked_until IS NOT NULL THEN
    RETURN false;
  END IF;

  -- Upsert request count in current window
  INSERT INTO public.ip_rate_limits (ip_address, endpoint, window_start, request_count)
  VALUES (v_ip, p_endpoint, v_window_start, 1)
  ON CONFLICT (ip_address, endpoint, window_start)
  DO UPDATE SET request_count = ip_rate_limits.request_count + 1
  RETURNING request_count INTO v_count;

  -- Block if over limit
  IF v_count > p_max_req THEN
    UPDATE public.ip_rate_limits
    SET blocked_until = now() + interval '1 hour'
    WHERE ip_address = v_ip 
      AND endpoint = p_endpoint
      AND window_start = v_window_start;
    RETURN false;
  END IF;

  RETURN true;
END;
$$;

-- Cleanup job: remove old rate limit records (keep last 24h)
CREATE OR REPLACE FUNCTION public.cleanup_ip_rate_limits()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  DELETE FROM public.ip_rate_limits
  WHERE window_start < now() - interval '24 hours'
    AND (blocked_until IS NULL OR blocked_until < now());
END;
$$;

GRANT EXECUTE ON FUNCTION public.check_ip_rate_limit(text, int, int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.cleanup_ip_rate_limits() TO service_role;

COMMIT;
