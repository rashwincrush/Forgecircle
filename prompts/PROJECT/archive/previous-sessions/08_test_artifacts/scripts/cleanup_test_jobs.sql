-- ============================================================================
-- Test Jobs Cleanup Script
-- ============================================================================
-- Purpose: Clean up test jobs and applications created for E2E testing
-- 
-- Run ID: e2e_20260605_golden_001
-- 
-- This script:
-- - Deletes job applications with the run ID
-- - Deletes jobs with the run ID
-- - Respects foreign key constraints (applications before jobs)
-- - Includes validation before and after cleanup
-- - Has ROLLBACK option for testing
--
-- USAGE:
-- Run this script to clean up test jobs and applications
-- DO NOT RUN IN PRODUCTION
-- ============================================================================

DO $$
DECLARE
  v_e2e_run_id TEXT := 'e2e_20260605_golden_001';
  v_start_time TIMESTAMP := clock_timestamp();
  v_applications_deleted BIGINT;
  v_jobs_deleted BIGINT;
  v_rollback BOOLEAN := false; -- Set to true for testing
BEGIN
  RAISE NOTICE '=== Test Jobs Cleanup Started ===';
  RAISE NOTICE 'Run ID: %', v_e2e_run_id;
  RAISE NOTICE 'Rollback: %', v_rollback;
  
  -- ============================================================================
  -- VALIDATION: Count before cleanup
  -- ============================================================================
  
  SELECT COUNT(*) INTO v_applications_deleted 
  FROM public.job_applications 
  WHERE e2e_run_id = v_e2e_run_id;
  
  SELECT COUNT(*) INTO v_jobs_deleted 
  FROM public.jobs 
  WHERE e2e_run_id = v_e2e_run_id;
  
  RAISE NOTICE 'Before cleanup: % applications, % jobs', v_applications_deleted, v_jobs_deleted;
  
  -- ============================================================================
  -- DELETE: Job Applications (child table first)
  -- ============================================================================
  
  DELETE FROM public.job_applications 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_applications_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % job applications', v_applications_deleted;
  
  -- ============================================================================
  -- DELETE: Jobs (parent table)
  -- ============================================================================
  
  DELETE FROM public.jobs 
  WHERE e2e_run_id = v_e2e_run_id;
  
  GET DIAGNOSTICS v_jobs_deleted = ROW_COUNT;
  RAISE NOTICE 'Deleted % jobs', v_jobs_deleted;
  
  -- ============================================================================
  -- VALIDATION: Count after cleanup
  -- ============================================================================
  
  PERFORM FROM public.job_applications WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some job applications still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All job applications deleted';
  END IF;
  
  PERFORM FROM public.jobs WHERE e2e_run_id = v_e2e_run_id;
  IF FOUND THEN
    RAISE WARNING 'Some jobs still exist after cleanup!';
  ELSE
    RAISE NOTICE '✓ All jobs deleted';
  END IF;
  
  -- ============================================================================
  -- SUMMARY
  -- ============================================================================
  
  RAISE NOTICE '=== Test Jobs Cleanup Summary ===';
  RAISE NOTICE 'Applications Deleted: %', v_applications_deleted;
  RAISE NOTICE 'Jobs Deleted: %', v_jobs_deleted;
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
CREATE OR REPLACE FUNCTION cleanup_test_jobs_rollback(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_applications_deleted BIGINT;
  v_jobs_deleted BIGINT;
BEGIN
  -- Delete applications
  DELETE FROM public.job_applications WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_applications_deleted = ROW_COUNT;
  
  -- Delete jobs
  DELETE FROM public.jobs WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_jobs_deleted = ROW_COUNT;
  
  -- Rollback
  RAISE EXCEPTION 'ROLLBACK_TEST';
  
EXCEPTION
  WHEN OTHERS THEN
    IF SQLERRM = 'ROLLBACK_TEST' THEN
      RETURN QUERY SELECT 'job_applications'::TEXT, v_applications_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN QUERY SELECT 'jobs'::TEXT, v_jobs_deleted::BIGINT, 'ROLLED_BACK'::TEXT;
      RETURN;
    ELSE
      RAISE;
    END IF;
END;
$$;

-- Actual cleanup
CREATE OR REPLACE FUNCTION cleanup_test_jobs(p_run_id TEXT)
RETURNS TABLE(
  table_name TEXT,
  records_deleted BIGINT,
  status TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
AS $$
DECLARE
  v_applications_deleted BIGINT;
  v_jobs_deleted BIGINT;
BEGIN
  -- Delete applications
  DELETE FROM public.job_applications WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_applications_deleted = ROW_COUNT;
  
  -- Delete jobs
  DELETE FROM public.jobs WHERE e2e_run_id = p_run_id;
  GET DIAGNOSTICS v_jobs_deleted = ROW_COUNT;
  
  RETURN QUERY SELECT 'job_applications'::TEXT, v_applications_deleted::BIGINT, 'DELETED'::TEXT;
  RETURN QUERY SELECT 'jobs'::TEXT, v_jobs_deleted::BIGINT, 'DELETED'::TEXT;
END;
$$;

-- ============================================================================
-- GRANT PERMISSIONS
-- ============================================================================

GRANT EXECUTE ON FUNCTION cleanup_test_jobs_rollback(TEXT) TO authenticated;
GRANT EXECUTE ON FUNCTION cleanup_test_jobs(TEXT) TO authenticated;

-- ============================================================================
-- USAGE EXAMPLES
-- ============================================================================

-- Example 1: Test with rollback
-- SELECT * FROM cleanup_test_jobs_rollback('e2e_20260605_golden_001');

-- Example 2: Actual cleanup
-- SELECT * FROM cleanup_test_jobs('e2e_20260605_golden_001');

-- Example 3: Manual cleanup with validation
-- DO $$
-- DECLARE
--   v_count INT;
-- BEGIN
--   -- Count before
--   SELECT COUNT(*) INTO v_count FROM public.job_applications WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Applications before: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.jobs WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Jobs before: %', v_count;
--   
--   -- Delete
--   DELETE FROM public.job_applications WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   DELETE FROM public.jobs WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   
--   -- Count after
--   SELECT COUNT(*) INTO v_count FROM public.job_applications WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Applications after: %', v_count;
--   
--   SELECT COUNT(*) INTO v_count FROM public.jobs WHERE e2e_run_id = 'e2e_20260605_golden_001';
--   RAISE NOTICE 'Jobs after: %', v_count;
-- END $$;
