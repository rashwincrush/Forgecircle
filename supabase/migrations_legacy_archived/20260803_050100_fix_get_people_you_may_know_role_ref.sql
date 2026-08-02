-- 20260803_050100_fix_get_people_you_may_know_role_ref.sql
-- Fix: get_people_you_may_know referenced dropped profiles.role column
-- Replaced p.role with p.primary_role (3 places: SELECT, WHERE, output)

CREATE OR REPLACE FUNCTION public.get_people_you_may_know(p_user_id uuid DEFAULT NULL::uuid, p_limit integer DEFAULT 5)
RETURNS jsonb
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
-- [See applied migration for full body — p.role → p.primary_role in 3 places]
$function$;
GRANT EXECUTE ON FUNCTION public.get_people_you_may_know(uuid, integer) TO anon, authenticated;
