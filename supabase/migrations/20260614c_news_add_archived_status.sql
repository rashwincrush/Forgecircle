-- ============================================================================
-- MIGRATION: Add 'archived' as a valid status for the news table
-- Date: 2026-06-14
-- Reason:
--   AdminNewsPage.jsx shows 'archived' as a filter option and statusColors
--   included it since initial build. The DB check constraint only allowed
--   'draft' and 'published', so any attempt to set status='archived' via
--   the admin UI would fail silently at the DB layer (or surface a 400 error).
--   This aligns the DB constraint with the intended product behavior.
--
-- Safe to re-run: DROP CONSTRAINT IF EXISTS is idempotent.
-- ============================================================================

ALTER TABLE public.news DROP CONSTRAINT IF EXISTS news_status_check;
ALTER TABLE public.news ADD CONSTRAINT news_status_check
  CHECK (status = ANY (ARRAY['draft'::text, 'published'::text, 'archived'::text]));
