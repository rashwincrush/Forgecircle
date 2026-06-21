-- P1 Fix: Messaging Moderation Enterprise Features
-- Date: 2026-06-16
-- Issue: No batch resolve, export, or hard-delete capability for admins.
-- Fix: Add batch resolve, export, and super_admin-only delete RPCs.

-- ============================================================================
-- 1. BULK RESOLVE RPC
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_bulk_resolve_message_reports(
  p_report_ids UUID[],
  p_status TEXT,
  p_notes TEXT DEFAULT NULL
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
  v_count INTEGER := 0;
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

  IF NOT (p_status = ANY(v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid status. Must be one of: under_review, resolved, dismissed';
  END IF;

  UPDATE public.reported_messages
  SET
    status = p_status,
    resolved_by = v_admin_id,
    resolution_notes = COALESCE(p_notes, resolution_notes),
    resolved_at = NOW(),
    updated_at = NOW()
  WHERE id = ANY(p_report_ids)
    AND status IN ('open', 'under_review');

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_bulk_resolve_message_reports(UUID[], TEXT, TEXT) TO authenticated;

-- ============================================================================
-- 2. EXPORT RPC (CSV-ready JSON)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_export_message_reports(
  p_status TEXT DEFAULT NULL,
  p_search TEXT DEFAULT NULL
)
RETURNS TABLE (
  id UUID,
  reporter_email TEXT,
  reporter_name TEXT,
  reason TEXT,
  details TEXT,
  message_body TEXT,
  message_sender_email TEXT,
  status TEXT,
  created_at TIMESTAMPTZ,
  resolved_at TIMESTAMPTZ,
  resolver_name TEXT,
  resolution_notes TEXT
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
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    r.id,
    rp.email AS reporter_email,
    rp.full_name AS reporter_name,
    r.reason,
    r.details,
    LEFT(m.body, 500) AS message_body,
    sp.email AS message_sender_email,
    r.status,
    r.created_at,
    r.resolved_at,
    resp.full_name AS resolver_name,
    r.resolution_notes
  FROM public.reported_messages r
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles sp ON sp.id = m.sender_id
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
  ORDER BY r.created_at DESC;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_export_message_reports(TEXT, TEXT) TO authenticated;

-- ============================================================================
-- 3. HARD DELETE RPC (super_admin only)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_delete_message_report(
  p_report_id UUID
)
RETURNS VOID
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
    WHERE profiles.id = v_admin_id AND role = 'super_admin'
  ) THEN
    RAISE EXCEPTION 'Super Admin access required';
  END IF;

  DELETE FROM public.reported_messages WHERE id = p_report_id;
END;
$$;

GRANT EXECUTE ON FUNCTION public.admin_delete_message_report(UUID) TO authenticated;
