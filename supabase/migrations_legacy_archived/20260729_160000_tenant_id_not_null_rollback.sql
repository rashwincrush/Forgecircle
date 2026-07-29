-- Rollback for 20260729_160000_tenant_id_not_null

BEGIN;

ALTER TABLE public.role_assignment_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.data_protection_officers ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.failed_login_attempts ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.import_batch_rows ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.onboarding_sessions ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.parental_consents ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.platform_permission_bundles ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.security_events ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.super_admin_role_changes ALTER COLUMN tenant_id DROP NOT NULL;

COMMIT;
