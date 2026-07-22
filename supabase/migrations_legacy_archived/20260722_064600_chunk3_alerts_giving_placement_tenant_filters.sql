-- Chunk 3 of broad SECURITY DEFINER audit:
-- Add tenant scoping and auth guards to alert performance, alumni giving, and placement summary RPCs.

BEGIN;

-- 1. Alert performance stats: only self or admin; scope jobs to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alert_performance_stats(p_user_id uuid)
RETURNS TABLE(alert_id uuid, total_jobs bigint, jobs_this_week bigint, avg_match_score numeric)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF p_user_id != auth.uid() AND NOT public.app_is_admin() THEN
    RAISE EXCEPTION 'Not authorized to view these alert stats' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT 
    ja.id AS alert_id,
    COUNT(j.id)::BIGINT AS total_jobs,
    COUNT(CASE WHEN j.created_at >= NOW() - INTERVAL '7 days' THEN 1 END)::BIGINT AS jobs_this_week,
    ROUND(AVG(
      CASE 
        WHEN j.id IS NOT NULL THEN 
          COALESCE(
            (
              SELECT COUNT(*) * 20
              FROM UNNEST(ja.keywords) AS alert_keyword
              WHERE alert_keyword ILIKE ANY(
                SELECT '%' || keyword || '%'
                FROM UNNEST(
                  ARRAY[
                    COALESCE(j.title, ''),
                    COALESCE(j.description, ''),
                    COALESCE(j.company_name, ''),
                    COALESCE(j.industry, '')
                  ]
                ) AS keyword
                WHERE keyword != ''
              )
            ),
            0
          )
        ELSE 0
      END
    ), 0)::NUMERIC AS avg_match_score
  FROM job_alerts ja
  JOIN public.profiles p ON p.id = ja.user_id AND p.tenant_id = public.current_tenant_id()
  LEFT JOIN jobs j ON (
    (ja.keywords IS NULL OR ja.keywords = '{}' OR 
     EXISTS (
       SELECT 1 FROM UNNEST(ja.keywords) k
       WHERE j.title ILIKE '%' || k || '%'
          OR j.description ILIKE '%' || k || '%'
     )
    )
    AND (ja.location IS NULL OR ja.location = '' OR j.location ILIKE '%' || ja.location || '%')
    AND (ja.job_type IS NULL OR ja.job_type = '' OR j.job_type = ja.job_type)
    AND j.status = 'approved'
    AND j.is_active = true
    AND j.created_at >= ja.created_at
    AND j.tenant_id = public.current_tenant_id()
  )
  WHERE ja.user_id = p_user_id
    AND ja.is_active = true
  GROUP BY ja.id;
END;
$function$;

-- 2. Alumni giving items for an entity: scope to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alumni_giving_items_for_entity(
  p_link_type text,
  p_linked_entity_id uuid
)
RETURNS TABLE(
  id uuid, title text, description text, purpose_type public.alumni_giving_item_purpose_type,
  goal_amount numeric, currency text, payment_mode public.alumni_giving_payment_mode,
  manual_instructions text, reference_label text, requires_proof boolean, is_refundable boolean,
  allow_anonymous boolean, allow_students boolean, allow_employers boolean,
  status public.alumni_giving_item_status, starts_at timestamp with time zone,
  ends_at timestamp with time zone, is_primary boolean, display_context text,
  total_raised numeric, verified_contributor_count bigint
)
LANGUAGE plpgsql
STABLE SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  RETURN QUERY
  SELECT agi.id, agi.title, agi.description, agi.purpose_type, agi.goal_amount, agi.currency, agi.payment_mode,
    agi.manual_instructions, agi.reference_label, agi.requires_proof, agi.is_refundable, agi.allow_anonymous,
    agi.allow_students, agi.allow_employers, agi.status, agi.starts_at, agi.ends_at, agil.is_primary, agil.display_context,
    COALESCE((SELECT SUM(c.amount) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS total_raised,
    COALESCE((SELECT COUNT(DISTINCT c.contributor_id) FROM public.alumni_giving_contributions c WHERE c.giving_item_id = agi.id AND c.status IN ('admin_verified', 'confirmed')), 0) AS verified_contributor_count
  FROM public.alumni_giving_items agi
  JOIN public.alumni_giving_item_links agil ON agil.giving_item_id = agi.id
  WHERE agil.link_type = p_link_type::public.alumni_giving_item_link_type
    AND agil.linked_entity_id = p_linked_entity_id
    AND agi.status IN ('active', 'completed')
    AND agi.tenant_id = public.current_tenant_id()
  ORDER BY agil.is_primary DESC, agi.created_at DESC;
END;
$function$;

-- 3. Alumni giving leaderboard: scope active items to caller tenant.
CREATE OR REPLACE FUNCTION public.get_alumni_giving_leaderboard(p_limit integer DEFAULT 20)
RETURNS TABLE(
  giving_item_id uuid, item_title text, purpose_type public.alumni_giving_item_purpose_type,
  total_raised numeric, goal_amount numeric, currency text, contributor_count bigint,
  rank bigint, pct_complete numeric, days_active integer
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $function$
BEGIN
  PERFORM public.require_feature_flag('alumni_giving_enabled');
  RETURN QUERY
  WITH stats AS (
    SELECT
      i.id AS giving_item_id,
      i.title AS item_title,
      i.purpose_type,
      i.goal_amount,
      i.currency,
      COALESCE(SUM(c.amount) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')), 0) AS total_raised,
      COUNT(DISTINCT c.contributor_id) FILTER (WHERE c.status IN ('confirmed', 'admin_verified')) AS contributor_count,
      GREATEST(0, EXTRACT(day FROM now() - i.created_at)::int) AS days_active
    FROM public.alumni_giving_items i
    LEFT JOIN public.alumni_giving_contributions c ON c.giving_item_id = i.id
    WHERE i.status = 'active'
      AND i.tenant_id = public.current_tenant_id()
    GROUP BY i.id, i.title, i.purpose_type, i.goal_amount, i.currency, i.created_at
  )
  SELECT
    s.giving_item_id, s.item_title, s.purpose_type, s.total_raised, s.goal_amount, s.currency,
    s.contributor_count,
    ROW_NUMBER() OVER (ORDER BY s.total_raised DESC, s.contributor_count DESC) AS rank,
    CASE WHEN s.goal_amount > 0 THEN round((s.total_raised / s.goal_amount) * 100, 2) ELSE NULL END AS pct_complete,
    s.days_active
  FROM stats s
  ORDER BY s.total_raised DESC, s.contributor_count DESC
  LIMIT p_limit;
END;
$function$;

-- 4. Placement drive summary: already staff-only; add tenant scoping.
CREATE OR REPLACE FUNCTION public.get_placement_drive_summary(p_placement_drive_id uuid)
RETURNS TABLE(total_jobs bigint, total_applications bigint, total_shortlisted bigint, total_offers bigint, total_hired bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
    PERFORM public.require_feature_flag('placements_enabled');
    IF NOT public.fc_is_placement_staff() THEN
        RAISE EXCEPTION 'Admin access required';
    END IF;
    RETURN QUERY
    SELECT
        COUNT(DISTINCT j.id)::bigint AS total_jobs,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.id IS NOT NULL)::bigint AS total_applications,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'shortlisted')::bigint AS total_shortlisted,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'offered')::bigint AS total_offers,
        COUNT(DISTINCT ja.id) FILTER (WHERE ja.placement_status = 'hired')::bigint AS total_hired
    FROM public.placement_drives pd
    LEFT JOIN public.jobs j ON j.placement_drive_id = pd.id
    LEFT JOIN public.job_applications ja ON ja.job_id = j.id
    WHERE pd.id = p_placement_drive_id
      AND pd.tenant_id = public.current_tenant_id();
END $function$;

-- 5. Placement outcome summary: staff-only and tenant-scoped.
CREATE OR REPLACE FUNCTION public.get_placement_outcome_summary(
  p_academic_year text DEFAULT NULL::text,
  p_department text DEFAULT NULL::text,
  p_batch text DEFAULT NULL::text
)
RETURNS TABLE(
  total_students integer, placed_students integer, unplaced_students integer,
  placement_rate numeric, total_offers integer, accepted_offers integer,
  pending_offers integer, total_companies_visited integer, average_package numeric,
  highest_package numeric, department_breakdown jsonb, batch_breakdown jsonb
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
BEGIN
  IF NOT public.fc_is_placement_staff() THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  WITH ss AS (
    SELECT
      COUNT(*)::integer AS total_students,
      COUNT(DISTINCT ol.applicant_id)::integer AS placed_students
    FROM public.profiles p
    LEFT JOIN public.offer_letters ol ON p.id = ol.applicant_id
    WHERE p.role IN ('student', 'alumni')
      AND COALESCE(p.is_deleted, false) = false
      AND p.tenant_id = public.current_tenant_id()
      AND (p_department IS NULL OR p.department ILIKE '%' || p_department || '%')
      AND (p_batch IS NULL OR p.batch ILIKE '%' || p_batch || '%')
      AND (ol.id IS NULL OR ol.applicant_id IN (
        SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id()
      ))
  )
  SELECT ss.total_students, ss.placed_students,
    GREATEST(ss.total_students - ss.placed_students, 0),
    CASE WHEN ss.total_students > 0 THEN ROUND(ss.placed_students::numeric / ss.total_students * 100, 2) ELSE 0 END,
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status = 'accepted'),
    (SELECT COUNT(*)::integer FROM public.offer_letters ol
     WHERE ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())
       AND ol.status NOT IN ('accepted', 'rejected', 'declined')),
    (SELECT COUNT(DISTINCT company_id)::integer FROM public.placement_drives
     WHERE company_id IS NOT NULL AND tenant_id = public.current_tenant_id()),
    COALESCE((SELECT AVG(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    COALESCE((SELECT MAX(ctc)::numeric FROM public.offer_letters ol
              WHERE ol.ctc IS NOT NULL
                AND ol.applicant_id IN (SELECT id FROM public.profiles WHERE tenant_id = public.current_tenant_id())), 0),
    '{}'::jsonb, '{}'::jsonb
  FROM ss;
END;
$function$;

COMMIT;
