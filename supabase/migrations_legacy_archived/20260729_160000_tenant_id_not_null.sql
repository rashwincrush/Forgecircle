-- Migration: Set tenant_id NOT NULL on 9 tenant-scoped root tables.
-- Date: 2026-07-29

BEGIN;

ALTER TABLE public.role_assignment_log ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.data_protection_officers ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.failed_login_attempts ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.import_batch_rows ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.onboarding_sessions ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.parental_consents ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.platform_permission_bundles ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.security_events ALTER COLUMN tenant_id SET NOT NULL;
ALTER TABLE public.super_admin_role_changes ALTER COLUMN tenant_id SET NOT NULL;

COMMIT;
