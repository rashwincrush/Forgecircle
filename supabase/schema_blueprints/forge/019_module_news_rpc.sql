-- 019_module_news_rpc.sql
-- Canonical news module RPCs for the forge schema.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- Helper: resolve the tenant to query and enforce news management permission.
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.resolve_news_tenant(p_tenant_id uuid)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := COALESCE(p_tenant_id, (
    SELECT default_tenant_id FROM forge.profiles WHERE id = v_user_id
  ));

  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No active tenant context' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.has_tenant_permission(v_tenant_id, 'news.manage')
     AND NOT forge.has_platform_permission('platform.tenants.manage') THEN
    RAISE EXCEPTION 'Admin access required' USING ERRCODE = '42501';
  END IF;

  RETURN v_tenant_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.resolve_news_tenant(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.resolve_news_tenant(uuid) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- publish_scheduled_news
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.publish_scheduled_news(p_tenant_id uuid DEFAULT NULL)
RETURNS integer
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
  v_count integer := 0;
BEGIN
  v_tenant_id := forge.resolve_news_tenant(p_tenant_id);

  UPDATE forge.news
  SET status = 'published',
      published_at = COALESCE(published_at, now()),
      scheduled_at = NULL
  WHERE tenant_id = v_tenant_id
    AND status = 'draft'
    AND scheduled_at IS NOT NULL
    AND scheduled_at <= now();

  GET DIAGNOSTICS v_count = ROW_COUNT;
  RETURN v_count;
END;
$$;

REVOKE ALL ON FUNCTION forge.publish_scheduled_news(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.publish_scheduled_news(uuid) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- get_news_admin_stats
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_news_admin_stats(p_tenant_id uuid DEFAULT NULL)
RETURNS TABLE(status text, count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := forge.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END AS status,
    COUNT(*)::bigint AS count
  FROM forge.news n
  WHERE n.tenant_id = v_tenant_id
  GROUP BY
    CASE
      WHEN n.status = 'draft' AND n.scheduled_at IS NOT NULL THEN 'scheduled'
      ELSE n.status
    END;
END;
$$;

REVOKE ALL ON FUNCTION forge.get_news_admin_stats(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_news_admin_stats(uuid) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- get_news_category_stats
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_news_category_stats(p_tenant_id uuid DEFAULT NULL)
RETURNS TABLE(category_name text, article_count bigint, total_views bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := forge.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    COALESCE(nc.name, 'Uncategorized') AS category_name,
    COUNT(n.id)::bigint AS article_count,
    COALESCE(SUM(n.view_count), 0)::bigint AS total_views
  FROM forge.news n
  LEFT JOIN forge.news_categories nc ON nc.id = n.category_id
  WHERE n.tenant_id = v_tenant_id
    AND n.status = 'published'
  GROUP BY nc.name
  ORDER BY article_count DESC;
END;
$$;

REVOKE ALL ON FUNCTION forge.get_news_category_stats(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_news_category_stats(uuid) TO authenticated, service_role;

-- ------------------------------------------------------------------------------
-- get_news_views_over_time
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_news_views_over_time(p_tenant_id uuid DEFAULT NULL, p_days integer DEFAULT 30)
RETURNS TABLE(view_date date, view_count bigint)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  v_tenant_id := forge.resolve_news_tenant(p_tenant_id);

  RETURN QUERY
  SELECT
    DATE(nv.viewed_at) AS view_date,
    COUNT(*)::bigint AS view_count
  FROM forge.news_views nv
  WHERE nv.tenant_id = v_tenant_id
    AND nv.viewed_at >= (now() - (p_days || ' days')::interval)
  GROUP BY DATE(nv.viewed_at)
  ORDER BY view_date;
END;
$$;

REVOKE ALL ON FUNCTION forge.get_news_views_over_time(uuid, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_news_views_over_time(uuid, integer) TO authenticated, service_role;
