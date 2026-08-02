-- Migration: 20260805_120000_fix_get_hot_institutions_platform_check
-- Purpose: CIRCLE-1164 — Fix get_hot_institutions RPC to match spec:
--   1. Add p_limit parameter (default 10)
--   2. Query sandbox_sessions in last 30 days (not just sandbox_leads)
--   3. Return { institution_name, session_count, last_session_at, discipline }
--   4. Add platform role check (platform roles only)
--   5. SECURITY DEFINER, safe search_path

BEGIN;

-- Drop old no-arg overload (anon-executable, no platform check)
DROP FUNCTION IF EXISTS public.get_hot_institutions();

CREATE OR REPLACE FUNCTION public.get_hot_institutions(p_limit int DEFAULT 10)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL OR NOT public.has_platform_permission_for_user(v_user_id, 'platform.tenants.manage') THEN
    RAISE EXCEPTION 'Only platform administrators can access hot institutions data' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(jsonb_agg(row_to_json(t)), '[]'::jsonb)
  FROM (
    SELECT
      sl.institution_name,
      count(ss.id) AS session_count,
      max(ss.started_at) AS last_session_at,
      sl.discipline
    FROM public.sandbox_sessions ss
    JOIN public.sandbox_leads sl ON ss.lead_id = sl.id
    WHERE ss.created_at > now() - interval '30 days'
    GROUP BY sl.institution_name, sl.discipline
    ORDER BY session_count DESC
    LIMIT p_limit
  ) t;
END;
$$;

-- Revoke anon EXECUTE (platform-only via function body check, but also restrict at grant level)
REVOKE EXECUTE ON FUNCTION public.get_hot_institutions(int) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_hot_institutions(int) TO authenticated, service_role;

COMMIT;
