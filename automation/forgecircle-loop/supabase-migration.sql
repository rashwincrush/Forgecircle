-- =====================================================================
-- ForgeCircle Loop — Supabase Migration
-- =====================================================================
-- Creates the 3 tables that power the zero-API persona review loop:
--   1. review_queue      — n8n writes commits here for review
--   2. review_results    — ChatGPT/Claude Desktop writes verdicts here via MCP
--   3. persona_test_runs — Aggregate tracking of which personas ran per commit
--
-- Architecture:
--   n8n → review_queue (write)
--   ChatGPT Desktop / Claude Desktop → review_queue (read via MCP)
--   ChatGPT Desktop / Claude Desktop → review_results (write via MCP)
--   n8n → review_results (poll for verdict)
--
-- RLS Policy:
--   - review_queue:     anon can read (n8n + desktop apps need access)
--   - review_results:   anon can read + insert (desktop apps write verdicts)
--   - persona_test_runs: anon can read + insert
--   - No anon DELETE/UPDATE (only service_role can modify/delete)
--
-- Target: ForgeCircle Supabase (ref: forgecircle)
-- =====================================================================

-- =====================================================================
-- TABLE 1: review_queue
-- n8n writes here after detecting a commit on a scoped branch
-- =====================================================================

CREATE TABLE IF NOT EXISTS public.review_queue (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  work_order_id TEXT,
  commit_sha TEXT NOT NULL,
  branch TEXT NOT NULL,
  repository TEXT,
  diff_text TEXT,
  context_json JSONB,
  persona_names TEXT[] DEFAULT '{}',
  tier TEXT DEFAULT 'T0',
  status TEXT DEFAULT 'pending',
  reviewer TEXT,
  created_at TIMESTAMPTZ DEFAULT now(),
  updated_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_review_queue_status ON public.review_queue(status);
CREATE INDEX IF NOT EXISTS idx_review_queue_wo ON public.review_queue(work_order_id);
CREATE INDEX IF NOT EXISTS idx_review_queue_commit ON public.review_queue(commit_sha);

ALTER TABLE public.review_queue ENABLE ROW LEVEL SECURITY;

CREATE POLICY "review_queue_anon_select" ON public.review_queue
  FOR SELECT TO anon USING (true);

CREATE POLICY "review_queue_authenticated_all" ON public.review_queue
  FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- =====================================================================
-- TABLE 2: review_results
-- ChatGPT Desktop / Claude Desktop writes verdicts here via Supabase MCP
-- n8n polls this table to get the verdict and continue the loop
-- =====================================================================

CREATE TABLE IF NOT EXISTS public.review_results (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  review_queue_id UUID REFERENCES public.review_queue(id) ON DELETE CASCADE,
  work_order_id TEXT,
  commit_sha TEXT,
  persona_name TEXT NOT NULL,
  verdict TEXT NOT NULL,
  findings JSONB DEFAULT '[]',
  severity_max TEXT,
  reviewer_model TEXT,
  rework_feedback TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_review_results_queue_id ON public.review_results(review_queue_id);
CREATE INDEX IF NOT EXISTS idx_review_results_wo ON public.review_results(work_order_id);
CREATE INDEX IF NOT EXISTS idx_review_results_verdict ON public.review_results(verdict);

ALTER TABLE public.review_results ENABLE ROW LEVEL SECURITY;

CREATE POLICY "review_results_anon_read" ON public.review_results
  FOR SELECT TO anon USING (true);

CREATE POLICY "review_results_anon_insert" ON public.review_results
  FOR INSERT TO anon WITH CHECK (true);

CREATE POLICY "review_results_authenticated_all" ON public.review_results
  FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- =====================================================================
-- TABLE 3: persona_test_runs
-- Aggregate tracking: which personas ran, overall verdict, quality score
-- n8n writes here after collecting all review_results for a commit
-- =====================================================================

CREATE TABLE IF NOT EXISTS public.persona_test_runs (
  id UUID DEFAULT gen_random_uuid() PRIMARY KEY,
  work_order_id TEXT,
  commit_sha TEXT,
  tier TEXT NOT NULL,
  branch TEXT,
  personas_planned TEXT[] DEFAULT '{}',
  personas_completed TEXT[] DEFAULT '{}',
  personas_failed TEXT[] DEFAULT '{}',
  pass_count INT DEFAULT 0,
  fail_count INT DEFAULT 0,
  warn_count INT DEFAULT 0,
  overall_verdict TEXT,
  quality_score NUMERIC(5,2),
  rework_cycle INT DEFAULT 0,
  created_at TIMESTAMPTZ DEFAULT now(),
  completed_at TIMESTAMPTZ
);

CREATE INDEX IF NOT EXISTS idx_persona_runs_wo ON public.persona_test_runs(work_order_id);
CREATE INDEX IF NOT EXISTS idx_persona_runs_commit ON public.persona_test_runs(commit_sha);
CREATE INDEX IF NOT EXISTS idx_persona_runs_verdict ON public.persona_test_runs(overall_verdict);

ALTER TABLE public.persona_test_runs ENABLE ROW LEVEL SECURITY;

CREATE POLICY "persona_runs_anon_read" ON public.persona_test_runs
  FOR SELECT TO anon USING (true);

CREATE POLICY "persona_runs_anon_insert" ON public.persona_test_runs
  FOR INSERT TO anon WITH CHECK (true);

CREATE POLICY "persona_runs_authenticated_all" ON public.persona_test_runs
  FOR ALL TO authenticated USING (true) WITH CHECK (true);

-- =====================================================================
-- HELPER: updated_at trigger for review_queue
-- =====================================================================

CREATE OR REPLACE FUNCTION public.update_updated_at()
RETURNS TRIGGER AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_review_queue_updated ON public.review_queue;
CREATE TRIGGER trg_review_queue_updated
  BEFORE UPDATE ON public.review_queue
  FOR EACH ROW EXECUTE FUNCTION public.update_updated_at();

-- =====================================================================
-- HELPER: Get pending review for a work order (for ChatGPT/Claude MCP read)
-- =====================================================================

CREATE OR REPLACE FUNCTION public.get_pending_review(p_work_order_id TEXT)
RETURNS JSONB
LANGUAGE sql SECURITY DEFINER
AS $$
  SELECT jsonb_agg(
    jsonb_build_object(
      'id', id,
      'work_order_id', work_order_id,
      'commit_sha', commit_sha,
      'branch', branch,
      'diff_text', diff_text,
      'context_json', context_json,
      'persona_names', persona_names,
      'tier', tier,
      'status', status
    )
  )
  FROM public.review_queue
  WHERE work_order_id = p_work_order_id
    AND status = 'pending'
  ORDER BY created_at DESC;
$$;

-- =====================================================================
-- HELPER: Get all review results for a work order (for n8n polling)
-- =====================================================================

CREATE OR REPLACE FUNCTION public.get_review_results(p_work_order_id TEXT)
RETURNS JSONB
LANGUAGE sql SECURITY DEFINER
AS $$
  SELECT jsonb_agg(
    jsonb_build_object(
      'id', id,
      'persona_name', persona_name,
      'verdict', verdict,
      'findings', findings,
      'severity_max', severity_max,
      'reviewer_model', reviewer_model,
      'rework_feedback', rework_feedback,
      'created_at', created_at
    )
  )
  FROM public.review_results
  WHERE work_order_id = p_work_order_id
  ORDER BY created_at ASC;
$$;

-- =====================================================================
-- HELPER: Check if all personas for a review_queue entry have completed
-- Returns true if review_results count >= persona_names count
-- =====================================================================

CREATE OR REPLACE FUNCTION public.is_review_complete(p_review_queue_id UUID)
RETURNS BOOLEAN
LANGUAGE sql SECURITY DEFINER
AS $$
  SELECT
    COALESCE(
      (SELECT array_length(persona_names, 1) FROM public.review_queue WHERE id = p_review_queue_id),
      0
    ) <=
    COALESCE(
      (SELECT count(*) FROM public.review_results WHERE review_queue_id = p_review_queue_id),
      0
    );
$$;

-- =====================================================================
-- HELPER: Get overall verdict for a work order
-- Returns 'APPROVED' if all PASS, 'REWORK' if any FAIL, 'BLOCKED' if any BLOCKED
-- =====================================================================

CREATE OR REPLACE FUNCTION public.get_overall_verdict(p_work_order_id TEXT)
RETURNS TEXT
LANGUAGE sql SECURITY DEFINER
AS $$
  SELECT
    CASE
      WHEN bool_or(verdict = 'BLOCKED') THEN 'BLOCKED'
      WHEN bool_or(verdict = 'REWORK') THEN 'REWORK'
      WHEN count(*) > 0 THEN 'APPROVED'
      ELSE 'PENDING'
    END
  FROM public.review_results
  WHERE work_order_id = p_work_order_id;
$$;
