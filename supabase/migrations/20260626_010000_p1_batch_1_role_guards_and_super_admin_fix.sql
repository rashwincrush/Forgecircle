-- P1 Fix Batch 1: backend role guards and super-admin helper fix
-- Applied via MCP apply_migration to project sjksibkuxvduuuvakwqx
-- No destructive changes; only CREATE OR REPLACE FUNCTION updates.

-- 1. Fix fc_is_super_admin() so it returns true only for super_admin
CREATE OR REPLACE FUNCTION public.fc_is_super_admin()
 RETURNS boolean
 LANGUAGE sql
 STABLE SECURITY DEFINER
 SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT public.is_super_admin();
$function$;

-- 2. Reject employer from mentorship_request_create
CREATE OR REPLACE FUNCTION public.mentorship_request_create(p_mentor_id uuid, p_message text, p_goals text)
 RETURNS uuid
 LANGUAGE plpgsql
 SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
declare
  v_mentee_id       uuid := auth.uid();
  v_mentee_role     text;
  v_mentee_ok       boolean;
  v_mentor_ok       boolean;
  v_programs_ok     boolean;
  v_recent_count    integer;
  v_has_active_rel  boolean;
  v_request_id      uuid;
begin
  IF NOT EXISTS (
    SELECT 1 FROM public.feature_flags
    WHERE key = 'mentorship_enabled' AND enabled = true
  ) THEN
    RAISE EXCEPTION 'Mentorship is not enabled';
  END IF;

  if v_mentee_id is null then
    raise exception 'Not authenticated'
      using errcode = '28000';
  end if;

  v_mentee_role := public.get_actor_role(v_mentee_id)::text;
  if v_mentee_role not in ('alumni','student') then
    raise exception 'Only alumni and students can request mentorship'
      using errcode = '42501';
  end if;

  select (approval_status = 'approved'
          and coalesce(is_deleted, false) = false
          and coalesce(is_active, true) = true)
  into v_mentee_ok
  from public.profiles
  where id = v_mentee_id;

  if not v_mentee_ok then
    raise exception 'Mentee profile not eligible for mentorship';
  end if;

  v_programs_ok := public.is_mentee_below_program_limit(v_mentee_id);
  if not v_programs_ok then
    raise exception 'You have reached the maximum of 5 mentorship programs (active or pending).'
      using errcode = 'P0001';
  end if;

  v_mentor_ok := public.is_mentor_selectable(p_mentor_id);
  if not v_mentor_ok then
    raise exception 'Mentor not available for selection';
  end if;

  select exists (
    select 1
    from public.mentorship_relationships
    where mentor_id = p_mentor_id
      and mentee_id = v_mentee_id
      and status = 'active'
      and end_date is null
  ) into v_has_active_rel;

  if v_has_active_rel then
    raise exception 'You already have an active mentorship with this mentor.';
  end if;

  select count(*) into v_recent_count
  from public.mentorship_requests
  where mentee_id = v_mentee_id
    and mentor_id = p_mentor_id
    and created_at >= now() - interval '48 hours';

  if v_recent_count >= 3 then
    raise exception 'You have already sent 3 requests to this mentor in the last 48 hours. Please try again later.'
      using errcode = 'P0001';
  end if;

  insert into public.mentorship_requests (
    mentee_id,
    mentor_id,
    status,
    message,
    goals
  ) values (
    v_mentee_id,
    p_mentor_id,
    'pending',
    p_message,
    p_goals
  )
  returning id into v_request_id;

  return v_request_id;
end;
$function$;

-- 3. Reject employer from list_groups_for_current_user
CREATE OR REPLACE FUNCTION public.list_groups_for_current_user()
 RETURNS TABLE(id uuid, name text, description text, is_private boolean, is_admin_only_posts boolean, is_approved boolean, approval_status approval_status, is_rejected boolean, is_archived boolean, alumni_only boolean, created_by uuid, group_avatar_url text, tags text[], created_at timestamp with time zone, updated_at timestamp with time zone, is_member boolean, is_admin boolean)
 LANGUAGE plpgsql
 STABLE
 SET search_path TO 'public', 'auth', 'extensions'
AS $function$
BEGIN
  IF public.get_actor_role(auth.uid())::text = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot access groups' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    g.id,
    g.name,
    g.description,
    g.is_private,
    g.is_admin_only_posts,
    g.is_approved,
    g.approval_status,
    g.is_rejected,
    g.is_archived,
    g.alumni_only,
    g.created_by,
    g.group_avatar_url,
    g.tags,
    g.created_at,
    g.updated_at,
    (gm.user_id IS NOT NULL)      AS is_member,
    (gm.role = 'admin')           AS is_admin
  FROM public.groups g
  LEFT JOIN public.group_members gm
    ON gm.group_id = g.id
   AND gm.user_id  = auth.uid();
END;
$function$;

-- 4. Filter list_active_alumni_giving_items_with_stats by caller role
CREATE OR REPLACE FUNCTION public.list_active_alumni_giving_items_with_stats()
 RETURNS TABLE(id uuid, title text, description text, purpose_type alumni_giving_item_purpose_type, goal_amount numeric, currency text, payment_mode alumni_giving_payment_mode, manual_instructions text, reference_label text, requires_proof boolean, is_refundable boolean, allow_anonymous boolean, allow_students boolean, allow_employers boolean, compliance_disclaimer text, status alumni_giving_item_status, starts_at timestamp with time zone, ends_at timestamp with time zone, created_at timestamp with time zone, total_raised numeric, verified_contributor_count bigint)
 LANGUAGE plpgsql
 STABLE SECURITY DEFINER
 SET search_path TO 'public'
AS $function$
DECLARE
  v_role text;
BEGIN
  v_role := public.get_actor_role(auth.uid())::text;

  RETURN QUERY
  SELECT
    agi.id,
    agi.title,
    agi.description,
    agi.purpose_type,
    agi.goal_amount,
    agi.currency,
    agi.payment_mode,
    agi.manual_instructions,
    agi.reference_label,
    agi.requires_proof,
    agi.is_refundable,
    agi.allow_anonymous,
    agi.allow_students,
    agi.allow_employers,
    agi.compliance_disclaimer,
    agi.status,
    agi.starts_at,
    agi.ends_at,
    agi.created_at,
    COALESCE(
      (SELECT SUM(c.amount) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS total_raised,
    COALESCE(
      (SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c
       WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')),
      0
    ) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  WHERE agi.status = 'active'
    AND (agi.starts_at IS NULL OR agi.starts_at <= now())
    AND (agi.ends_at IS NULL OR agi.ends_at >= now())
    AND (
      v_role IN ('alumni', 'admin', 'super_admin', 'placement_officer')
      OR (v_role = 'student' AND agi.allow_students = true)
      OR (v_role = 'employer' AND agi.allow_employers = true)
    )
  ORDER BY agi.created_at DESC;
END;
$function$;
