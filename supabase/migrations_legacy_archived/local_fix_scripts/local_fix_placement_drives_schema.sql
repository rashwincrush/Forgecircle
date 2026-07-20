-- Align local placement_drives schema with the API expectations.
-- Applies only to local dev DB; NOT a migration.

BEGIN;

-- Rename existing columns to canonical names used by the placement API.
ALTER TABLE public.placement_drives RENAME COLUMN name TO title;
ALTER TABLE public.placement_drives RENAME COLUMN starts_at TO open_at;
ALTER TABLE public.placement_drives RENAME COLUMN ends_at TO close_at;

-- Add missing canonical columns.
ALTER TABLE public.placement_drives
  ADD COLUMN IF NOT EXISTS company_id uuid REFERENCES public.companies(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS academic_year text NOT NULL DEFAULT '2025-26',
  ADD COLUMN IF NOT EXISTS season text NOT NULL DEFAULT 'autumn',
  ADD COLUMN IF NOT EXISTS drive_type text NOT NULL DEFAULT 'campus',
  ADD COLUMN IF NOT EXISTS updated_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS is_deleted boolean NOT NULL DEFAULT false;

-- Ensure tenant_id has a usable default for inserts that omit it.
ALTER TABLE public.placement_drives ALTER COLUMN tenant_id SET DEFAULT public.current_tenant_id();

-- Add CHECK constraints (drop existing if names conflict, then create).
ALTER TABLE public.placement_drives
  DROP CONSTRAINT IF EXISTS placement_drives_drive_type_check,
  ADD CONSTRAINT placement_drives_drive_type_check CHECK (drive_type IN ('campus', 'pool', 'virtual', 'walk_in'));

ALTER TABLE public.placement_drives
  DROP CONSTRAINT IF EXISTS placement_drives_season_check,
  ADD CONSTRAINT placement_drives_season_check CHECK (season IN ('spring', 'summer', 'autumn', 'winter'));

ALTER TABLE public.placement_drives
  DROP CONSTRAINT IF EXISTS placement_drives_status_check,
  ADD CONSTRAINT placement_drives_status_check CHECK (status IN ('draft', 'open', 'closed', 'cancelled'));

-- Indexes for FKs and common filters.
CREATE INDEX IF NOT EXISTS idx_placement_drives_company_id ON public.placement_drives(company_id);
CREATE INDEX IF NOT EXISTS idx_placement_drives_created_by ON public.placement_drives(created_by);
CREATE INDEX IF NOT EXISTS idx_placement_drives_updated_by ON public.placement_drives(updated_by);
CREATE INDEX IF NOT EXISTS idx_placement_drives_status_active ON public.placement_drives(status) WHERE is_deleted = false;
CREATE INDEX IF NOT EXISTS idx_placement_drives_tenant_id ON public.placement_drives(tenant_id);

COMMIT;
