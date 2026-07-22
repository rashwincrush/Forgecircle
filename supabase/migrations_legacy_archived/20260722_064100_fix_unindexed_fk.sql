-- Fix db_health_check unindexed_fk: add covering index for the foreign key
-- alumni_giving_recurring_schedules.last_contribution_id -> alumni_giving_contributions(id).

BEGIN;

CREATE INDEX IF NOT EXISTS idx_agrs_last_contribution
  ON public.alumni_giving_recurring_schedules (last_contribution_id);

COMMIT;
