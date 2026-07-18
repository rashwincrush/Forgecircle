-- Phase 1A Wave 3-5: Add tenant_id to remaining 16 Tier 1 roots
-- Wave 3: alumni_giving_items, content_approvals, mentorship_programs, job_portal_config, programs, departments
-- Wave 4: admin_impersonation_sessions, admin_narratives, ai_usage_logs, export_requests, system_alerts, system_analytics
-- Wave 5: activity_log, activity_logs, mentorships, networking_groups
-- Pattern: Add nullable tenant_id (default tenant UUID), backfill from profiles or default, add index
-- Rollback: ALTER TABLE ... DROP COLUMN tenant_id

BEGIN;

-- Wave 3: Tenant-owned catalogs

-- alumni_giving_items (backfill from created_by → profiles)
ALTER TABLE public.alumni_giving_items
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.alumni_giving_items agi
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE agi.created_by = p.id AND agi.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_alumni_giving_items_tenant_id ON public.alumni_giving_items(tenant_id);

-- content_approvals (backfill from creator_id → profiles)
ALTER TABLE public.content_approvals
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.content_approvals ca
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ca.creator_id = p.id AND ca.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_content_approvals_tenant_id ON public.content_approvals(tenant_id);

-- mentorship_programs (no user col → default tenant)
ALTER TABLE public.mentorship_programs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

CREATE INDEX IF NOT EXISTS idx_mentorship_programs_tenant_id ON public.mentorship_programs(tenant_id);

-- job_portal_config (no user col → default tenant)
ALTER TABLE public.job_portal_config
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

CREATE INDEX IF NOT EXISTS idx_job_portal_config_tenant_id ON public.job_portal_config(tenant_id);

-- programs (no user col → default tenant)
ALTER TABLE public.programs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

CREATE INDEX IF NOT EXISTS idx_programs_tenant_id ON public.programs(tenant_id);

-- departments (no user col → default tenant)
ALTER TABLE public.departments
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

CREATE INDEX IF NOT EXISTS idx_departments_tenant_id ON public.departments(tenant_id);

-- Wave 4: Admin/platform scope

-- admin_impersonation_sessions (backfill from admin_id → profiles)
ALTER TABLE public.admin_impersonation_sessions
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.admin_impersonation_sessions ais
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ais.admin_id = p.id AND ais.tenant_id IS NULL;

-- Fallback from target_user_id
UPDATE public.admin_impersonation_sessions ais
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE ais.target_user_id = p.id AND ais.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_impersonation_sessions_tenant_id ON public.admin_impersonation_sessions(tenant_id);

-- admin_narratives (backfill from admin_id → profiles; keep college_id for now)
ALTER TABLE public.admin_narratives
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.admin_narratives an
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE an.admin_id = p.id AND an.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_admin_narratives_tenant_id ON public.admin_narratives(tenant_id);

-- ai_usage_logs (backfill from user_id → profiles; keep college_id for now)
ALTER TABLE public.ai_usage_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.ai_usage_logs au
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE au.user_id = p.id AND au.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_tenant_id ON public.ai_usage_logs(tenant_id);

-- export_requests (backfill from requester_id → profiles)
ALTER TABLE public.export_requests
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.export_requests er
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE er.requester_id = p.id AND er.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_export_requests_tenant_id ON public.export_requests(tenant_id);

-- system_alerts (backfill from resolved_by → profiles; add scope_type)
ALTER TABLE public.system_alerts
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'tenant' NOT NULL;

UPDATE public.system_alerts sa
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE sa.resolved_by = p.id AND sa.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_system_alerts_tenant_id ON public.system_alerts(tenant_id);

-- system_analytics (no user col → default tenant; add scope_type)
ALTER TABLE public.system_analytics
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  ADD COLUMN IF NOT EXISTS scope_type text DEFAULT 'platform' NOT NULL;

CREATE INDEX IF NOT EXISTS idx_system_analytics_tenant_id ON public.system_analytics(tenant_id);

-- Wave 5: Legacy roots

-- activity_log (backfill from user_id → profiles)
ALTER TABLE public.activity_log
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.activity_log al
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE al.user_id = p.id AND al.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_activity_log_tenant_id ON public.activity_log(tenant_id);

-- activity_logs (backfill from profile_id → profiles)
ALTER TABLE public.activity_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.activity_logs al
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE al.profile_id = p.id AND al.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_activity_logs_tenant_id ON public.activity_logs(tenant_id);

-- mentorships (backfill from mentor_id → profiles)
ALTER TABLE public.mentorships
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.mentorships m
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE m.mentor_id = p.id AND m.tenant_id IS NULL;

-- Fallback from mentee_id
UPDATE public.mentorships m
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE m.mentee_id = p.id AND m.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_mentorships_tenant_id ON public.mentorships(tenant_id);

-- networking_groups (no user col → default tenant)
ALTER TABLE public.networking_groups
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

CREATE INDEX IF NOT EXISTS idx_networking_groups_tenant_id ON public.networking_groups(tenant_id);

COMMIT;
