-- Health check RPC: lightweight ping for monitoring
-- Returns current timestamp + DB version for uptime monitoring
CREATE OR REPLACE FUNCTION public.health_check()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN jsonb_build_object(
    'status', 'ok',
    'timestamp', now(),
    'version', current_setting('server_version'),
    'db', current_database()
  );
END;
$$;

-- Allow anonymous access for health checks (no PII, just status)
GRANT EXECUTE ON FUNCTION public.health_check() TO anon, authenticated;
