-- Fix: sync_membership_to_members must map legacy 'owner' role to 'admin'
-- The legacy group_memberships table uses ENUM ('owner','admin','member').
-- The active group_members table CHECK constraint rejects 'owner'.
-- This trigger update prevents schema-drift insert failures.

CREATE OR REPLACE FUNCTION public.sync_membership_to_members()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
BEGIN
  IF new.status = 'approved' THEN
    INSERT INTO public.group_members (group_id, user_id, role, status)
    VALUES (
      new.group_id,
      new.user_id,
      CASE WHEN new.role = 'owner' THEN 'admin' ELSE new.role::text END,
      'active'
    )
    ON CONFLICT (group_id, user_id) DO NOTHING;
  END IF;
  RETURN new;
END;
$$;
