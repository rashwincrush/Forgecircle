-- CIRCLE-308: Add RESTRICTIVE tenant-scope RLS policies to groups domain tables.
-- Existing PERMISSIVE policies remain; RESTRICTIVE policies act as a cross-tenant
-- safety net without increasing permissive-policy counts.

BEGIN;

DROP POLICY IF EXISTS groups_tenant_scope ON public.groups;
CREATE POLICY groups_tenant_scope ON public.groups
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_members_tenant_scope ON public.group_members;
CREATE POLICY group_members_tenant_scope ON public.group_members
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_posts_tenant_scope ON public.group_posts;
CREATE POLICY group_posts_tenant_scope ON public.group_posts
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

DROP POLICY IF EXISTS group_comments_tenant_scope ON public.group_comments;
CREATE POLICY group_comments_tenant_scope ON public.group_comments
  AS RESTRICTIVE FOR ALL TO authenticated
  USING ((tenant_id = public.current_tenant_id()) OR public.is_platform_admin());

COMMIT;
