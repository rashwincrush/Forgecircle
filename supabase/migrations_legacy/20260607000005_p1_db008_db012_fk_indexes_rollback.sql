-- ============================================================================
-- P1 DB-008 to DB-012 ROLLBACK: Drop FK Indexes
-- Description: Drop the 5 FK indexes added by P1 DB-008 to DB-012.
-- Risk: LOW — May degrade query performance.
-- Approval Required: YES — Human approval required.
-- ============================================================================

begin;

DROP INDEX IF EXISTS idx_group_document_pins_document_id;
DROP INDEX IF EXISTS idx_group_poll_votes_user_id;
DROP INDEX IF EXISTS idx_mentorship_goals_created_by;
DROP INDEX IF EXISTS idx_mentorship_progress_updated_by;
DROP INDEX IF EXISTS idx_mentorship_session_feedback_submitted_by;

commit;
