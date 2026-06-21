-- Fix BOTH mentor status guard triggers to allow rejected -> pending resubmission
-- A rejected mentor applicant should be able to change their own status back to pending.

-- Fix 1: protect_mentors_admin_columns (from schema.sql)
CREATE OR REPLACE FUNCTION public.protect_mentors_admin_columns()
RETURNS TRIGGER
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $$
BEGIN
  IF get_user_role(auth.uid()) NOT IN ('admin','super_admin') THEN
    -- Allow users to resubmit their own rejected application (rejected -> pending)
    IF OLD.status = 'rejected' AND NEW.status = 'pending' AND NEW.user_id = auth.uid() THEN
      RETURN NEW;
    END IF;
    
    IF NEW.status IS DISTINCT FROM OLD.status THEN
      RAISE EXCEPTION 'Only admin can change mentor status';
    END IF;
  END IF;
  RETURN NEW;
END$$;

-- Fix 2: mentors_enforce_status_admin_only (from 20260615_mentors_rls_fix.sql)
CREATE OR REPLACE FUNCTION public.mentors_enforce_status_admin_only()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF NEW.status IS DISTINCT FROM OLD.status THEN
    -- Allow users to resubmit their own rejected application (rejected -> pending)
    IF OLD.status = 'rejected' AND NEW.status = 'pending' AND NEW.user_id = auth.uid() THEN
      RETURN NEW;
    END IF;
    
    IF NOT public.is_site_admin() THEN
      RAISE EXCEPTION 'Only admins can update mentor status'
        USING ERRCODE = 'insufficient_privilege';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;
