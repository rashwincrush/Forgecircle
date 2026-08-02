-- Fix recommend_events_for_user RPC — GROUP BY and SELECT INTO errors
-- Applied via Supabase MCP on 2026-08-02
-- Root cause: ORDER BY/LIMIT at top level conflicted with jsonb_agg + count(*)
--             and SELECT without INTO in plpgsql block
-- Fix: Wrap the query in a subquery and use SELECT INTO v_result + RETURN

CREATE OR REPLACE FUNCTION public.recommend_events_for_user(
  p_user_id uuid DEFAULT NULL::uuid,
  p_limit integer DEFAULT 10,
  p_offset integer DEFAULT 0
)
RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
    DECLARE
      v_profile_id uuid := COALESCE(p_user_id, auth.uid());
      v_tenant_id uuid;
      v_result jsonb;
    BEGIN
      IF v_profile_id IS NULL THEN
        RAISE EXCEPTION 'Authentication required';
      END IF;
      SELECT tenant_id INTO v_tenant_id FROM profiles WHERE id = v_profile_id;
      SELECT jsonb_build_object(
        'items', COALESCE(jsonb_agg(jsonb_build_object(
          'id', sub.id, 'title', sub.title, 'start_at', sub.start_at, 'location', sub.location
        )), '[]'::jsonb),
        'total_count', count(*)
      )
      INTO v_result
      FROM (
        SELECT e.id, e.title, e.start_at, e.location
        FROM events e
        WHERE e.start_at >= now()
          AND (v_tenant_id IS NULL OR e.tenant_id = v_tenant_id)
        ORDER BY e.start_at ASC
        LIMIT greatest(1, least(p_limit, 50))
        OFFSET greatest(0, p_offset)
      ) sub;
      RETURN v_result;
    END;
    $function$;
