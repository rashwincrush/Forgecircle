-- Fix ambiguous "id" column reference in messaging admin functions.
-- Functions that RETURN TABLE(id uuid, ...) have an OUT parameter named "id".
-- Inside those functions, unqualified "WHERE id = v_admin_id" is ambiguous
-- between the OUT parameter and profiles.id. Qualify all occurrences to profiles.id.

CREATE OR REPLACE FUNCTION public.admin_message_reports_paginated(
  p_status text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(id uuid, reporter_id uuid, reporter_name text, reporter_email text, message_id uuid, message_body text, message_sender_id uuid, message_created_at timestamp with time zone, thread_id uuid, reason text, details text, status text, resolved_by uuid, resolver_name text, resolution_notes text, created_at timestamp with time zone, resolved_at timestamp with time zone)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('messaging_enabled');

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
    r.reporter_id,
    rp.full_name AS reporter_name,
    rp.email AS reporter_email,
    r.message_id,
    m.body AS message_body,
    m.sender_id AS message_sender_id,
    m.created_at AS message_created_at,
    m.thread_id,
    r.reason,
    r.details,
    r.status,
    r.resolved_by,
    ap.full_name AS resolver_name,
    r.resolution_notes,
    r.created_at,
    r.resolved_at
  FROM public.reported_messages r
  JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles ap ON ap.id = r.resolved_by
  WHERE (p_status IS NULL OR r.status = p_status)
    AND (
      p_search IS NULL OR p_search = ''
      OR rp.full_name ILIKE '%' || p_search || '%'
      OR rp.email ILIKE '%' || p_search || '%'
      OR m.body ILIKE '%' || p_search || '%'
      OR r.reason ILIKE '%' || p_search || '%'
    )
  ORDER BY r.created_at DESC
  LIMIT p_limit OFFSET p_offset;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_resolve_message_report(
  p_report_id uuid,
  p_status text,
  p_notes text DEFAULT NULL::text
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('messaging_enabled');

  IF v_admin_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM public.profiles
    WHERE profiles.id = v_admin_id AND role IN ('admin', 'super_admin')
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  UPDATE public.reported_messages
  SET status = p_status,
      resolved_by = v_admin_id,
      resolution_notes = p_notes,
      resolved_at = NOW(),
      updated_at = NOW()
  WHERE id = p_report_id;
END;
$$;

CREATE OR REPLACE FUNCTION public.admin_bulk_resolve_message_reports(
  p_report_ids uuid[],
  p_status text,
  p_notes text DEFAULT NULL::text
)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
  v_valid_statuses TEXT[] := ARRAY['under_review', 'resolved', 'dismissed'];
  v_count INTEGER := 0;
BEGIN
  PERFORM public.require_feature_flag('messaging_enabled');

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

CREATE OR REPLACE FUNCTION public.admin_export_message_reports(
  p_status text DEFAULT NULL::text,
  p_search text DEFAULT NULL::text
)
RETURNS TABLE(id uuid, reporter_email text, reporter_name text, reason text, details text, message_body text, message_sender_email text, status text, created_at timestamp with time zone, resolved_at timestamp with time zone, resolver_name text, resolution_notes text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id UUID := auth.uid();
BEGIN
  PERFORM public.require_feature_flag('messaging_enabled');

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
    m.body AS message_body,
    sp.email AS message_sender_email,
    r.status,
    r.created_at,
    r.resolved_at,
    ap.full_name AS resolver_name,
    r.resolution_notes
  FROM public.reported_messages r
  JOIN public.dm_messages m ON m.id = r.message_id
  LEFT JOIN public.profiles rp ON rp.id = r.reporter_id
  LEFT JOIN public.profiles sp ON sp.id = m.sender_id
  LEFT JOIN public.profiles ap ON ap.id = r.resolved_by
  WHERE (p_status IS NULL OR r.status = p_status)
    AND (
      p_search IS NULL OR p_search = ''
      OR rp.full_name ILIKE '%' || p_search || '%'
      OR rp.email ILIKE '%' || p_search || '%'
      OR m.body ILIKE '%' || p_search || '%'
      OR r.reason ILIKE '%' || p_search || '%'
    )
  ORDER BY r.created_at DESC;
END;
$$;
