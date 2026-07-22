-- CIRCLE-302: Add tenant_id to groups root table (idempotent)
-- Live state: column and index already exist; this migration ensures the FK is aligned.

BEGIN;

-- Add column if missing (e.g. fresh local reset from baseline).
ALTER TABLE public.groups
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

-- Ensure NOT NULL once a backfill default is in place. On a fresh reset this is safe.
ALTER TABLE public.groups
  ALTER COLUMN tenant_id SET NOT NULL;

-- Supporting index for tenant-scoped RLS and queries.
CREATE INDEX IF NOT EXISTS idx_groups_tenant_id ON public.groups(tenant_id);

-- Foreign-key alignment to tenants.id.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'groups_tenant_id_fkey'
      AND conrelid = 'public.groups'::regclass
  ) THEN
    ALTER TABLE public.groups
      ADD CONSTRAINT groups_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.groups
      VALIDATE CONSTRAINT groups_tenant_id_fkey;
  END IF;
END $$;

COMMIT;
