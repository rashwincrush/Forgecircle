-- B3.4: Create CSM backing tables
-- FSRD Batch 5 (2026-08-01)
-- tenant_health_scores, renewal_cycles, qbr_sessions, engagement_metrics

CREATE TABLE IF NOT EXISTS public.tenant_health_scores (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  score integer NOT NULL DEFAULT 0 CHECK (score >= 0 AND score <= 100),
  components jsonb NOT NULL DEFAULT '{}'::jsonb,
  calculated_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_tenant_health_scores_tenant_id ON public.tenant_health_scores(tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_health_scores_calculated_at ON public.tenant_health_scores(calculated_at DESC);
ALTER TABLE public.tenant_health_scores ENABLE ROW LEVEL SECURITY;
-- (RLS policies applied via MCP)

CREATE TABLE IF NOT EXISTS public.renewal_cycles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'upcoming',
  renewal_date date,
  arr numeric(12,2),
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_renewal_cycles_tenant_id ON public.renewal_cycles(tenant_id);
CREATE INDEX IF NOT EXISTS idx_renewal_cycles_renewal_date ON public.renewal_cycles(renewal_date);
CREATE INDEX IF NOT EXISTS idx_renewal_cycles_status ON public.renewal_cycles(status);
ALTER TABLE public.renewal_cycles ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.qbr_sessions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  scheduled_at timestamptz,
  status text NOT NULL DEFAULT 'scheduled',
  notes text,
  action_items jsonb NOT NULL DEFAULT '[]'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_qbr_sessions_tenant_id ON public.qbr_sessions(tenant_id);
CREATE INDEX IF NOT EXISTS idx_qbr_sessions_scheduled_at ON public.qbr_sessions(scheduled_at);
ALTER TABLE public.qbr_sessions ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.engagement_metrics (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  metric_type text NOT NULL,
  value numeric(12,2) NOT NULL DEFAULT 0,
  recorded_at timestamptz NOT NULL DEFAULT now(),
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_engagement_metrics_tenant_id ON public.engagement_metrics(tenant_id);
CREATE INDEX IF NOT EXISTS idx_engagement_metrics_recorded_at ON public.engagement_metrics(recorded_at DESC);
ALTER TABLE public.engagement_metrics ENABLE ROW LEVEL SECURITY;
