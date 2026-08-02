-- ═══════════════════════════════════════════════════════════════════
-- Console Error Fix Migration Part 6 — 2026-07-31
-- Fix resolve_news_tenant to fall back to tenant_id / current_tenant_id()
-- ═══════════════════════════════════════════════════════════════════

BEGIN;

CREATE OR REPLACE FUNCTION public.resolve_news_tenant(p_tenant_id uuid)
RETURNS uuid
LANGUAGE plpgsql SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT COALESCE(default_tenant_id, tenant_id) FROM public.profiles WHERE id = v_user_id
  ));

  IF v_tenant_id IS NULL THEN
    -- Fall back to current_tenant_id() which handles single-tenant mode
    v_tenant_id := public.current_tenant_id();
  END IF;

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No active tenant context' USING ERRCODE = '42501';
  END IF;

  RETURN v_tenant_id;
END;
$function$;

GRANT EXECUTE ON FUNCTION public.resolve_news_tenant(uuid) TO authenticated;

COMMIT;

NOTIFY pgrst, 'reload schema';
