-- CIRCLE-303 / CIRCLE-304 / CIRCLE-305 / CIRCLE-306
-- Add tenant_id to group_members, group_posts, group_comments and backfill from parent.

BEGIN;

-- ============================================================================
-- group_members
-- ============================================================================
ALTER TABLE public.group_members
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_members gm
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE gm.group_id = g.id
    AND gm.tenant_id IS DISTINCT FROM g.tenant_id;

ALTER TABLE public.group_members
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_members_tenant_id
  ON public.group_members(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_members_group_id_fkey'
      AND conrelid = 'public.group_members'::regclass
  ) THEN
    ALTER TABLE public.group_members
      ADD CONSTRAINT group_members_group_id_fkey
      FOREIGN KEY (group_id) REFERENCES public.groups(id)
      NOT VALID;
    ALTER TABLE public.group_members
      VALIDATE CONSTRAINT group_members_group_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_members_tenant_id_fkey'
      AND conrelid = 'public.group_members'::regclass
  ) THEN
    ALTER TABLE public.group_members
      ADD CONSTRAINT group_members_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_members
      VALIDATE CONSTRAINT group_members_tenant_id_fkey;
  END IF;
END $$;

-- ============================================================================
-- group_posts
-- ============================================================================
-- Column already exists from earlier work; ensure it's aligned and backfilled.
ALTER TABLE public.group_posts
  ALTER COLUMN tenant_id SET DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_posts p
  SET tenant_id = g.tenant_id
  FROM public.groups g
  WHERE p.group_id = g.id
    AND p.tenant_id IS DISTINCT FROM g.tenant_id;

ALTER TABLE public.group_posts
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_posts_tenant_id
  ON public.group_posts(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_posts_group_id_fkey'
      AND conrelid = 'public.group_posts'::regclass
  ) THEN
    ALTER TABLE public.group_posts
      ADD CONSTRAINT group_posts_group_id_fkey
      FOREIGN KEY (group_id) REFERENCES public.groups(id)
      NOT VALID;
    ALTER TABLE public.group_posts
      VALIDATE CONSTRAINT group_posts_group_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_posts_tenant_id_fkey'
      AND conrelid = 'public.group_posts'::regclass
  ) THEN
    ALTER TABLE public.group_posts
      ADD CONSTRAINT group_posts_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_posts
      VALIDATE CONSTRAINT group_posts_tenant_id_fkey;
  END IF;
END $$;

-- ============================================================================
-- group_comments
-- ============================================================================
ALTER TABLE public.group_comments
  ADD COLUMN IF NOT EXISTS tenant_id uuid DEFAULT '00000000-0000-0000-0000-000000000001'::uuid;

UPDATE public.group_comments c
  SET tenant_id = p.tenant_id
  FROM public.group_posts p
  WHERE c.post_id = p.id
    AND c.tenant_id IS DISTINCT FROM p.tenant_id;

ALTER TABLE public.group_comments
  ALTER COLUMN tenant_id SET NOT NULL;

CREATE INDEX IF NOT EXISTS idx_group_comments_tenant_id
  ON public.group_comments(tenant_id);

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_comments_post_id_fkey'
      AND conrelid = 'public.group_comments'::regclass
  ) THEN
    ALTER TABLE public.group_comments
      ADD CONSTRAINT group_comments_post_id_fkey
      FOREIGN KEY (post_id) REFERENCES public.group_posts(id)
      NOT VALID;
    ALTER TABLE public.group_comments
      VALIDATE CONSTRAINT group_comments_post_id_fkey;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'group_comments_tenant_id_fkey'
      AND conrelid = 'public.group_comments'::regclass
  ) THEN
    ALTER TABLE public.group_comments
      ADD CONSTRAINT group_comments_tenant_id_fkey
      FOREIGN KEY (tenant_id) REFERENCES public.tenants(id)
      NOT VALID;
    ALTER TABLE public.group_comments
      VALIDATE CONSTRAINT group_comments_tenant_id_fkey;
  END IF;
END $$;

COMMIT;
