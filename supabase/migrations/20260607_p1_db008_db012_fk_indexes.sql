-- ============================================================================
-- P1 DB-008 to DB-012: Add FK Indexes for Performance
-- Description: Create indexes on foreign key columns identified by performance advisor.
-- Risk: LOW — Standard performance improvement.
-- Approval: YES — Part of P1 approved scope.
-- Rollback: 20260607_p1_db008_db012_fk_indexes_rollback.sql
-- ============================================================================

begin;

CREATE INDEX IF NOT EXISTS idx_group_document_pins_document_id
ON public.group_document_pins(document_id);

CREATE INDEX IF NOT EXISTS idx_group_poll_votes_user_id
ON public.group_poll_votes(user_id);

CREATE INDEX IF NOT EXISTS idx_mentorship_goals_created_by
ON public.mentorship_goals(created_by);

CREATE INDEX IF NOT EXISTS idx_mentorship_progress_updated_by
ON public.mentorship_progress(updated_by);

CREATE INDEX IF NOT EXISTS idx_mentorship_session_feedback_submitted_by
ON public.mentorship_session_feedback(submitted_by);

commit;
