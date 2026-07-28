-- Priority module RPC surface: directory, notifications, news, and admin dashboard.
-- These functions are called directly from active frontend routes/components and were
-- missing from the canonical public schema after the local Phase D cutover.

-- ============================================================================
-- Directory
-- ============================================================================

-- Returns directory-visible profiles for the user's current default tenant.
-- Supports server-side search, pagination, and sort by name/graduation_year/company.
-- Each row includes a total_count for client-side pagination.
CREATE OR REPLACE FUNCTION public.get_directory_profiles_secure(
    p_search text DEFAULT NULL,
    p_limit int DEFAULT 100,
    p_offset int DEFAULT 0,
    p_sort_field text DEFAULT 'name',
    p_sort_dir text DEFAULT 'asc'
) RETURNS TABLE (
    id uuid,
    full_name text,
    avatar_url text,
    degree_program text,
    graduation_year int,
    current_job_title text,
    company_name text,
    location_city text,
    location_country text,
    role text,
    is_mentor boolean,
    mentor_status text,
    is_available_for_mentorship boolean,
    achievements jsonb,
    total_count bigint
)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
    v_limit int := COALESCE(p_limit, 100);
    v_offset int := COALESCE(p_offset, 0);
BEGIN
    IF v_tenant_id IS NULL THEN
        RETURN;
    END IF;

    RETURN QUERY
    SELECT
        p.id,
        p.full_name,
        p.avatar_url,
        p.degree_program,
        p.graduation_year,
        p.current_job_title,
        p.company_name,
        CASE
            WHEN NULLIF(trim(p.location), '') IS NULL THEN NULL
            ELSE trim(split_part(trim(p.location), ',', 1))
        END AS location_city,
        CASE
            WHEN NULLIF(trim(p.location), '') IS NULL THEN NULL
            WHEN position(',' IN trim(p.location)) = 0 THEN NULL
            ELSE trim(substring(trim(p.location) FROM position(',' IN trim(p.location)) + 1))
        END AS location_country,
        tm.tenant_role::text AS role,
        COALESCE(p.is_mentor, false) AS is_mentor,
        p.mentor_status,
        p.is_available_for_mentorship,
        COALESCE(
            (SELECT jsonb_agg(a.title ORDER BY a.year DESC NULLS LAST)
             FROM public.achievements a
             WHERE a.profile_id = p.id),
            '[]'::jsonb
        ) AS achievements,
        COUNT(*) OVER () AS total_count
    FROM public.profiles p
    JOIN public.tenant_memberships tm
        ON tm.user_id = p.id
        AND tm.tenant_id = v_tenant_id
        AND tm.is_active = true
    WHERE p.tenant_id = v_tenant_id
      AND p.is_active = true
      AND p.show_in_directory = true
      AND COALESCE(p.profile_visibility, 'all_alumni') NOT IN ('private', 'hidden')
      AND (
          NULLIF(p_search, '') IS NULL
          OR p.full_name ILIKE '%' || p_search || '%'
          OR p.company_name ILIKE '%' || p_search || '%'
          OR p.current_job_title ILIKE '%' || p_search || '%'
          OR p.degree_program ILIKE '%' || p_search || '%'
          OR p.location ILIKE '%' || p_search || '%'
      )
    ORDER BY
        CASE WHEN p_sort_field = 'graduation_year' AND p_sort_dir = 'desc' THEN p.graduation_year END DESC NULLS LAST,
        CASE WHEN p_sort_field = 'graduation_year' AND p_sort_dir <> 'desc' THEN p.graduation_year END ASC NULLS LAST,
        CASE WHEN p_sort_field = 'company' AND p_sort_dir = 'desc' THEN p.company_name END DESC NULLS LAST,
        CASE WHEN p_sort_field = 'company' AND p_sort_dir <> 'desc' THEN p.company_name END ASC NULLS LAST,
        CASE WHEN COALESCE(p_sort_field, 'name') NOT IN ('graduation_year', 'company') AND p_sort_dir = 'desc' THEN p.full_name END DESC NULLS LAST,
        CASE WHEN COALESCE(p_sort_field, 'name') NOT IN ('graduation_year', 'company') AND p_sort_dir <> 'desc' THEN p.full_name END ASC NULLS LAST
    LIMIT v_limit OFFSET v_offset;
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_profiles_secure(text, int, int, text, text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, int, int, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_secure(text, int, int, text, text) TO service_role;


CREATE OR REPLACE FUNCTION public.get_directory_profiles(
    p_limit int DEFAULT 100,
    p_offset int DEFAULT 0
) RETURNS TABLE (
    id uuid,
    full_name text,
    avatar_url text,
    degree_program text,
    graduation_year int,
    current_job_title text,
    company_name text,
    location_city text,
    location_country text,
    role text,
    is_mentor boolean,
    mentor_status text,
    is_available_for_mentorship boolean,
    achievements jsonb,
    total_count bigint
)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
    RETURN QUERY
    SELECT * FROM public.get_directory_profiles_secure(NULL, p_limit, p_offset, 'name', 'asc');
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_profiles(int, int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles(int, int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles(int, int) TO service_role;


CREATE OR REPLACE FUNCTION public.get_directory_profiles_search(
    p_search text,
    p_limit int DEFAULT 100,
    p_offset int DEFAULT 0
) RETURNS TABLE (
    id uuid,
    full_name text,
    avatar_url text,
    degree_program text,
    graduation_year int,
    current_job_title text,
    company_name text,
    location_city text,
    location_country text,
    role text,
    is_mentor boolean,
    mentor_status text,
    is_available_for_mentorship boolean,
    achievements jsonb,
    total_count bigint
)
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
    RETURN QUERY
    SELECT * FROM public.get_directory_profiles_secure(p_search, p_limit, p_offset, 'name', 'asc');
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_profiles_search(text, int, int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_search(text, int, int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_profiles_search(text, int, int) TO service_role;


-- Role counts for the directory filter panel.
CREATE OR REPLACE FUNCTION public.get_role_counts_for_user() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
BEGIN
    RETURN COALESCE(
        (SELECT jsonb_object_agg(role, cnt)
         FROM (
             SELECT r.role, COALESCE(c.cnt, 0) AS cnt
             FROM (VALUES ('alumni'), ('student'), ('employer')) AS r(role)
             LEFT JOIN (
                 SELECT tm.tenant_role::text AS role, count(*) AS cnt
                 FROM public.tenant_memberships tm
                 WHERE tm.tenant_id = v_tenant_id
                   AND tm.is_active = true
                 GROUP BY tm.tenant_role
             ) c ON c.role = r.role
         ) t),
        '{}'::jsonb
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_role_counts_for_user() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_role_counts_for_user() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_role_counts_for_user() TO service_role;


CREATE OR REPLACE FUNCTION public.get_directory_role_counts() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
    RETURN public.get_role_counts_for_user();
END;
$$;

REVOKE ALL ON FUNCTION public.get_directory_role_counts() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_directory_role_counts() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_directory_role_counts() TO service_role;


-- Admin version with pending/approved breakdown.
CREATE OR REPLACE FUNCTION public.get_all_profiles_count_by_role_admin() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
BEGIN
    RETURN COALESCE(
        (SELECT jsonb_object_agg(role, jsonb_build_object('total', total, 'approved', approved, 'pending', pending))
         FROM (
             SELECT
                 tm.tenant_role::text AS role,
                 count(*) AS total,
                 count(*) FILTER (WHERE p.approval_status = 'approved') AS approved,
                 count(*) FILTER (WHERE p.approval_status = 'pending') AS pending
             FROM public.tenant_memberships tm
             JOIN public.profiles p ON p.id = tm.user_id AND p.tenant_id = tm.tenant_id
             WHERE tm.tenant_id = v_tenant_id
               AND tm.is_active = true
               AND p.is_active = true
             GROUP BY tm.tenant_role
         ) t),
        '{}'::jsonb
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_all_profiles_count_by_role_admin() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_all_profiles_count_by_role_admin() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_all_profiles_count_by_role_admin() TO service_role;


-- ============================================================================
-- Notifications
-- ============================================================================

-- Legacy fallback used by NotificationBell.js (deprecated). The canonical
-- notification RPCs (get_notifications_paginated, mark_notification_read,
-- mark_notification_unread, mark_all_notifications_read,
-- get_unread_notification_count, get_admin_unread_count) are already present
-- in the baseline schema.
CREATE OR REPLACE FUNCTION public.get_unread_notifications_count_by_type(type_filter text DEFAULT '') RETURNS bigint
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
    SELECT count(*)
    FROM public.notifications
    WHERE user_id = auth.uid()
      AND tenant_id = public.current_tenant_id()
      AND is_read = false
      AND status = 'sent'
      AND (type_filter = '' OR notification_type = type_filter);
$$;

REVOKE ALL ON FUNCTION public.get_unread_notifications_count_by_type(text) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_unread_notifications_count_by_type(text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_unread_notifications_count_by_type(text) TO service_role;


-- ============================================================================
-- News / dashboard
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_popular_news(
    p_limit int DEFAULT 10,
    p_days int DEFAULT 30
) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
    SELECT COALESCE(
        jsonb_agg(
            jsonb_build_object(
                'id', id,
                'title', title,
                'slug', slug,
                'excerpt', excerpt,
                'view_count', view_count,
                'views', view_count,
                'published_at', published_at
            ) ORDER BY view_count DESC NULLS LAST, published_at DESC NULLS LAST
        ),
        '[]'::jsonb
    )
    FROM public.news
    WHERE tenant_id = public.current_tenant_id()
      AND status = 'published'
      AND published_at > now() - (COALESCE(p_days, 30) || ' days')::interval
    LIMIT COALESCE(p_limit, 10);
$$;

REVOKE ALL ON FUNCTION public.get_popular_news(int, int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_popular_news(int, int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_popular_news(int, int) TO service_role;


-- Recent activity is intentionally a minimal safe default. The full union across
-- events, jobs, applications, connections, and mentorship is future work.
CREATE OR REPLACE FUNCTION public.get_recent_activity(p_limit int DEFAULT 10) RETURNS jsonb
    LANGUAGE sql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
    SELECT '[]'::jsonb;
$$;

REVOKE ALL ON FUNCTION public.get_recent_activity(int) FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_recent_activity(int) TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_recent_activity(int) TO service_role;


CREATE OR REPLACE FUNCTION public.get_admin_dashboard_metrics() RETURNS jsonb
    LANGUAGE plpgsql STABLE SECURITY DEFINER
    SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
    v_tenant_id uuid := public.current_tenant_id();
    v_is_admin boolean;
BEGIN
    -- Limit to tenant admins / platform admins
    SELECT EXISTS (
        SELECT 1
        FROM public.tenant_memberships tm
        WHERE tm.user_id = auth.uid()
          AND tm.tenant_id = v_tenant_id
          AND tm.is_active = true
          AND tm.tenant_role::text IN ('admin', 'tenant_admin')
    ) OR EXISTS (
        SELECT 1
        FROM public.platform_memberships pm
        WHERE pm.user_id = auth.uid()
          AND pm.is_active = true
          AND pm.platform_role::text IN ('platform_admin', 'platform_owner')
    ) INTO v_is_admin;

    IF NOT v_is_admin THEN
        RETURN '{}'::jsonb;
    END IF;

    RETURN jsonb_build_object(
        'active_users', (SELECT count(*) FROM public.profiles WHERE tenant_id = v_tenant_id AND is_active = true),
        'jobs_posted', (SELECT count(*) FROM public.jobs WHERE tenant_id = v_tenant_id),
        'applications_30d', (SELECT count(*) FROM public.job_applications WHERE tenant_id = v_tenant_id AND created_at > now() - interval '30 days'),
        'events_published', (SELECT count(*) FROM public.events WHERE tenant_id = v_tenant_id AND status = 'published'),
        'groups_public', (SELECT count(*) FROM public.groups WHERE tenant_id = v_tenant_id AND is_private = false),
        'mentorships_active', (SELECT count(*) FROM public.mentorship_requests WHERE tenant_id = v_tenant_id AND status = 'accepted'),
        'user_approvals_pending', (SELECT count(*) FROM public.profiles WHERE tenant_id = v_tenant_id AND is_active = true AND approval_status = 'pending')
    );
END;
$$;

REVOKE ALL ON FUNCTION public.get_admin_dashboard_metrics() FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO authenticated;
GRANT EXECUTE ON FUNCTION public.get_admin_dashboard_metrics() TO service_role;
