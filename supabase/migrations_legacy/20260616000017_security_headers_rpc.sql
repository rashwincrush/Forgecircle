-- ============================================================================
-- Security response context for API governance
-- Adds security metadata to RPC responses for monitoring
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.get_security_context()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  RETURN jsonb_build_object(
    'authenticated', auth.uid() IS NOT NULL,
    'user_id', auth.uid(),
    'role', auth.role(),
    'timestamp', now(),
    'api_version', '1.0'
  );
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_security_context() TO authenticated;

COMMIT;
