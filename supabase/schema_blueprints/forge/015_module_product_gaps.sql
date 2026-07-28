-- 015_module_product_gaps.sql
-- Module: missing product-domain tables surfaced by the ModuleWalkerOS frontend scan.
-- These tables mirror the public schema shape with canonical tenant scoping and
-- RLS driven by forge authorization helpers. They are intended as compatibility
-- surfaces while the product migrates toward the canonical forge module layout.

SET search_path = forge, public;

-- ------------------------------------------------------------------------------
-- Default tenant (required for seed inserts below and local dev cutover)
-- ------------------------------------------------------------------------------
INSERT INTO forge.tenants (id, slug, legal_name, display_name, status)
VALUES ('00000000-0000-0000-0000-000000000001'::uuid, 'default', 'Default Tenant', 'Default', 'active')
ON CONFLICT (id) DO NOTHING;

-- ------------------------------------------------------------------------------
-- Table: news_categories
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.news_categories (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id   uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  name        text NOT NULL,
  slug        text NOT NULL,
  description text,
  created_at  timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.news_categories ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='news_categories'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.news_categories', pol_name); END LOOP;
END $$;

CREATE POLICY news_categories_select_authenticated
  ON forge.news_categories FOR SELECT TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.access') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY news_categories_manage_admin
  ON forge.news_categories FOR ALL TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.manage') OR forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'news.manage') OR forge.has_platform_permission('platform.tenants.manage'));

-- ------------------------------------------------------------------------------
-- Table: news
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.news (
  id                  uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id           uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  title               text NOT NULL,
  slug                text NOT NULL,
  content             text NOT NULL,
  excerpt             text,
  category_id         uuid REFERENCES forge.news_categories(id) ON DELETE SET NULL,
  author_id           uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  status              text NOT NULL DEFAULT 'draft',
  featured            boolean DEFAULT false,
  view_count          integer DEFAULT 0,
  published_at        timestamptz,
  expires_at          timestamptz,
  created_at          timestamptz NOT NULL DEFAULT now(),
  updated_at          timestamptz NOT NULL DEFAULT now(),
  group_id            uuid REFERENCES forge.groups(id) ON DELETE SET NULL,
  featured_image_url  text,
  featured_image_path text,
  scheduled_at        timestamptz,
  seo_title           text,
  seo_description     text
);

ALTER TABLE forge.news ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='news'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.news', pol_name); END LOOP;
END $$;

CREATE POLICY news_select_authenticated
  ON forge.news FOR SELECT TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.access') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY news_manage_admin
  ON forge.news FOR ALL TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.manage') OR forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'news.manage') OR forge.has_platform_permission('platform.tenants.manage'));

-- ------------------------------------------------------------------------------
-- Table: news_comments
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.news_comments (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  news_id    uuid NOT NULL REFERENCES forge.news(id) ON DELETE CASCADE,
  user_id    uuid NOT NULL REFERENCES forge.profiles(id) ON DELETE CASCADE,
  content    text NOT NULL,
  parent_id  uuid REFERENCES forge.news_comments(id) ON DELETE CASCADE,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  tenant_id  uuid NOT NULL
);

ALTER TABLE forge.news_comments ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='news_comments'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.news_comments', pol_name); END LOOP;
END $$;

CREATE POLICY news_comments_select_authenticated
  ON forge.news_comments FOR SELECT TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.access') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY news_comments_manage_owner_or_admin
  ON forge.news_comments FOR ALL TO authenticated
  USING (
    user_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'news.moderate')
    OR forge.has_platform_permission('platform.tenants.manage')
  )
  WITH CHECK (
    user_id = auth.uid()
    AND forge.has_tenant_permission(tenant_id, 'news.comment')
  );

-- ------------------------------------------------------------------------------
-- Table: news_views
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.news_views (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  news_id    uuid NOT NULL REFERENCES forge.news(id) ON DELETE CASCADE,
  user_id    uuid REFERENCES forge.profiles(id) ON DELETE CASCADE,
  ip_address text,
  viewed_at  timestamptz NOT NULL DEFAULT now(),
  tenant_id  uuid NOT NULL
);

ALTER TABLE forge.news_views ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='news_views'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.news_views', pol_name); END LOOP;
END $$;

CREATE POLICY news_views_insert_authenticated
  ON forge.news_views FOR INSERT TO authenticated
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'news.access'));

CREATE POLICY news_views_select_admin
  ON forge.news_views FOR SELECT TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'news.manage') OR forge.has_platform_permission('platform.tenants.manage'));

-- ------------------------------------------------------------------------------
-- Table: mentors
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.mentors (
  id                               uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id                        uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  user_id                          uuid REFERENCES forge.profiles(id) ON DELETE CASCADE,
  status                           text DEFAULT 'pending',
  expertise                        text[],
  mentoring_experience_years       integer,
  max_mentees                      integer DEFAULT 5,
  created_at                       timestamptz NOT NULL DEFAULT now(),
  updated_at                       timestamptz NOT NULL DEFAULT now(),
  mentoring_capacity_hours_per_month integer,
  mentoring_preferences            jsonb,
  mentoring_statement              text,
  mentoring_experience_description text,
  visibility_consent               boolean NOT NULL DEFAULT true
);

ALTER TABLE forge.mentors ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='mentors'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.mentors', pol_name); END LOOP;
END $$;

CREATE POLICY mentors_select_authenticated
  ON forge.mentors FOR SELECT TO authenticated
  USING (
    visibility_consent = true
    AND (forge.has_tenant_permission(tenant_id, 'mentorship.access') OR forge.has_platform_permission('platform.tenants.manage'))
  );

CREATE POLICY mentors_manage_owner_or_admin
  ON forge.mentors FOR ALL TO authenticated
  USING (
    user_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'mentorship.manage')
    OR forge.has_platform_permission('platform.tenants.manage')
  )
  WITH CHECK (
    (user_id = auth.uid() AND forge.has_tenant_permission(tenant_id, 'mentorship.request'))
    OR forge.has_tenant_permission(tenant_id, 'mentorship.manage')
    OR forge.has_platform_permission('platform.tenants.manage')
  );

-- ------------------------------------------------------------------------------
-- Table: mentees
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.mentees (
  id                 uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id          uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  user_id            uuid REFERENCES forge.profiles(id) ON DELETE CASCADE,
  status             text DEFAULT 'pending',
  career_goals       text,
  preferred_industry text[],
  created_at         timestamptz NOT NULL DEFAULT now(),
  updated_at         timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.mentees ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='mentees'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.mentees', pol_name); END LOOP;
END $$;

CREATE POLICY mentees_select_authenticated
  ON forge.mentees FOR SELECT TO authenticated
  USING (user_id = auth.uid() OR forge.has_tenant_permission(tenant_id, 'mentorship.manage') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY mentees_manage_owner_or_admin
  ON forge.mentees FOR ALL TO authenticated
  USING (
    user_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'mentorship.manage')
    OR forge.has_platform_permission('platform.tenants.manage')
  )
  WITH CHECK (user_id = auth.uid() OR forge.has_tenant_permission(tenant_id, 'mentorship.manage') OR forge.has_platform_permission('platform.tenants.manage'));

-- ------------------------------------------------------------------------------
-- Table: contact_submissions
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.contact_submissions (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id  uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  name       text NOT NULL,
  email      text NOT NULL,
  role       text,
  subject    text NOT NULL,
  message    text NOT NULL,
  status     text NOT NULL DEFAULT 'new',
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.contact_submissions ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='contact_submissions'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.contact_submissions', pol_name); END LOOP;
END $$;

CREATE POLICY contact_submissions_insert_public
  ON forge.contact_submissions FOR INSERT TO anon, authenticated
  WITH CHECK (true);

CREATE POLICY contact_submissions_select_admin
  ON forge.contact_submissions FOR SELECT TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'tenant.support.manage') OR forge.has_platform_permission('platform.tenants.manage'));

CREATE POLICY contact_submissions_manage_admin
  ON forge.contact_submissions FOR ALL TO authenticated
  USING (forge.has_tenant_permission(tenant_id, 'tenant.support.manage') OR forge.has_platform_permission('platform.tenants.manage'))
  WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.support.manage') OR forge.has_platform_permission('platform.tenants.manage'));

-- ------------------------------------------------------------------------------
-- Table: content_approvals
-- ------------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.content_approvals (
  id              bigint PRIMARY KEY GENERATED ALWAYS AS IDENTITY,
  tenant_id       uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  created_at      timestamptz DEFAULT now(),
  content_type    text NOT NULL,
  content_data    jsonb,
  creator_id      uuid NOT NULL REFERENCES forge.profiles(id) ON DELETE CASCADE,
  reviewer_id     uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  status          text NOT NULL DEFAULT 'pending',
  reviewed_at     timestamptz,
  rejection_reason text
);

ALTER TABLE forge.content_approvals ENABLE ROW LEVEL SECURITY;

DO $$
DECLARE pol_name text;
BEGIN
  FOR pol_name IN SELECT policyname FROM pg_policies WHERE schemaname='forge' AND tablename='content_approvals'
  LOOP EXECUTE format('DROP POLICY IF EXISTS %I ON forge.content_approvals', pol_name); END LOOP;
END $$;

CREATE POLICY content_approvals_select_participants
  ON forge.content_approvals FOR SELECT TO authenticated
  USING (
    creator_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    OR forge.has_platform_permission('platform.tenants.manage')
  );

CREATE POLICY content_approvals_manage_moderator
  ON forge.content_approvals FOR ALL TO authenticated
  USING (
    creator_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    OR forge.has_platform_permission('platform.tenants.manage')
  )
  WITH CHECK (
    creator_id = auth.uid()
    OR forge.has_tenant_permission(tenant_id, 'tenant.content.moderate')
    OR forge.has_platform_permission('platform.tenants.manage')
  );

-- ------------------------------------------------------------------------------
-- Indexes
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_news_tenant_id ON forge.news(tenant_id);
CREATE INDEX IF NOT EXISTS idx_news_status ON forge.news(status);
CREATE INDEX IF NOT EXISTS idx_news_category_id ON forge.news(category_id);
CREATE INDEX IF NOT EXISTS idx_news_author_id ON forge.news(author_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_news_id ON forge.news_comments(news_id);
CREATE INDEX IF NOT EXISTS idx_news_views_news_id ON forge.news_views(news_id);
CREATE INDEX IF NOT EXISTS idx_mentors_user_id ON forge.mentors(user_id);
CREATE INDEX IF NOT EXISTS idx_mentors_status ON forge.mentors(status);
CREATE INDEX IF NOT EXISTS idx_mentees_user_id ON forge.mentees(user_id);
CREATE INDEX IF NOT EXISTS idx_contact_submissions_tenant_id ON forge.contact_submissions(tenant_id);
CREATE INDEX IF NOT EXISTS idx_content_approvals_tenant_id ON forge.content_approvals(tenant_id);
CREATE INDEX IF NOT EXISTS idx_content_approvals_status ON forge.content_approvals(status);

-- ------------------------------------------------------------------------------
-- Seed minimal category for news (avoids empty category FK on insert)
-- ------------------------------------------------------------------------------
INSERT INTO forge.news_categories (tenant_id, name, slug, description)
VALUES ('00000000-0000-0000-0000-000000000001'::uuid, 'General', 'general', 'Default news category')
ON CONFLICT (id) DO NOTHING;

-- ------------------------------------------------------------------------------
-- Seed existing mentor rows from public (only 4 rows in current snapshot)
-- ------------------------------------------------------------------------------
INSERT INTO forge.mentors (
  id, user_id, status, expertise, mentoring_experience_years, max_mentees,
  created_at, updated_at, mentoring_capacity_hours_per_month, mentoring_preferences,
  mentoring_statement, mentoring_experience_description
)
SELECT
  id, user_id, status, expertise, mentoring_experience_years, max_mentees,
  created_at, updated_at, mentoring_capacity_hours_per_month, mentoring_preferences,
  mentoring_statement, mentoring_experience_description
FROM public.mentors
ON CONFLICT (id) DO NOTHING;

-- ------------------------------------------------------------------------------
-- Triggers: propagate news.tenant_id to child tables (replaces invalid generated
-- columns that used subqueries, which Postgres does not permit).
-- ------------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.trg_set_news_child_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.news_id IS NOT NULL THEN
    NEW.tenant_id := (SELECT tenant_id FROM forge.news WHERE id = NEW.news_id);
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_news_comments_set_tenant_id ON forge.news_comments;
CREATE TRIGGER trg_news_comments_set_tenant_id
  BEFORE INSERT OR UPDATE ON forge.news_comments
  FOR EACH ROW
  EXECUTE FUNCTION forge.trg_set_news_child_tenant_id();

DROP TRIGGER IF EXISTS trg_news_views_set_tenant_id ON forge.news_views;
CREATE TRIGGER trg_news_views_set_tenant_id
  BEFORE INSERT OR UPDATE ON forge.news_views
  FOR EACH ROW
  EXECUTE FUNCTION forge.trg_set_news_child_tenant_id();
