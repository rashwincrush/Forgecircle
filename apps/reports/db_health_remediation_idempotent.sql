-- Remediation for db_health_check.sql schema-level failures (idempotent)

DO $$
BEGIN
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.user_invitations'::regclass AND contype = 'p') THEN
    ALTER TABLE public.user_invitations ADD PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.failed_login_attempts'::regclass AND contype = 'p') THEN
    ALTER TABLE public.failed_login_attempts ADD PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.password_history'::regclass AND contype = 'p') THEN
    ALTER TABLE public.password_history ADD PRIMARY KEY (id);
  END IF;
  IF NOT EXISTS (SELECT 1 FROM pg_constraint WHERE conrelid = 'public.user_sessions'::regclass AND contype = 'p') THEN
    ALTER TABLE public.user_sessions ADD PRIMARY KEY (id);
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_super_admin_role_changes_target_user_id ON public.super_admin_role_changes(target_user_id);
CREATE INDEX IF NOT EXISTS idx_super_admin_role_changes_requested_by ON public.super_admin_role_changes(requested_by);
CREATE INDEX IF NOT EXISTS idx_institution_settings_updated_by ON public.institution_settings(updated_by);
