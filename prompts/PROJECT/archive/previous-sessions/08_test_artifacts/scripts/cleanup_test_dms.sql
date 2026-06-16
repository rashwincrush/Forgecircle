-- ============================================================================
-- Test Direct Messages Cleanup Script
-- ============================================================================
-- Purpose: Clean up test DM threads, messages, and participants created for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- This script:
-- - Deletes DM messages with the run ID
-- - Deletes DM participants with the run ID
-- - Deletes DM threads with the run ID
-- - Deletes blocking relationships with the run ID
-- - Respects foreign key constraints
-- - Includes validation before and after cleanup
-- - Has ROLLBACK option for testing
--
-- USAGE:
-- Run this script to clean up test DMs
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_start_time TIMESTAMP := clock_timestamp();
  v_dm_messages_deleted BIGINT;
  v_dm_participants_deleted BIGINT;
  v_dm_threads_deleted BIGINT;
  v_connections_deleted BIGINT;
  v_rollback BOOLEAN := false; -- Set to true for testing
BEGIN
  RAISE NOTICE '=== Test DMs Cleanup Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE 'Rollback: %', v_rollback;
  
  -- ============================================================================
  -- VALIDATION: Count before cleanup
  -- ============================================================================
  
  SELECT COUNT(*) INTO v_dm_messages_deleted 
  FROM public.dm_messages 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_dm_participants_deleted 
  FROM public.dm_participants 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_dm_threads_deleted 
  FROM public.dm_threads 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_connections_deleted 
  FROM public.connections 
  WHERE e2e_run_id = v_e2e_run_id;
  
  RAISE NOTICE 'Before cleanup: % messages, % participants, % threads, % connections', 
    v_dm_messages_deleted, v_dm_participants_deleted, v_dm_threads_deleted, v_connections_deleted;
  
  -- ============================================================================
  -- DELETE: DM Messages (child table first)
  -- ============================================================================
  
  DELETE FROM public.dm_messages 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_dm_messages_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % DM messages', v_dm_messages_deleted;
  
  -- ============================================================================
  -- DELETE: DM Participants (child table)
  -- ============================================================================
  
  DELETE FROM public.dm_participants 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_dm_participants_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % DM participants', v_dm_participants_deleted;
  
  -- ============================================================================
  -- DELETE: DM Threads (parent table)
  -- ============================================================================
  
  DELETE FROM public.dm_threads 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_dm_threads_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % DM threads', v_dm_threads_deleted;
  
  -- ============================================================================
  -- DELETE: Blocking Relationships (connections table)
  -- ============================================================================
  
  DELETE FROM public.connections 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_connections_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % blocking relationships', v_connections_deleted;
  
  -- ============================================================================
  -- VALIDATION: Count after cleanup
  -- ============================================================================
  
  PERFORM FROM public.dm_messages WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some DM messages still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All DM messages deleted';
  END IF;
  
  PERFORM FROM public.dm_participants WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some DM participants still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All DM participants deleted';
  END IF;
  
  PERFORM FROM public.dm_threads WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some DM threads still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All DM threads deleted';
  END IF;
  
  PERFORM FROM public.connections WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some blocking relationships still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All blocking relationships deleted';
  END IF;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test DMs Cleanup Summary ===';
  RAISE NOTICE 'DM Messages Deleted: %', v_dm_messages_deleted;
  RAISE NOTICE 'DM Participants Deleted: %', v_dm_participants_deleted;
  RAISE NOTICE 'DM Threads Deleted: %', v_dm_threads_deleted;
  RAISE NOTICE 'Blocking Relationships Deleted: %', v_connections_deleted;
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
CREATE OR REPLACE FUNCTION cleanup_test_dms_rollback(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_dm_messages_deleted BIGINT;
  v_dm_participants_deleted BIGINT;
  v_dm_threads_deleted BIGINT;
  v_connections_deleted BIGINT;
BEGIN
  -- Delete DM messages
  DELETE FROM public.dm_messages WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_messages_deleted = ROW_COUNT;
  
  -- Delete DM participants
  DELETE FROM public.dm_participants WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_participants_deleted = ROW_COUNT;
  
  -- Delete DM threads
  DELETE FROM public.dm_threads WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_threads_deleted = ROW_COUNT;
  
  -- Delete blocking relationships
  DELETE FROM public.connections WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_connections_deleted = ROW_COUNT;
  
  -- Rollback
  RAISE EXCEPTION 'ROLLBACK_TEST';
  
EXCEPTION
  WHEN OTHERS THEN
    IF SQLERRM = 'ROLLBACK_TEST' THEN
      RETURN QUERY SELECT 'dm_messages'::TEXT, v_dm_messages_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'dm_participants'::TEXT, v_dm_participants_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'dm_threads'::TEXT, v_dm_threads_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'connections'::TEXT, v_connections_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN;
    ELSE
      RAISE;
    END IF;
END;
$$;

-- Actual cleanup
CREATE OR REPLACE FUNCTION cleanup_test_dms(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_dm_messages_deleted BIGINT;
  v_dm_participants_deleted BIGINT;
  v_dm_threads_deleted BIGINT;
  v_connections_deleted BIGINT;
BEGIN
  -- Delete DM messages
  DELETE FROM public.dm_messages WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_messages_deleted = ROW_COUNT;
  
  -- Delete DM participants
  DELETE FROM public.dm_participants WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_participants_deleted = ROW_COUNT;
  
  -- Delete DM threads
  DELETE FROM public.dm_threads WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_dm_threads_deleted = ROW_COUNT;
  
  -- Delete blocking relationships
  DELETE FROM public.connections WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_connections_deleted = ROW_COUNT;
  
  RETURN QUERY SELECT 'dm_messages'::TEXT, v_dm_messages_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'dm_participants'::TEXT, v_dm_participants_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'dm_threads'::TEXT, v_dm_threads_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'connections'::TEXT, v_connections_deleted::BIGINT, 'DELETED'::TEXT;
END;
$$;

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

GRANT EXECUTE ON FUNCTION cleanup_test_dms_rollback(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_test_dms(TEXT) TO authenticated;

-- ============================================================================
-- USAGE EXAMPLES
-- ============================================================================

-- Example 1: Test with rollback
-- SELECT * FROM cleanup_test_dms_rollback('e2e_20260605_golden_001');

-- Example 2: Actual cleanup
-- SELECT * FROM cleanup_test_dms('e2e_20260605_golden_001');

-- Example 3: Manual cleanup with validation
-- DO $$
-- DECLARE
--   v_count INT;
-- BEGIN
--   -- Count before
--   SELECT COUNT(*) INTO v_count FROM public.dm_messages WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM messages before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.dm_participants WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM participants before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM threads before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.connections WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Connections before: %', v_count;
--   
--   -- Delete
--   DELETE FROM public.dm_messages WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.dm_participants WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.connections WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   
--   -- Count after
--   SELECT COUNT(*) INTO v_count FROM public.dm_messages WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM messages after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.dm_participants WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM participants after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.dm_threads WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'DM threads after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.connections WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Connections after: %', v_count;
-- END $$;
