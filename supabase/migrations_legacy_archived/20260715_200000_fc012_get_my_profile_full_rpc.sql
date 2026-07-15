-- FC-012: Track get_my_profile_full RPC in migration history
-- Date: 2026-07-15
--
-- This RPC was previously applied directly to the live database without a
-- migration file. It is used by the frontend profile service (services/profile.js)
-- to fetch the current user's full profile row, bypassing Column-Level Security
-- restrictions on sensitive columns (phone, email, etc.) for self-profile access.
--
-- The function already exists in the database; this migration is idempotent
-- and serves to close the migration tracking gap identified in FC-012 audit.

BEGIN;

CREATE OR REPLACE FUNCTION public.get_my_profile_full()
RETURNS SETOF public.profiles
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT * FROM public.profiles WHERE id = auth.uid();
$$;

ALTER FUNCTION public.get_my_profile_full() OWNER TO postgres;

COMMENT ON FUNCTION public.get_my_profile_full() IS
  'SECURITY DEFINER RPC that returns the full profile row for the authenticated user. Bypasses Column-Level Security to allow self-profile access to sensitive columns (phone, email). Used by frontend services/profile.js.';

COMMIT;
