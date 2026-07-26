-- 017e_drop_duplicate_indexes.sql
-- Remove redundant indexes that are covered by equivalent unique or existing indexes.

SET search_path = forge, public;

-- Covered by rate_limits_user_id_action_code_window_start_key (unique)
DROP INDEX IF EXISTS forge.idx_rate_limits_user_action_window;

-- Duplicate of idx_audit_events_actor_id on the same audit_events(actor_id) column
DROP INDEX IF EXISTS forge.idx_activity_events_actor_id;
