-- Compatibility additions for the legacy mentorship E2E seed script.
-- Adds columns/tables the seed expects and updates tenant_id defaults so
-- service-role inserts (which have no auth.uid()) fall back to the default tenant.

BEGIN;

-- ----------------------------------------------------------------------------
-- 1. Tenant fallback defaults for service-role inserts
-- ----------------------------------------------------------------------------
ALTER TABLE public.mentors
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
ALTER TABLE public.mentees
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
ALTER TABLE public.mentorship_requests
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
ALTER TABLE public.mentorship_relationships
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
ALTER TABLE public.mentorship_sessions
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);
ALTER TABLE public.user_blocks
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);

-- ----------------------------------------------------------------------------
-- 2. Extra profile columns the seed references
-- ----------------------------------------------------------------------------
ALTER TABLE public.profiles
    ALTER COLUMN tenant_id SET DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid);

ALTER TABLE public.profiles
    ADD COLUMN IF NOT EXISTS mentee_status text,
    ADD COLUMN IF NOT EXISTS primary_role text,
    ADD COLUMN IF NOT EXISTS is_mentor boolean DEFAULT false,
    ADD COLUMN IF NOT EXISTS mentor_status text;

-- ----------------------------------------------------------------------------
-- 3. sessions_history legacy table used by the seed script
-- ----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS public.sessions_history (
    id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
    mentor_id uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
    mentee_id uuid REFERENCES public.profiles(id) ON DELETE CASCADE,
    mentorship_request_id uuid REFERENCES public.mentorship_requests(id) ON DELETE SET NULL,
    scheduled_start_time timestamptz,
    scheduled_end_time timestamptz,
    duration_minutes integer,
    session_status text DEFAULT 'completed',
    notes text,
    mentor_feedback text,
    mentor_rating integer,
    mentee_feedback text,
    mentee_rating integer,
    meeting_url text,
    completion_reason text,
    created_at timestamptz DEFAULT now(),
    updated_at timestamptz DEFAULT now(),
    tenant_id uuid NOT NULL DEFAULT COALESCE(public.current_tenant_id(), '00000000-0000-0000-0000-000000000001'::uuid)
);

ALTER TABLE public.sessions_history ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.sessions_history FORCE ROW LEVEL SECURITY;

CREATE INDEX IF NOT EXISTS idx_sessions_history_mentor_id ON public.sessions_history(mentor_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_mentee_id ON public.sessions_history(mentee_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_request_id ON public.sessions_history(mentorship_request_id);
CREATE INDEX IF NOT EXISTS idx_sessions_history_tenant_id ON public.sessions_history(tenant_id);

DROP POLICY IF EXISTS sessions_history_tenant_isolation ON public.sessions_history;
CREATE POLICY sessions_history_tenant_isolation ON public.sessions_history
  AS RESTRICTIVE FOR ALL TO authenticated
  USING (tenant_id = public.current_tenant_id())
  WITH CHECK (tenant_id = public.current_tenant_id());

DROP POLICY IF EXISTS sessions_history_participants ON public.sessions_history;
CREATE POLICY sessions_history_participants ON public.sessions_history
  FOR ALL TO authenticated
  USING (mentor_id = ( SELECT auth.uid() AS uid) OR mentee_id = ( SELECT auth.uid() AS uid) OR public.is_admin_like(( SELECT auth.uid() AS uid)))
  WITH CHECK (mentor_id = ( SELECT auth.uid() AS uid) OR mentee_id = ( SELECT auth.uid() AS uid) OR public.is_admin_like(( SELECT auth.uid() AS uid)));

REVOKE ALL ON public.sessions_history FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE, DELETE ON public.sessions_history TO authenticated;

COMMIT;
