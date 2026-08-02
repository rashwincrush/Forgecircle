-- Remediation for db_health_check.sql schema-level failures observed after RPC gap closure.
-- Idempotent; safe to re-run.

-- 1. Add primary keys to tables created in the gap-closure pass that lack them.
ALTER TABLE public.user_invitations ADD PRIMARY KEY (id);
ALTER TABLE public.failed_login_attempts ADD PRIMARY KEY (id);
ALTER TABLE public.password_history ADD PRIMARY KEY (id);
ALTER TABLE public.user_sessions ADD PRIMARY KEY (id);

-- 2. Add covering indexes for foreign keys missing them.
CREATE INDEX IF NOT EXISTS idx_super_admin_role_changes_target_user_id ON public.super_admin_role_changes(target_user_id);
CREATE INDEX IF NOT EXISTS idx_super_admin_role_changes_requested_by ON public.super_admin_role_changes(requested_by);
CREATE INDEX IF NOT EXISTS idx_institution_settings_updated_by ON public.institution_settings(updated_by);
