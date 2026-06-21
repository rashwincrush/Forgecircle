-- ============================================================================
-- P1 DB-001 to DB-007: Business Constraint Guards
-- Description: Add database-level guards for business rules.
--              DB-001/DB-002 use triggers (existing violations prevent hard constraints).
--              DB-005/DB-006 use constraints/indexes (no existing violations).
--              DB-007 uses trigger (no existing violations).
-- Risk: LOW — Only prevents future violations; does not backfill.
-- Approval: YES — Part of P1 approved scope.
-- Rollback: 20260607_p1_db001_db007_business_constraints_rollback.sql
-- ============================================================================

begin;

-- ============================================================================
-- DB-001: Prevent job invalidation/rejection with active applications
-- Existing violations: 16 (cannot add hard constraint)
-- Approach: BEFORE UPDATE trigger to block future violations
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_job_invalidate_with_active_apps()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  -- Only block if job is being made inactive/unapproved/rejected
  IF (
    NEW.is_active = false 
    OR NEW.is_approved = false 
    OR NEW.is_rejected = true
  ) AND (
    OLD.is_active = true 
    AND OLD.is_approved = true 
    AND OLD.is_rejected = false
  ) THEN
    IF EXISTS (
      SELECT 1 FROM public.job_applications
      WHERE job_id = NEW.id
        AND status NOT IN ('withdrawn', 'rejected', 'declined')
    ) THEN
      RAISE EXCEPTION 'Cannot deactivate, unapprove, or reject a job with active applications';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_job_invalidate_with_active_apps ON public.jobs;
CREATE TRIGGER trg_prevent_job_invalidate_with_active_apps
BEFORE UPDATE ON public.jobs
FOR EACH ROW
EXECUTE FUNCTION public.prevent_job_invalidate_with_active_apps();

-- ============================================================================
-- DB-002: Prevent removal of last group admin
-- Existing violations: 5 (cannot add hard constraint)
-- Approach: BEFORE DELETE trigger on group_members
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_last_admin_removal()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_count integer;
BEGIN
  IF OLD.role = 'admin' THEN
    SELECT COUNT(*) INTO v_admin_count
    FROM public.group_members
    WHERE group_id = OLD.group_id
      AND role = 'admin'
      AND status = 'active'
      AND user_id <> OLD.user_id;
    
    IF v_admin_count = 0 THEN
      RAISE EXCEPTION 'Cannot remove the last admin from a group';
    END IF;
  END IF;
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_last_admin_removal ON public.group_members;
CREATE TRIGGER trg_prevent_last_admin_removal
BEFORE DELETE ON public.group_members
FOR EACH ROW
EXECUTE FUNCTION public.prevent_last_admin_removal();

-- ============================================================================
-- DB-005: Prevent mentorship requests from self
-- Existing violations: 0 — safe to add CHECK constraint
-- ============================================================================

ALTER TABLE public.mentorship_requests
DROP CONSTRAINT IF EXISTS mentorship_requests_no_self_request;

ALTER TABLE public.mentorship_requests DROP CONSTRAINT IF EXISTS mentorship_requests_no_self_request, ADD CONSTRAINT mentorship_requests_no_self_request CHECK (mentee_id <> mentor_id);

-- ============================================================================
-- DB-006: Prevent duplicate active mentorship relationships
-- Existing violations: 0 — safe to add partial unique index
-- ============================================================================

DROP INDEX IF EXISTS idx_mentorship_relationships_unique_active;

CREATE UNIQUE INDEX idx_mentorship_relationships_unique_active
ON public.mentorship_relationships (mentor_id, mentee_id)
WHERE status = 'active' AND end_date IS NULL;

-- ============================================================================
-- DB-007: Prevent application withdrawal after offer
-- Existing violations: 0 — safe to add trigger
-- ============================================================================

CREATE OR REPLACE FUNCTION public.prevent_withdraw_after_offer()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NEW.status = 'withdrawn' AND OLD.status <> 'withdrawn' THEN
    IF EXISTS (
      SELECT 1 FROM public.offer_letters
      WHERE application_id = NEW.id
    ) THEN
      RAISE EXCEPTION 'Cannot withdraw application after an offer has been sent';
    END IF;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_prevent_withdraw_after_offer ON public.job_applications;
CREATE TRIGGER trg_prevent_withdraw_after_offer
BEFORE UPDATE ON public.job_applications
FOR EACH ROW
EXECUTE FUNCTION public.prevent_withdraw_after_offer();

commit;
