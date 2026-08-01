-- B4.3: Create AM backing tables
-- FSRD Batch 6 (2026-08-01)
-- contract_cycles, expansion_opportunities, nrr_snapshots

CREATE TABLE IF NOT EXISTS public.contract_cycles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  status text NOT NULL DEFAULT 'active',
  start_date date,
  end_date date,
  arr numeric(12,2),
  terms jsonb NOT NULL DEFAULT '{}'::jsonb,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_contract_cycles_tenant_id ON public.contract_cycles(tenant_id);
CREATE INDEX IF NOT EXISTS idx_contract_cycles_end_date ON public.contract_cycles(end_date);
CREATE INDEX IF NOT EXISTS idx_contract_cycles_status ON public.contract_cycles(status);
ALTER TABLE public.contract_cycles ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.expansion_opportunities (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  type text NOT NULL DEFAULT 'upsell',
  estimated_value numeric(12,2) NOT NULL DEFAULT 0,
  status text NOT NULL DEFAULT 'identified',
  notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_expansion_opportunities_tenant_id ON public.expansion_opportunities(tenant_id);
CREATE INDEX IF NOT EXISTS idx_expansion_opportunities_status ON public.expansion_opportunities(status);
ALTER TABLE public.expansion_opportunities ENABLE ROW LEVEL SECURITY;

CREATE TABLE IF NOT EXISTS public.nrr_snapshots (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  period text NOT NULL,
  starting_arr numeric(12,2) NOT NULL DEFAULT 0,
  ending_arr numeric(12,2) NOT NULL DEFAULT 0,
  nrr_percentage numeric(5,2) NOT NULL DEFAULT 100.00,
  created_at timestamptz NOT NULL DEFAULT now()
);
CREATE INDEX IF NOT EXISTS idx_nrr_snapshots_tenant_id ON public.nrr_snapshots(tenant_id);
CREATE INDEX IF NOT EXISTS idx_nrr_snapshots_period ON public.nrr_snapshots(period);
ALTER TABLE public.nrr_snapshots ENABLE ROW LEVEL SECURITY;
