-- ============================================================================
-- ROLLBACK: FC-P2 admin_notes length check
-- ============================================================================

BEGIN;

ALTER TABLE public.profiles DROP CONSTRAINT IF EXISTS profiles_admin_notes_length_check;
ALTER TABLE public.data_subject_requests DROP CONSTRAINT IF EXISTS dsr_admin_notes_length_check;

COMMIT;
