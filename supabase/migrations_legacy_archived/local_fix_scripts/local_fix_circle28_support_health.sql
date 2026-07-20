-- CIRCLE-28 Support module health / follow-up patch
-- Fixes the issues from local_fix_circle28_support.sql and completes schema alignment.
-- Applies only to local dev DB; NOT a tracked migration.

BEGIN;

-- 1. Add missing columns that could not be generated
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS severity text;
ALTER TABLE public.support_tickets ADD COLUMN IF NOT EXISTS legacy_feedback_id uuid;

-- 2. Backfill severity from the existing priority enum
UPDATE public.support_tickets
SET severity = priority::text
WHERE severity IS NULL AND priority IS NOT NULL;

UPDATE public.support_tickets
SET severity = 'medium'
WHERE severity IS NULL;

-- 3. Sync severity with priority on writes
CREATE OR REPLACE FUNCTION public.trg_support_ticket_sync_severity()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.priority IS NOT NULL THEN
    NEW.severity := NEW.priority::text;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_support_ticket_sync_severity ON public.support_tickets;
CREATE TRIGGER trg_support_ticket_sync_severity
  BEFORE INSERT OR UPDATE OF priority ON public.support_tickets
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_support_ticket_sync_severity();

-- 4. Add check constraints (severity is now a regular column)
ALTER TABLE public.support_tickets DROP CONSTRAINT IF EXISTS support_tickets_severity_check;
ALTER TABLE public.support_tickets ADD CONSTRAINT support_tickets_severity_check
    CHECK (severity IS NULL OR severity = ANY(ARRAY['low'::text,'medium'::text,'high'::text,'critical'::text]));

-- 5. Add unique constraints (idempotent)
ALTER TABLE public.support_tickets DROP CONSTRAINT IF EXISTS support_tickets_ticket_number_key;
ALTER TABLE public.support_tickets ADD CONSTRAINT support_tickets_ticket_number_key UNIQUE (ticket_number);

ALTER TABLE public.support_articles DROP CONSTRAINT IF EXISTS support_articles_slug_key;
ALTER TABLE public.support_articles ADD CONSTRAINT support_articles_slug_key UNIQUE (slug);

-- 6. Add missing indexes
CREATE INDEX IF NOT EXISTS idx_support_tickets_status_sev_mod_created ON public.support_tickets USING btree (status, severity, module, created_at DESC);
CREATE INDEX IF NOT EXISTS idx_support_tickets_legacy_feedback_id ON public.support_tickets USING btree (legacy_feedback_id);
CREATE INDEX IF NOT EXISTS idx_support_articles_search_vector ON public.support_articles USING gin (search_vector);

-- 7. Seed a published support article (now that the slug unique constraint exists)
INSERT INTO public.support_articles (slug, title, content, module, tags, is_published, allowed_roles, sort_order)
VALUES (
  'getting-started',
  'Getting Started with ForgeCircle',
  'This article helps new students and alumni get started with ForgeCircle support, profile setup, and navigation.',
  'support',
  ARRAY['onboarding','help'],
  true,
  '{}'::text[],
  1
)
ON CONFLICT ON CONSTRAINT support_articles_slug_key DO NOTHING;

COMMIT;
