-- P2 Fix: Admin messaging dashboard optimizations
-- Date: 2026-06-16
-- Issue: N+1 stats query (4 round-trips) and no pagination support.
-- Fix: Add batch stats RPC and pagination helper.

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
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    COALESCE(r.status, 'open') AS status,
    COUNT(*)::BIGINT AS count
  FROM public.reported_messages r
  GROUP BY r.status;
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
BEGIN
  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    r.id,
    r.reporter_id,
    rp.full_name AS reporter_name,
    rp.email AS reporter_email,
    r.message_id,
    LEFT(m.body, 200) AS message_body,
    m.sender_id AS message_sender_id,
    m.created_at AS message_created_at,
    r.thread_id,
    r.reason,
    r.details,
    r.status,
    r.resolved_by,
    resp.full_name AS resolver_name,
    r.resolution_notes,
    r.created_at,
    r.resolved_at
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
  OFFSET p_offset;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_message_reports_paginated(TEXT, TEXT, INTEGER, INTEGER) TO authenticated;
