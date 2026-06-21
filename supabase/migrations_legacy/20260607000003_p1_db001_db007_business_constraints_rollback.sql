-- ============================================================================
-- P1 DB-001 to DB-007 ROLLBACK: Remove Business Constraint Guards
-- Description: Drop all triggers, constraints, and indexes added by P1 DB constraints.
-- Risk: MEDIUM — Restores ability to violate business rules.
-- Approval Required: YES — Human approval required.
-- ============================================================================

begin;

-- DB-001: Drop job invalidation trigger
DROP TRIGGER IF EXISTS trg_prevent_job_invalidate_with_active_apps ON public.jobs;
DROP FUNCTION IF EXISTS public.prevent_job_invalidate_with_active_apps();

-- DB-002: Drop last admin removal trigger
DROP TRIGGER IF EXISTS trg_prevent_last_admin_removal ON public.group_members;
DROP FUNCTION IF EXISTS public.prevent_last_admin_removal();

-- DB-005: Drop self-request CHECK constraint
ALTER TABLE public.mentorship_requests
DROP CONSTRAINT IF EXISTS mentorship_requests_no_self_request;

-- DB-006: Drop partial unique index
DROP INDEX IF EXISTS idx_mentorship_relationships_unique_active;

-- DB-007: Drop withdraw-after-offer trigger
DROP TRIGGER IF EXISTS trg_prevent_withdraw_after_offer ON public.job_applications;
DROP FUNCTION IF EXISTS public.prevent_withdraw_after_offer();

commit;
