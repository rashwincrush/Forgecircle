-- Phase 1A Wave 2: Add tenant_id to 6 business root tables with live data
-- Tables: dm_threads, email_logs, email_queue, news, resources, support_tickets
-- Pattern: Add nullable tenant_id (default tenant UUID), backfill from profiles, add index
-- Rollback: ALTER TABLE ... DROP COLUMN tenant_id

BEGIN;

-- 1. dm_threads (backfill from user_a → profiles.tenant_id)
ALTER TABLE public.dm_threads
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.dm_threads dt
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE dt.user_a = p.id AND dt.tenant_id IS NULL;

-- Fallback: backfill from user_b if user_a didn't match
UPDATE public.dm_threads dt
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE dt.user_b = p.id AND dt.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_dm_threads_tenant_id ON public.dm_threads(tenant_id);

-- 2. email_logs (backfill from recipient_user_id → profiles.tenant_id)
ALTER TABLE public.email_logs
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.email_logs el
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE el.recipient_user_id = p.id AND el.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_email_logs_tenant_id ON public.email_logs(tenant_id);

-- 3. email_queue (backfill from recipient_user_id → profiles.tenant_id)
ALTER TABLE public.email_queue
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.email_queue eq
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE eq.recipient_user_id = p.id AND eq.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_email_queue_tenant_id ON public.email_queue(tenant_id);

-- 4. news (backfill from author_id → profiles.tenant_id)
ALTER TABLE public.news
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.news n
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE n.author_id = p.id AND n.tenant_id IS NULL;

-- Fallback: backfill from group_id → groups.tenant_id
UPDATE public.news n
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE n.group_id = g.id AND n.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_news_tenant_id ON public.news(tenant_id);

-- 5. resources (backfill from created_by → profiles.tenant_id)
ALTER TABLE public.resources
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.resources r
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE r.created_by = p.id AND r.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_resources_tenant_id ON public.resources(tenant_id);

-- 6. support_tickets (backfill from user_id → profiles.tenant_id)
ALTER TABLE public.support_tickets
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.support_tickets st
  SET tenant_id = p.tenant_id
  FROM public.profiles p
  WHERE st.user_id = p.id AND st.tenant_id IS NULL;

CREATE INDEX IF NOT EXISTS idx_support_tickets_tenant_id ON public.support_tickets(tenant_id);

COMMIT;
