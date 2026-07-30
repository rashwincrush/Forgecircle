-- Fix: tenant_invitations check constraint was missing the canonical institute_owner role.

BEGIN;

ALTER TABLE public.tenant_invitations
DROP CONSTRAINT IF EXISTS tenant_invitations_role_check;

ALTER TABLE public.tenant_invitations
ADD CONSTRAINT tenant_invitations_role_check
CHECK (role = ANY (ARRAY[
  'admin'::text,
  'member'::text,
  'placement_officer'::text,
  'mentor'::text,
  'alumni'::text,
  'student'::text,
  'employer'::text,
  'institute_owner'::text
]));

COMMIT;
