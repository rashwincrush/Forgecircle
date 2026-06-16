-- P2 Fix: Admin messaging dashboard optimizations
-- Date: 2026-06-16
-- Issue: N+1 stats query (4 round-trips) and no pagination support.
-- Fix: Add batch stats RPC and pagination helper.
-- Note: Uses RETURN NEXT pattern to avoid PL/pgSQL variable / table column ambiguity.

-- ============================================================================
-- 1. BATCH STATS RPC (replaces 4 separate count queries)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_message_report_stats()
RETURNS TABLE (
  status TEXT,
  count BIGINT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  rec RECORD;
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR rec IN
    SELECT
      COALESCE(r.status, 'open') AS r_status,
      COUNT(*)::BIGINT AS r_count
    FROM public.reported_messages r
    GROUP BY r.status
  LOOP
    status := rec.r_status;
    count := rec.r_count;
    RETURN NEXT;
  END LOOP;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_message_report_stats() TO authenticated;

-- ============================================================================
-- 2. PAGINATED REPORTS RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_message_reports_paginated(
  p_status TEXT DEFAULT NULL,
  p_search TEXT DEFAULT NULL,
  p_limit INTEGER DEFAULT 50,
  p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
  id UUID,
  reporter_id UUID,
  reporter_name TEXT,
  reporter_email TEXT,
  message_id UUID,
  message_body TEXT,
  message_sender_id UUID,
  message_created_at TIMESTAMPTZ,
  thread_id UUID,
  reason TEXT,
  details TEXT,
  status TEXT,
  resolved_by UUID,
  resolver_name TEXT,
  resolution_notes TEXT,
  created_at TIMESTAMPTZ,
  resolved_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  rec RECORD;
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  FOR rec IN
    SELECT
      r.id AS r_id,
      r.reporter_id AS r_reporter_id,
      rp.full_name AS r_reporter_name,
      rp.email AS r_reporter_email,
      r.message_id AS r_message_id,
      LEFT(m.body, 200) AS r_message_body,
      m.sender_id AS r_message_sender_id,
      m.created_at AS r_message_created_at,
      r.thread_id AS r_thread_id,
      r.reason AS r_reason,
      r.details AS r_details,
      r.status AS r_status,
      r.resolved_by AS r_resolved_by,
      resp.full_name AS r_resolver_name,
      r.resolution_notes AS r_resolution_notes,
      r.created_at AS r_created_at,
      r.resolved_at AS r_resolved_at
    FROM public.reported_messages r
    LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
    LEFT JOIN public.dm_messages m ON m.id = r.message_id
    LEFT JOIN public.profiles resp ON resp.id = r.resolved_by
    WHERE
      (p_status IS NULL OR r.status = p_status)
      AND (
        p_search IS NULL
        OR r.reason ILIKE '%' || p_search || '%'
        OR r.details ILIKE '%' || p_search || '%'
        OR rp.full_name ILIKE '%' || p_search || '%'
        OR rp.email ILIKE '%' || p_search || '%'
      )
    ORDER BY r.created_at DESC
    LIMIT p_limit
    OFFSET p_offset
  LOOP
    id := rec.r_id;
    reporter_id := rec.r_reporter_id;
    reporter_name := rec.r_reporter_name;
    reporter_email := rec.r_reporter_email;
    message_id := rec.r_message_id;
    message_body := rec.r_message_body;
    message_sender_id := rec.r_message_sender_id;
    message_created_at := rec.r_message_created_at;
    thread_id := rec.r_thread_id;
    reason := rec.r_reason;
    details := rec.r_details;
    status := rec.r_status;
    resolved_by := rec.r_resolved_by;
    resolver_name := rec.r_resolver_name;
    resolution_notes := rec.r_resolution_notes;
    created_at := rec.r_created_at;
    resolved_at := rec.r_resolved_at;
    RETURN NEXT;
  END LOOP;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_message_reports_paginated(TEXT, TEXT, INTEGER, INTEGER) TO authenticated;
