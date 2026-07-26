-- 015b_fix_news_children.sql
-- Fix for generated-column limitation in 015_module_product_gaps.sql.
-- news_comments and news_views need tenant_id populated from their parent news row.

SET search_path = forge, public;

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
  tenant_id  uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid
);

CREATE OR REPLACE FUNCTION forge.set_news_child_tenant_id()
RETURNS trigger AS $$
BEGIN
  NEW.tenant_id := (SELECT tenant_id FROM forge.news WHERE id = NEW.news_id);
  RETURN NEW;
END;
$$ LANGUAGE plpgsql SECURITY DEFINER;

DROP TRIGGER IF EXISTS trg_news_comments_tenant_id ON forge.news_comments;
CREATE TRIGGER trg_news_comments_tenant_id
  BEFORE INSERT OR UPDATE ON forge.news_comments
  FOR EACH ROW EXECUTE FUNCTION forge.set_news_child_tenant_id();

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
  tenant_id  uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid
);

DROP TRIGGER IF EXISTS trg_news_views_tenant_id ON forge.news_views;
CREATE TRIGGER trg_news_views_tenant_id
  BEFORE INSERT OR UPDATE ON forge.news_views
  FOR EACH ROW EXECUTE FUNCTION forge.set_news_child_tenant_id();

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
-- Indexes
-- ------------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_news_comments_news_id ON forge.news_comments(news_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_tenant_id ON forge.news_comments(tenant_id);
CREATE INDEX IF NOT EXISTS idx_news_views_news_id ON forge.news_views(news_id);
CREATE INDEX IF NOT EXISTS idx_news_views_tenant_id ON forge.news_views(tenant_id);
