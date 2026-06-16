-- ============================================================================
-- Test Events and Groups Cleanup Script
-- ============================================================================
-- Purpose: Clean up test events and groups created for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- This script:
-- - Deletes event attendees with the run ID
-- - Deletes events with the run ID
-- - Deletes group memberships with the run ID
-- - Deletes groups with the run ID
-- - Respects foreign key constraints
-- - Includes validation before and after cleanup
-- - Has ROLLBACK option for testing
--
-- USAGE:
-- Run this script to clean up test events and groups
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_start_time TIMESTAMP := clock_timestamp();
  v_event_attendees_deleted BIGINT;
  v_events_deleted BIGINT;
  v_group_memberships_deleted BIGINT;
  v_groups_deleted BIGINT;
  v_rollback BOOLEAN := false; -- Set to true for testing
BEGIN
  RAISE NOTICE '=== Test Events and Groups Cleanup Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE 'Rollback: %', v_rollback;
  
  -- ============================================================================
  -- VALIDATION: Count before cleanup
  -- ============================================================================
  
  SELECT COUNT(*) INTO v_event_attendees_deleted 
  FROM public.event_attendees 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_events_deleted 
  FROM public.events 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_group_memberships_deleted 
  FROM public.group_memberships 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_groups_deleted 
  FROM public.groups 
  WHERE e2e_run_id = v_e2e_run_id;
  
  RAISE NOTICE 'Before cleanup: % event attendees, % events, % group memberships, % groups', 
    v_event_attendees_deleted, v_events_deleted, v_group_memberships_deleted, v_groups_deleted;
  
  -- ============================================================================
  -- DELETE: Event Attendees (child table first)
  -- ============================================================================
  
  DELETE FROM public.event_attendees 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_event_attendees_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % event attendees', v_event_attendees_deleted;
  
  -- ============================================================================
  -- DELETE: Events (parent table)
  -- ============================================================================
  
  DELETE FROM public.events 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_events_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % events', v_events_deleted;
  
  -- ============================================================================
  -- DELETE: Group Memberships (child table first)
  -- ============================================================================
  
  DELETE FROM public.group_memberships 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_group_memberships_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % group memberships', v_group_memberships_deleted;
  
  -- ============================================================================
  -- DELETE: Groups (parent table)
  -- ============================================================================
  
  DELETE FROM public.groups 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_groups_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % groups', v_groups_deleted;
  
  -- ============================================================================
  -- VALIDATION: Count after cleanup
  -- ============================================================================
  
  PERFORM FROM public.event_attendees WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some event attendees still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All event attendees deleted';
  END IF;
  
  PERFORM FROM public.events WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some events still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All events deleted';
  END IF;
  
  PERFORM FROM public.group_memberships WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some group memberships still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All group memberships deleted';
  END IF;
  
  PERFORM FROM public.groups WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some groups still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All groups deleted';
  END IF;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Events and Groups Cleanup Summary ===';
  RAISE NOTICE 'Event Attendees Deleted: %', v_event_attendees_deleted;
  RAISE NOTICE 'Events Deleted: %', v_events_deleted;
  RAISE NOTICE 'Group Memberships Deleted: %', v_group_memberships_deleted;
  RAISE NOTICE 'Groups Deleted: %', v_groups_deleted;
  RAISE NOTICE 'Duration: %', clock_timestamp() - v_start_time;
  
  IF v_rollback THEN
    RAISE NOTICE 'ROLLBACK requested - all changes will be rolled back';
    RAISE EXCEPTION 'ROLLBACK_TEST';
  END IF;
  
  RAISE NOTICE '=== Cleanup Complete ===';
  
EXCEPTION
  WHEN OTHERS THEN
    IF v_rollback THEN
      RAISE NOTICE 'Cleanup rolled back as requested';
      RETURN;
    ELSE
      RAISE;
    END IF;
END $$;

-- ============================================================================
-- CONVENIENCE FUNCTIONS
-- ============================================================================

-- Quick cleanup with rollback (for testing)
CREATE OR REPLACE FUNCTION cleanup_test_events_groups_rollback(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_event_attendees_deleted BIGINT;
  v_events_deleted BIGINT;
  v_group_memberships_deleted BIGINT;
  v_groups_deleted BIGINT;
BEGIN
  -- Delete event attendees
  DELETE FROM public.event_attendees WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_event_attendees_deleted = ROW_COUNT;
  
  -- Delete events
  DELETE FROM public.events WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_events_deleted = ROW_COUNT;
  
  -- Delete group memberships
  DELETE FROM public.group_memberships WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_group_memberships_deleted = ROW_COUNT;
  
  -- Delete groups
  DELETE FROM public.groups WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_groups_deleted = ROW_COUNT;
  
  -- Rollback
  RAISE EXCEPTION 'ROLLBACK_TEST';
  
EXCEPTION
  WHEN OTHERS THEN
    IF SQLERRM = 'ROLLBACK_TEST' THEN
      RETURN QUERY SELECT 'event_attendees'::TEXT, v_event_attendees_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'events'::TEXT, v_events_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'group_memberships'::TEXT, v_group_memberships_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'groups'::TEXT, v_groups_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN;
    ELSE
      RAISE;
    END IF;
END;
$$;

-- Actual cleanup
CREATE OR REPLACE FUNCTION cleanup_test_events_groups(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_event_attendees_deleted BIGINT;
  v_events_deleted BIGINT;
  v_group_memberships_deleted BIGINT;
  v_groups_deleted BIGINT;
BEGIN
  -- Delete event attendees
  DELETE FROM public.event_attendees WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_event_attendees_deleted = ROW_COUNT;
  
  -- Delete events
  DELETE FROM public.events WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_events_deleted = ROW_COUNT;
  
  -- Delete group memberships
  DELETE FROM public.group_memberships WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_group_memberships_deleted = ROW_COUNT;
  
  -- Delete groups
  DELETE FROM public.groups WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_groups_deleted = ROW_COUNT;
  
  RETURN QUERY SELECT 'event_attendees'::TEXT, v_event_attendees_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'events'::TEXT, v_events_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'group_memberships'::TEXT, v_group_memberships_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'groups'::TEXT, v_groups_deleted::BIGINT, 'DELETED'::TEXT;
END;
$$;

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

GRANT EXECUTE ON FUNCTION cleanup_test_events_groups_rollback(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_test_events_groups(TEXT) TO authenticated;

-- ============================================================================
-- USAGE EXAMPLES
-- ============================================================================

-- Example 1: Test with rollback
-- SELECT * FROM cleanup_test_events_groups_rollback('e2e_20260605_golden_001');

-- Example 2: Actual cleanup
-- SELECT * FROM cleanup_test_events_groups('e2e_20260605_golden_001');

-- Example 3: Manual cleanup with validation
-- DO $$
-- DECLARE
--   v_count INT;
-- BEGIN
--   -- Count before
--   SELECT COUNT(*) INTO v_count FROM public.event_attendees WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Event attendees before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.events WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Events before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.group_memberships WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Group memberships before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.groups WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Groups before: %', v_count;
--   
--   -- Delete
--   DELETE FROM public.event_attendees WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.events WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.group_memberships WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.groups WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   
--   -- Count after
--   SELECT COUNT(*) INTO v_count FROM public.event_attendees WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Event attendees after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.events WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Events after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.group_memberships WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Group memberships after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.groups WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Groups after: %', v_count;
-- END $$;
