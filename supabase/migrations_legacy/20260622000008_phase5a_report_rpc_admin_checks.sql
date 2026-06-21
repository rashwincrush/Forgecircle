-- ============================================================================
-- Phase 5A: Report RPC Admin-Check Hardening & Grant Cleanup
-- ============================================================================
-- Purpose: Ensure all placement report RPCs have admin role checks in their
--          function bodies and that anon/PUBLIC execute grants are revoked.
--
-- Discovery result (2026-06-22):
--   - get_department_placement_report  → ALREADY HAS admin body check (phase3b)
--   - get_batch_placement_report       → ALREADY HAS admin body check (phase3b)
--   - get_company_hiring_report        → ALREADY HAS admin body check (phase3b)
--   - get_unplaced_students            → ALREADY HAS admin body check (phase3b)
--   - get_drive_applicants             → ALREADY HAS admin body check (phase2)
--
-- Gap found:
--   - phase3b migration grants EXECUTE to authenticated but does NOT explicitly
--     REVOKE from anon or PUBLIC.
--   - phase2 migration already revokes from anon and PUBLIC for get_drive_applicants.
--
-- This migration adds explicit REVOKE statements for defense in depth.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Revoke anon/PUBLIC execute on all report RPCs (idempotent)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_department_placement_report' AND pronamespace = 'public'::regnamespace) THEN
        REVOKE EXECUTE ON FUNCTION public.get_department_placement_report(UUID) FROM anon;
        REVOKE EXECUTE ON FUNCTION public.get_department_placement_report(UUID) FROM PUBLIC;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_batch_placement_report' AND pronamespace = 'public'::regnamespace) THEN
        REVOKE EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) FROM anon;
        REVOKE EXECUTE ON FUNCTION public.get_batch_placement_report(UUID) FROM PUBLIC;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_company_hiring_report' AND pronamespace = 'public'::regnamespace) THEN
        REVOKE EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) FROM anon;
        REVOKE EXECUTE ON FUNCTION public.get_company_hiring_report(UUID) FROM PUBLIC;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_unplaced_students' AND pronamespace = 'public'::regnamespace) THEN
        REVOKE EXECUTE ON FUNCTION public.get_unplaced_students(UUID) FROM anon;
        REVOKE EXECUTE ON FUNCTION public.get_unplaced_students(UUID) FROM PUBLIC;
    END IF;

    IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'get_drive_applicants' AND pronamespace = 'public'::regnamespace) THEN
        REVOKE EXECUTE ON FUNCTION public.get_drive_applicants(UUID) FROM anon;
        REVOKE EXECUTE ON FUNCTION public.get_drive_applicants(UUID) FROM PUBLIC;
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Verify body checks are present (defensive; will raise if missing)
-- ---------------------------------------------------------------------------
DO $$
DECLARE
    v_body text;
    v_required text := 'Admin access required';
BEGIN
    SELECT prosrc INTO v_body
    FROM pg_proc
    WHERE proname = 'get_department_placement_report' AND pronamespace = 'public'::regnamespace;
    IF v_body IS NOT NULL AND v_body NOT LIKE '%' || v_required || '%' THEN
        RAISE EXCEPTION 'get_department_placement_report is missing admin body check';
    END IF;

    SELECT prosrc INTO v_body
    FROM pg_proc
    WHERE proname = 'get_batch_placement_report' AND pronamespace = 'public'::regnamespace;
    IF v_body IS NOT NULL AND v_body NOT LIKE '%' || v_required || '%' THEN
        RAISE EXCEPTION 'get_batch_placement_report is missing admin body check';
    END IF;

    SELECT prosrc INTO v_body
    FROM pg_proc
    WHERE proname = 'get_company_hiring_report' AND pronamespace = 'public'::regnamespace;
    IF v_body IS NOT NULL AND v_body NOT LIKE '%' || v_required || '%' THEN
        RAISE EXCEPTION 'get_company_hiring_report is missing admin body check';
    END IF;

    SELECT prosrc INTO v_body
    FROM pg_proc
    WHERE proname = 'get_unplaced_students' AND pronamespace = 'public'::regnamespace;
    IF v_body IS NOT NULL AND v_body NOT LIKE '%' || v_required || '%' THEN
        RAISE EXCEPTION 'get_unplaced_students is missing admin body check';
    END IF;

    SELECT prosrc INTO v_body
    FROM pg_proc
    WHERE proname = 'get_drive_applicants' AND pronamespace = 'public'::regnamespace;
    IF v_body IS NOT NULL AND v_body NOT LIKE '%' || v_required || '%' THEN
        RAISE EXCEPTION 'get_drive_applicants is missing admin body check';
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 3. Rollback notes
-- ---------------------------------------------------------------------------
-- To rollback this migration:
--   -- Re-grants are NOT provided here because anon should never have access
--   -- to report RPCs. If a mistaken revoke occurred, inspect the original
--   -- migrations for the correct grant state.
--
--   -- If absolutely necessary to restore a broader grant (not recommended):
--   -- GRANT EXECUTE ON FUNCTION public.get_department_placement_report(UUID) TO anon;
-- ============================================================================
