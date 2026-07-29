-- Migration: 20260730_120000_update_role_display_names
-- Date: 2026-07-30
-- Purpose: P1 naming alignment — update role_catalog display_name to match
--          the approved v5 tenant role hierarchy:
--          tenant_admin -> Institute Admin
--          admin -> Program Admin
-- Safety: UPDATEs are keyed on role `name`, which is immutable. Re-runnable.

BEGIN;

UPDATE public.role_catalog
SET display_name = 'Institute Admin',
    description = 'Institute administration (replaces super_admin)'
WHERE name = 'tenant_admin';

UPDATE public.role_catalog
SET display_name = 'Program Admin',
    description = 'Program-level admin with content and member management'
WHERE name = 'admin';

COMMIT;
