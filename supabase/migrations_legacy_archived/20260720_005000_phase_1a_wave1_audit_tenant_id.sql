-- Phase 1A Wave 1: Add tenant_id + scope_type to 14 audit tables
-- Mode: Implementation (approved by Ashwin 2026-07-20)
-- Pattern: Add nullable tenant_id with default tenant UUID, backfill from profiles, add index
-- NOT NULL constraint deferred to Phase 1B after verification
-- Rollback: ALTER TABLE ... DROP COLUMN tenant_id, DROP COLUMN scope_type

BEGIN;

-- Default tenant UUID (single-tenant transition value)
-- All existing rows get this value via column default + backfill

-- 1. activity_events (canonical audit table)
ALTER TABLE public.activity_events
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.activity_events ae
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ae.actor_id = p.id AND ae.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_activity_events_tenant_id ON public.activity_events(tenant_id);

-- 2. admin_actions
ALTER TABLE public.admin_actions
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_actions aa
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE aa.admin_id = p.id AND aa.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_actions_tenant_id ON public.admin_actions(tenant_id);

-- 3. admin_analytics_audit_log
ALTER TABLE public.admin_analytics_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_analytics_audit_log aa
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE aa.admin_id = p.id AND aa.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_analytics_audit_log_tenant_id ON public.admin_analytics_audit_log(tenant_id);

-- 4. admin_deletion_audit_log
ALTER TABLE public.admin_deletion_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_deletion_audit_log ad
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ad.actor_id = p.id AND ad.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_deletion_audit_log_tenant_id ON public.admin_deletion_audit_log(tenant_id);

-- 5. directory_audit_logs
ALTER TABLE public.directory_audit_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.directory_audit_logs da
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE da.actor_id = p.id AND da.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_directory_audit_logs_tenant_id ON public.directory_audit_logs(tenant_id);

-- 6. export_audit_logs
ALTER TABLE public.export_audit_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.export_audit_logs ea
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ea.actor_id = p.id AND ea.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_export_audit_logs_tenant_id ON public.export_audit_logs(tenant_id);

-- 7. group_audit_log
ALTER TABLE public.group_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.group_audit_log ga
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ga.actor_id = p.id AND ga.tenant_id IS NULL;

-- Also backfill from groups.tenant_id for rows where actor doesn't match a profile
UPDATE public.group_audit_log ga
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE ga.group_id = g.id AND ga.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_group_audit_log_tenant_id ON public.group_audit_log(tenant_id);

-- 8. job_portal_audit_log
ALTER TABLE public.job_portal_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.job_portal_audit_log jp
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE jp.performed_by = p.id AND jp.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_job_portal_audit_log_tenant_id ON public.job_portal_audit_log(tenant_id);

-- 9. mentorship_audit_log
ALTER TABLE public.mentorship_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.mentorship_audit_log ma
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ma.actor_id = p.id AND ma.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_mentorship_audit_log_tenant_id ON public.mentorship_audit_log(tenant_id);

-- 10. mentorship_schedule_audit
ALTER TABLE public.mentorship_schedule_audit
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.mentorship_schedule_audit ms
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ms.performed_by = p.id AND ms.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_mentorship_schedule_audit_tenant_id ON public.mentorship_schedule_audit(tenant_id);

-- 11. news_audit_log
ALTER TABLE public.news_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.news_audit_log na
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE na.actor_id = p.id AND na.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_news_audit_log_tenant_id ON public.news_audit_log(tenant_id);

-- 12. news_comment_audit_log
ALTER TABLE public.news_comment_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.news_comment_audit_log nc
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE nc.actor_id = p.id AND nc.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_news_comment_audit_log_tenant_id ON public.news_comment_audit_log(tenant_id);

-- 13. notification_audit
ALTER TABLE public.notification_audit
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.notification_audit na
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE na.created_by = p.id AND na.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_notification_audit_tenant_id ON public.notification_audit(tenant_id);

-- 14. notification_audit_log (no direct user FK; backfill from recipient_id)
ALTER TABLE public.notification_audit_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.notification_audit_log nal
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE nal.recipient_id = p.id AND nal.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_notification_audit_log_tenant_id ON public.notification_audit_log(tenant_id);

COMMIT;
