-- P1-5 Layer 1/2: Directory profile moderation queue — backend RPCs
--
-- Adds admin-only RPCs to list profiles pending moderation review and to
-- approve/reject/hide/show them with a reason.

DROP FUNCTION IF EXISTS public.admin_list_profiles_for_approval(text, text, text, integer, integer);
DROP FUNCTION IF EXISTS public.admin_list_profiles_for_approval(text, integer, integer);
DROP FUNCTION IF EXISTS public.admin_update_profile_approval(uuid, text, text);

CREATE OR REPLACE FUNCTION public.admin_list_profiles_for_approval(
  p_status text DEFAULT 'all',
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid,
  first_name text,
  last_name text,
  full_name text,
  graduation_year integer,
  degree_program text,
  department text,
  current_job_title text,
  company_name text,
  location text,
  location_city text,
  location_country text,
  avatar_url text,
  role text,
  approval_status text,
  is_active boolean,
  is_deleted boolean,
  show_in_directory boolean,
  is_hidden boolean,
  bio text,
  about text,
  headline text,
  batch_year integer,
  batch text,
  degree text,
  is_mentor boolean,
  is_available_for_mentorship boolean,
  mentor_status text,
  is_verified boolean,
  admin_notes text,
  created_at timestamp with time zone,
  updated_at timestamp with time zone,
  tenant_id uuid,
  total_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean := public.app_is_admin();
  v_tenant   uuid    := public.current_tenant_id();
  v_status   text    := lower(coalesce(nullif(trim(p_status), ''), 'all'));
BEGIN
  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    p.id,
    p.first_name, p.last_name, p.full_name, p.graduation_year, p.degree_program, p.department,
    p.current_job_title, p.company_name, p.location, p.location_city, p.location_country, p.avatar_url,
    p.primary_role::text,
    p.approval_status::text,
    p.is_active, p.is_deleted, p.show_in_directory, p.is_hidden,
    p.bio, p.about, p.headline,
    p.batch_year, p.batch, p.degree,
    p.is_mentor, p.is_available_for_mentorship, p.mentor_status::text,
    p.is_verified,
    p.admin_notes,
    p.created_at, p.updated_at,
    p.tenant_id,
    COUNT(*) OVER () AS total_count
  FROM public.profiles p
  WHERE p.tenant_id = v_tenant
    AND COALESCE(p.is_deleted, false) = false
    AND (
      v_status = 'all' AND (
        p.approval_status IN ('pending'::public.profile_approval_status, 'rejected'::public.profile_approval_status)
        OR p.is_hidden = true
        OR p.show_in_directory = false
      )
      OR (v_status = 'pending' AND p.approval_status = 'pending'::public.profile_approval_status)
      OR (v_status = 'rejected' AND p.approval_status = 'rejected'::public.profile_approval_status)
      OR (v_status = 'hidden' AND (p.is_hidden = true OR p.show_in_directory = false))
    )
  ORDER BY p.updated_at DESC NULLS LAST
  LIMIT COALESCE(p_limit, 50)
  OFFSET COALESCE(p_offset, 0);
END;
$function$;

CREATE OR REPLACE FUNCTION public.admin_update_profile_approval(
  p_profile_id uuid,
  p_action text,
  p_reason text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin  boolean := public.app_is_admin();
  v_tenant    uuid    := public.current_tenant_id();
  v_action    text    := lower(coalesce(nullif(trim(p_action), ''), ''));
  v_reason    text    := nullif(trim(coalesce(p_reason, '')), '');
  v_profile   record;
BEGIN
  IF NOT v_is_admin THEN
    RETURN jsonb_build_object('success', false, 'error', 'Admin access required');
  END IF;

  IF p_profile_id IS NULL OR v_action NOT IN ('approve', 'reject', 'hide', 'show', 'review') THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid profile or action');
  END IF;

  SELECT * INTO v_profile
  FROM public.profiles
  WHERE id = p_profile_id
    AND tenant_id = v_tenant;

  IF v_profile.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Profile not found');
  END IF;

  CASE v_action
    WHEN 'approve' THEN
      UPDATE public.profiles
      SET
        approval_status = 'approved'::public.profile_approval_status,
        is_approved = true,
        show_in_directory = true,
        is_hidden = false,
        approval_reason = COALESCE(v_reason, approval_reason),
        updated_at = now()
      WHERE id = p_profile_id;

    WHEN 'reject' THEN
      UPDATE public.profiles
      SET
        approval_status = 'rejected'::public.profile_approval_status,
        is_approved = false,
        show_in_directory = false,
        is_hidden = true,
        rejected_by = auth.uid(),
        rejection_reason = COALESCE(v_reason, rejection_reason),
        updated_at = now()
      WHERE id = p_profile_id;

    WHEN 'hide' THEN
      UPDATE public.profiles
      SET
        show_in_directory = false,
        is_hidden = true,
        admin_notes = COALESCE(v_reason, admin_notes),
        updated_at = now()
      WHERE id = p_profile_id;

    WHEN 'show' THEN
      UPDATE public.profiles
      SET
        show_in_directory = true,
        is_hidden = false,
        admin_notes = COALESCE(v_reason, admin_notes),
        updated_at = now()
      WHERE id = p_profile_id;

    WHEN 'review' THEN
      UPDATE public.profiles
      SET
        admin_notes = COALESCE(v_reason, admin_notes),
        updated_at = now()
      WHERE id = p_profile_id;
  END CASE;

  RETURN jsonb_build_object('success', true, 'profile_id', p_profile_id, 'action', v_action);
END;
$function$;
