-- ============================================================================
-- B2F Fix Mode — Layer 2b (part 1)
-- 2026-07-28
--
-- Implements 3 of the 5 remaining dead RPCs:
--   - get_admin_job_application
--   - set_admin_job_application_status
--   - export_table_data
--
-- Remaining for part 2:
--   - admin_hard_delete_user
--   - approve_super_admin_change
--
-- All functions are SECURITY DEFINER, set explicit search_path, and use the
-- canonical is_admin_like() permission check (V2 SSOT-aware).
--
-- Reversibility: each function is CREATE OR REPLACE; dropping it will restore
-- the previous orphan state.
-- ============================================================================

BEGIN;

-- ─────────────────────────────────────────────────────────────────────────────
-- get_admin_job_application
-- ─────────────────────────────────────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.get_admin_job_application(uuid);

CREATE OR REPLACE FUNCTION public.get_admin_job_application(p_application_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  SELECT to_jsonb(t) INTO v_result
  FROM public.job_applications t
  WHERE t.id = p_application_id;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.get_admin_job_application(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.get_admin_job_application(uuid) TO "authenticated";


-- ─────────────────────────────────────────────────────────────────────────────
-- set_admin_job_application_status
-- ─────────────────────────────────────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.set_admin_job_application_status(uuid, text, text);

CREATE OR REPLACE FUNCTION public.set_admin_job_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_result jsonb;
  v_valid_statuses text[] := ARRAY[
    'submitted','under_review','shortlisted','interviewing','offered','hired','rejected','withdrawn'
  ];
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_status IS NULL OR NOT (p_status = ANY (v_valid_statuses)) THEN
    RAISE EXCEPTION 'Invalid application status: %', p_status
      USING ERRCODE = '22023';
  END IF;

  UPDATE public.job_applications t
  SET
    status                 = p_status,
    internal_notes         = COALESCE(p_notes, t.internal_notes),
    last_status_changed_at = now(),
    status_changed_by      = auth.uid(),
    updated_at             = now()
  WHERE t.id = p_application_id
  RETURNING to_jsonb(t.*) INTO v_result;

  IF v_result IS NULL THEN
    RAISE EXCEPTION 'Application not found'
      USING ERRCODE = 'P0002';
  END IF;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.set_admin_job_application_status(uuid, text, text) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.set_admin_job_application_status(uuid, text, text) TO "authenticated";


-- ─────────────────────────────────────────────────────────────────────────────
-- export_table_data
-- ─────────────────────────────────────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.export_table_data(text, integer);

CREATE OR REPLACE FUNCTION public.export_table_data(
  p_table_name text,
  p_max_rows integer DEFAULT 10000
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_allowed text[] := ARRAY['profiles','events','companies','jobs','mentorship_requests','group_posts'];
  v_result jsonb;
BEGIN
  IF NOT public.is_admin_like(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required'
      USING ERRCODE = '42501';
  END IF;

  IF p_table_name IS NULL OR NOT (p_table_name = ANY (v_allowed)) THEN
    RAISE EXCEPTION 'Export not allowed for table: %', p_table_name
      USING ERRCODE = '22023';
  END IF;

  IF p_max_rows IS NULL OR p_max_rows <= 0 OR p_max_rows > 10000 THEN
    p_max_rows := 10000;
  END IF;

  EXECUTE format(
    'SELECT COALESCE(jsonb_agg(to_jsonb(t)), ''[]''::jsonb) FROM (SELECT * FROM public.%I LIMIT %L) t',
    p_table_name,
    p_max_rows
  ) INTO v_result;

  RETURN v_result;
END;
$$;

ALTER FUNCTION public.export_table_data(text, integer) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.export_table_data(text, integer) TO "authenticated";


COMMIT;
