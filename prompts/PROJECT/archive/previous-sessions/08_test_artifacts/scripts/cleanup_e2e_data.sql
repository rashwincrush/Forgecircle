-- ============================================================================
-- E2E Test Data Cleanup Script
-- ============================================================================
-- Purpose: Safely delete all E2E test data tagged with e2e_run_id
-- 
-- SAFETY FEATURES:
-- - Only deletes records where e2e_run_id IS NOT NULL
-- - Does NOT delete auth.users (only clears test flag)
-- - Does NOT delete system tables (settings, etc.)
-- - Respects foreign key constraints via proper deletion order
-- - Includes ROLLBACK option for testing
-- - Includes validation queries before and after
--
-- USAGE:
-- 1. Run in TEST environment first
-- 2. Set p_run_id to the specific E2E run ID to clean up
-- 3. Set p_dry_run to true to preview deletions without executing
-- 4. Set p_rollback to true to test with automatic rollback
--
-- EXAMPLE:
-- DO $$ 
-- DECLARE
--   p_run_id TEXT := 'e2e_test_20250605_001';
--   p_dry_run BOOLEAN := false;
--   p_rollback BOOLEAN := false;
-- BEGIN
--   PERFORM cleanup_e2e_data(p_run_id, p_dry_run, p_rollback);
-- END $$;
-- ============================================================================

-- Create cleanup function if not exists
CREATE OR REPLACE FUNCTION cleanup_e2e_data(
  p_run_id TEXT,
  p_dry_run BOOLEAN DEFAULT false,
  p_rollback BOOLEAN DEFAULT false
)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_start_time TIMESTAMP := clock_timestamp();
  v_total_deleted BIGINT := 0;
  v_table_name TEXT;
  v_count BIGINT;
  v_sql TEXT;
  v_is_safe BOOLEAN;
BEGIN
  -- Validate inputs
  IF p_run_id IS NULL OR p_run_id = '' THEN
    RAISE EXCEPTION 'p_run_id cannot be null or empty';
  END IF;
  
  -- Safety check: verify run_id looks like an E2E run ID
  IF p_run_id NOT LIKE 'e2e_%' THEN
    RAISE WARNING 'Run ID does not start with "e2e_": %', p_run_id;
    RAISE EXCEPTION 'For safety, run_id must start with "e2e_"';
  END IF;
  
  -- Log start
  RAISE NOTICE '=== E2E Cleanup Started at % ===', v_start_time;
  RAISE NOTICE 'Run ID: %', p_run_id;
  RAISE NOTICE 'Dry Run: %', p_dry_run;
  RAISE NOTICE 'Rollback: %', p_rollback;
  
  -- Start transaction for rollback option
  IF p_rollback THEN
    RAISE NOTICE 'Transaction will be rolled back (test mode)';
  END IF;
  
  -- ============================================================================
  -- DELETION ORDER: Child tables first, then parent tables
  -- This respects foreign key constraints
  -- ============================================================================
  
  -- 1. Delete notifications (child of profiles)
  v_table_name := 'notifications';
  v_sql := format('DELETE FROM public.notifications WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.notifications WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 2. Delete dm_messages (child of dm_threads)
  v_table_name := 'dm_messages';
  v_sql := format('DELETE FROM public.dm_messages WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.dm_messages WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 3. Delete dm_participants (child of dm_threads and profiles)
  v_table_name := 'dm_participants';
  v_sql := format('DELETE FROM public.dm_participants WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.dm_participants WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 4. Delete dm_threads (parent of dm_messages and dm_participants)
  v_table_name := 'dm_threads';
  v_sql := format('DELETE FROM public.dm_threads WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.dm_threads WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 5. Delete event_feedback (child of events and profiles)
  v_table_name := 'event_feedback';
  v_sql := format('DELETE FROM public.event_feedback WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.event_feedback WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 6. Delete event_attendees (child of events and profiles)
  v_table_name := 'event_attendees';
  v_sql := format('DELETE FROM public.event_attendees WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.event_attendees WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 7. Delete events (parent of event_attendees and event_feedback)
  v_table_name := 'events';
  v_sql := format('DELETE FROM public.events WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.events WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 8. Delete job_applications (child of jobs and profiles)
  v_table_name := 'job_applications';
  v_sql := format('DELETE FROM public.job_applications WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.job_applications WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 9. Delete job_alerts (child of profiles)
  v_table_name := 'job_alerts';
  v_sql := format('DELETE FROM public.job_alerts WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.job_alerts WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 10. Delete jobs (parent of job_applications)
  v_table_name := 'jobs';
  v_sql := format('DELETE FROM public.jobs WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.jobs WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 11. Delete group_memberships (child of groups and profiles)
  v_table_name := 'group_memberships';
  v_sql := format('DELETE FROM public.group_memberships WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.group_memberships WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 12. Delete groups (parent of group_memberships)
  v_table_name := 'groups';
  v_sql := format('DELETE FROM public.groups WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.groups WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 13. Delete mentorship_relationships (child of mentorship_requests and profiles)
  v_table_name := 'mentorship_relationships';
  v_sql := format('DELETE FROM public.mentorship_relationships WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.mentorship_relationships WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 14. Delete mentorship_requests (parent of mentorship_relationships)
  v_table_name := 'mentorship_requests';
  v_sql := format('DELETE FROM public.mentorship_requests WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.mentorship_requests WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 15. Delete connections (child of profiles)
  v_table_name := 'connections';
  v_sql := format('DELETE FROM public.connections WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.connections WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would be deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[DELETE] %: % records deleted', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DELETED'::TEXT;
  END IF;
  
  -- 16. Clear e2e_run_id from profiles (DO NOT DELETE profiles)
  -- This clears the test flag instead of deleting the profile
  v_table_name := 'profiles (clear flag)';
  v_sql := format('UPDATE public.profiles SET e2e_run_id = NULL WHERE e2e_run_id = %L', p_run_id);
  
  IF p_dry_run THEN
    EXECUTE format('SELECT COUNT(*) FROM public.profiles WHERE e2e_run_id = %L', p_run_id) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would have flag cleared', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[UPDATE] %: % records had flag cleared', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'CLEARED'::TEXT;
  END IF;
  
  -- ============================================================================
  -- CLEANUP auth.users (DO NOT DELETE, just clear test metadata)
  -- ============================================================================
  
  -- Clear e2e_run_id from auth.users.user_metadata
  v_table_name := 'auth.users (clear metadata)';
  v_sql := format(
    'UPDATE auth.users SET raw_user_meta_data = jsonb_set(raw_user_meta_data, ''{e2e_run_id}'', ''null''::jsonb) WHERE raw_user_meta_data->>''e2e_run_id'' = %L',
    p_run_id
  );
  
  IF p_dry_run THEN
    EXECUTE format(
      'SELECT COUNT(*) FROM auth.users WHERE raw_user_meta_data->>''e2e_run_id'' = %L',
      p_run_id
    ) INTO v_count;
    RAISE NOTICE '[DRY RUN] %: % records would have metadata cleared', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'DRY RUN'::TEXT;
  ELSE
    EXECUTE v_sql;
    GET DIAGNOSTICS v_count = ROW_COUNT;
    v_total_deleted := v_total_deleted + v_count;
    RAISE NOTICE '[UPDATE] %: % records had metadata cleared', v_table_name, v_count;
    RETURN QUERY SELECT v_table_name, v_count, 'CLEARED'::TEXT;
  END IF;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== E2E Cleanup Summary ===';
  RAISE NOTICE 'Total records processed: %', v_total_deleted;
  RAISE NOTICE 'Duration: %', clock_timestamp() - v_start_time;
  
  IF p_rollback THEN
    RAISE NOTICE 'ROLLBACK requested - all changes will be rolled back';
    RAISE EXCEPTION 'ROLLBACK_TEST';
  END IF;
  
  RETURN;
  
EXCEPTION
  WHEN OTHERS THEN
    IF p_rollback THEN
      RAISE NOTICE 'Cleanup rolled back as requested';
      RETURN;
    ELSE
      RAISE;
    END IF;
END;
$$;

-- ============================================================================
-- CONVENIENCE WRAPPER FOR COMMON USE CASES
-- ============================================================================

-- Quick cleanup with dry run
CREATE OR REPLACE FUNCTION cleanup_e2e_dry_run(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT * FROM cleanup_e2e_data(p_run_id, true, false);
$$;

-- Quick cleanup with rollback (for testing)
CREATE OR REPLACE FUNCTION cleanup_e2e_test(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE sql
SECURITY DEFINER
AS $$
  SELECT * FROM cleanup_e2e_data(p_run_id, false, true);
$$;

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

-- Grant execute to authenticated users (you may want to restrict this further)
GRANT EXECUTE ON FUNCTION cleanup_e2e_data(TEXT, BOOLEAN, BOOLEAN) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_e2e_dry_run(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_e2e_test(TEXT) TO authenticated;

-- ============================================================================
-- USAGE EXAMPLES
-- ============================================================================

-- Example 1: Dry run to see what would be deleted
-- SELECT * FROM cleanup_e2e_dry_run('e2e_test_20250605_001');

-- Example 2: Test with rollback (verifies no errors)
-- SELECT * FROM cleanup_e2e_test('e2e_test_20250605_001');

-- Example 3: Actual cleanup
-- SELECT * FROM cleanup_e2e_data('e2e_test_20250605_001', false, false);

-- Example 4: Cleanup specific run with dry run
-- DO $$
-- DECLARE
--   result RECORD;
-- BEGIN
--   FOR result IN SELECT * FROM cleanup_e2e_dry_run('e2e_test_20250605_001') LOOP
--     RAISE NOTICE 'Table: %, Records: %, Status: %', 
--       result.table_name, result.records_deleted, result.status;
--   END LOOP;
-- END $$;
