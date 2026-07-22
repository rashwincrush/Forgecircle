-- CIRCLE-307: Enforce parent-child tenant consistency for groups domain

BEGIN;

-- Trigger function: set group_members.tenant_id from groups.tenant_id
CREATE OR REPLACE FUNCTION public.trg_set_group_members_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.groups WHERE id = NEW.group_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_members_tenant_consistency ON public.group_members;
CREATE TRIGGER trg_group_members_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_members
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_members_tenant();

-- Trigger function: set group_posts.tenant_id from groups.tenant_id
CREATE OR REPLACE FUNCTION public.trg_set_group_posts_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.groups WHERE id = NEW.group_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_posts_tenant_consistency ON public.group_posts;
CREATE TRIGGER trg_group_posts_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_posts
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_posts_tenant();

-- Trigger function: set group_comments.tenant_id from group_posts.tenant_id
CREATE OR REPLACE FUNCTION public.trg_set_group_comments_tenant()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM public.group_posts WHERE id = NEW.post_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_comments_tenant_consistency ON public.group_comments;
CREATE TRIGGER trg_group_comments_tenant_consistency
  BEFORE INSERT OR UPDATE ON public.group_comments
  FOR EACH ROW
  EXECUTE FUNCTION public.trg_set_group_comments_tenant();

COMMIT;
