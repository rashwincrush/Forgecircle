-- ============================================================
-- Phase 2 Reverse Validation Fixes
-- ============================================================
-- Issues found during reverse validation (UI → DB trace):
-- 1. account_deletion_requests.user_id NOT NULL but no default — frontend insert fails
-- 2. privacy_incidents RLS only allows super_admin, but frontend route allows admin too
-- 3. set_grievance_deadline function has mutable search_path (security advisor)
-- ============================================================

-- 1. Fix: Add default auth.uid() to account_deletion_requests.user_id
ALTER TABLE public.account_deletion_requests
  ALTER COLUMN user_id SET DEFAULT auth.uid();

-- 2. Fix: privacy_incidents RLS — allow admin AND super_admin (matching frontend route)
DROP POLICY IF EXISTS privacy_incidents_select_super_admin ON public.privacy_incidents;
DROP POLICY IF EXISTS privacy_incidents_write_super_admin ON public.privacy_incidents;

CREATE POLICY privacy_incidents_select_admin
  ON public.privacy_incidents
  FOR SELECT
  TO authenticated
  USING (public.is_platform_admin(auth.uid()));

CREATE POLICY privacy_incidents_write_admin
  ON public.privacy_incidents
  FOR ALL
  TO authenticated
  USING (public.is_platform_admin(auth.uid()))
  WITH CHECK (public.is_platform_admin(auth.uid()));

-- 3. Fix: set_grievance_deadline search_path
CREATE OR REPLACE FUNCTION public.set_grievance_deadline()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NEW.grievance_deadline IS NULL THEN
    NEW.grievance_deadline := NOW() + INTERVAL '90 days';
  END IF;
  RETURN NEW;
END;
$function$;
