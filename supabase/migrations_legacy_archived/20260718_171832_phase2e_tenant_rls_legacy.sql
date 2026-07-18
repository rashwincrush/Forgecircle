-- Wave 2E: Legacy/other roots (8 tables)
-- alumni_giving_items, content_approvals, networking_groups, resources,
-- system_analytics, tenant_invitations, group_posts (enhanced), news (standard)

-- ============================================================
-- alumni_giving_items
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='alumni_giving_items' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.alumni_giving_items', r.policyname);
  END LOOP;
END $$;

CREATE POLICY alumni_giving_items_tenant_select ON public.alumni_giving_items
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY alumni_giving_items_tenant_insert ON public.alumni_giving_items
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY alumni_giving_items_tenant_update ON public.alumni_giving_items
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY alumni_giving_items_tenant_delete ON public.alumni_giving_items
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- content_approvals
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='content_approvals' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.content_approvals', r.policyname);
  END LOOP;
END $$;

CREATE POLICY content_approvals_tenant_select ON public.content_approvals
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY content_approvals_tenant_insert ON public.content_approvals
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY content_approvals_tenant_update ON public.content_approvals
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY content_approvals_tenant_delete ON public.content_approvals
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- networking_groups
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='networking_groups' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.networking_groups', r.policyname);
  END LOOP;
END $$;

CREATE POLICY networking_groups_tenant_select ON public.networking_groups
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY networking_groups_tenant_insert ON public.networking_groups
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY networking_groups_tenant_update ON public.networking_groups
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY networking_groups_tenant_delete ON public.networking_groups
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- resources
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='resources' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.resources', r.policyname);
  END LOOP;
END $$;

CREATE POLICY resources_tenant_select ON public.resources
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY resources_tenant_insert ON public.resources
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY resources_tenant_update ON public.resources
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY resources_tenant_delete ON public.resources
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- system_analytics
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='system_analytics' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.system_analytics', r.policyname);
  END LOOP;
END $$;

CREATE POLICY system_analytics_tenant_select ON public.system_analytics
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY system_analytics_tenant_insert ON public.system_analytics
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY system_analytics_tenant_update ON public.system_analytics
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY system_analytics_tenant_delete ON public.system_analytics
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- tenant_invitations
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='tenant_invitations' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.tenant_invitations', r.policyname);
  END LOOP;
END $$;

CREATE POLICY tenant_invitations_tenant_select ON public.tenant_invitations
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY tenant_invitations_tenant_insert ON public.tenant_invitations
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY tenant_invitations_tenant_update ON public.tenant_invitations
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY tenant_invitations_tenant_delete ON public.tenant_invitations
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- group_posts (ENHANCED - has block_rejected_on_* policies)
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='group_posts' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.group_posts', r.policyname);
  END LOOP;
END $$;

CREATE POLICY group_posts_tenant_select ON public.group_posts
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY group_posts_tenant_insert ON public.group_posts
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY group_posts_tenant_update ON public.group_posts
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id()
    AND COALESCE(NOT public.is_user_blocked(auth.uid()), true)
    AND COALESCE(NOT public.app_profile_is_rejected(), true));

CREATE POLICY group_posts_tenant_delete ON public.group_posts
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

-- ============================================================
-- news (STANDARD - no block_* policies found)
-- ============================================================
DO $$
DECLARE r record;
BEGIN
  FOR r IN SELECT policyname FROM pg_policies WHERE schemaname='public' AND tablename='news' LOOP
    EXECUTE format('DROP POLICY IF EXISTS %I ON public.news', r.policyname);
  END LOOP;
END $$;

CREATE POLICY news_tenant_select ON public.news
  FOR SELECT TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());

CREATE POLICY news_tenant_insert ON public.news
  FOR INSERT TO authenticated
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY news_tenant_update ON public.news
  FOR UPDATE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin())
  WITH CHECK (tenant_id = public.current_tenant_id());

CREATE POLICY news_tenant_delete ON public.news
  FOR DELETE TO authenticated
  USING (tenant_id = public.current_tenant_id() OR public.is_platform_admin());
