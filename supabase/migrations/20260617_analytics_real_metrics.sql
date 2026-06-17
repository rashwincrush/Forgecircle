-- ============================================================================
-- P1-3: REAL ANALYTICS METRICS RPCs
-- Replaces fake/hardcoded dashboard metrics with real database queries
-- ============================================================================

BEGIN;

-- 1. Job Success Rate: hired / total applications (last 90 days)
CREATE OR REPLACE FUNCTION public.get_job_success_rate(p_days INTEGER DEFAULT 90)
RETURNS TABLE(total_applications BIGINT, hired_count BIGINT, success_rate NUMERIC)
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT
    COUNT(*)::bigint AS total_applications,
    COUNT(*) FILTER (WHERE status = 'hired')::bigint AS hired_count,
    CASE
      WHEN COUNT(*) = 0 THEN 0::numeric
      ELSE ROUND((COUNT(*) FILTER (WHERE status = 'hired')::numeric / COUNT(*)::numeric) * 100, 1)
    END AS success_rate
  FROM public.job_applications
  WHERE created_at >= now() - (p_days || ' days')::interval;
$$;

-- 2. Avg Time to Fill: avg days from job posted to first hire (last 90 days)
CREATE OR REPLACE FUNCTION public.get_avg_time_to_fill(p_days INTEGER DEFAULT 90)
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(ROUND(AVG(EXTRACT(EPOCH FROM (ja.updated_at - j.created_at)) / 86400)::numeric, 1), 0)
  FROM public.jobs j
  INNER JOIN public.job_applications ja ON ja.job_id = j.id
  WHERE ja.status = 'hired'
    AND j.created_at >= now() - (p_days || ' days')::interval
    AND ja.updated_at >= j.created_at;
$$;

-- 3. Event Satisfaction: avg rating from event feedback
CREATE OR REPLACE FUNCTION public.get_event_satisfaction()
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0)
  FROM public.event_feedback
  WHERE rating IS NOT NULL;
$$;

-- 4. RSVP Rate: RSVP count / total event capacity (for published events)
CREATE OR REPLACE FUNCTION public.get_rsvp_rate()
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(ROUND(
    (COUNT(ea.id)::numeric / NULLIF(SUM(e.max_attendees), 0)) * 100, 1
  ), 0)
  FROM public.events e
  LEFT JOIN public.event_attendees ea ON ea.event_id = e.id
    AND ea.attendance_status IN ('going', 'attended')
  WHERE e.is_published = true;
$$;

-- 5. Mentorship Requests This Month
CREATE OR REPLACE FUNCTION public.get_mentorship_requests_this_month()
RETURNS BIGINT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COUNT(*)::bigint
  FROM public.mentorship_relationships
  WHERE created_at > now() - interval '1 month';
$$;

-- 6. Mentorship Success Rate: completed / total (last 90 days)
CREATE OR REPLACE FUNCTION public.get_mentorship_success_rate(p_days INTEGER DEFAULT 90)
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(ROUND(
    (COUNT(*) FILTER (WHERE status = 'completed')::numeric /
     NULLIF(COUNT(*)::numeric, 0)) * 100, 1
  ), 0)
  FROM public.mentorship_relationships
  WHERE created_at >= now() - (p_days || ' days')::interval;
$$;

-- 7. Avg Session Rating: from mentorship session feedback
CREATE OR REPLACE FUNCTION public.get_avg_session_rating()
RETURNS NUMERIC
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(ROUND(AVG(rating)::numeric, 1), 0)
  FROM public.mentorship_session_feedback
  WHERE rating IS NOT NULL;
$$;

-- 8. Total Attendees KPI (stable count)
CREATE OR REPLACE FUNCTION public.get_total_attendees()
RETURNS BIGINT
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COUNT(*)::bigint
  FROM public.event_attendees
  WHERE attendance_status IN ('going', 'attended');
$$;

COMMIT;
