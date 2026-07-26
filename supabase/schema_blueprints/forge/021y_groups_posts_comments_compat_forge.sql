-- 021y_groups_posts_comments_compat_forge.sql
-- Align posts, comments, reactions, and reports tables for public -> forge
-- group migration (Batch 4). Adds legacy-compatible columns and creates the
-- missing group_post_reports table.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- group_posts: add legacy-compatible columns
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_posts
  ADD COLUMN IF NOT EXISTS user_id uuid,
  ADD COLUMN IF NOT EXISTS image_url text,
  ADD COLUMN IF NOT EXISTS has_image boolean NOT NULL DEFAULT false,
  ALTER COLUMN title SET DEFAULT '';

ALTER TABLE forge.group_posts
  DROP CONSTRAINT IF EXISTS group_posts_status_check,
  ADD CONSTRAINT group_posts_status_check
    CHECK (status = ANY (ARRAY['published','draft','archived','approved','removed']));

-- Sync user_id <-> author_id so legacy code that writes/reads user_id continues to work
CREATE OR REPLACE FUNCTION forge.trg_group_posts_user_id_sync()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.author_id IS NULL AND NEW.user_id IS NOT NULL THEN
    NEW.author_id := NEW.user_id;
  END IF;
  IF NEW.user_id IS NULL AND NEW.author_id IS NOT NULL THEN
    NEW.user_id := NEW.author_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_posts_user_id_sync ON forge.group_posts;
CREATE TRIGGER trg_group_posts_user_id_sync
  BEFORE INSERT OR UPDATE ON forge.group_posts
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_posts_user_id_sync();

-- Back-fill user_id for any existing rows
UPDATE forge.group_posts SET user_id = author_id WHERE user_id IS NULL AND author_id IS NOT NULL;

-- Add FK for user_id (relaxed; trigger keeps it in sync with author_id)
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.group_posts'::regclass AND conname = 'group_posts_user_id_fkey'
  ) THEN
    ALTER TABLE forge.group_posts
      ADD CONSTRAINT group_posts_user_id_fkey
      FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
  END IF;
END $$;

-- -----------------------------------------------------------------------------
-- group_comments: add edited_at / is_edited flags used by the UI
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_comments
  ADD COLUMN IF NOT EXISTS edited_at timestamptz,
  ADD COLUMN IF NOT EXISTS is_edited boolean NOT NULL DEFAULT false;

CREATE OR REPLACE FUNCTION forge.trg_group_comments_edited()
RETURNS trigger
LANGUAGE plpgsql
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.content IS DISTINCT FROM OLD.content THEN
    NEW.is_edited := true;
    NEW.edited_at := now();
    NEW.updated_at := now();
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_comments_edited ON forge.group_comments;
CREATE TRIGGER trg_group_comments_edited
  BEFORE UPDATE ON forge.group_comments
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_comments_edited();

-- -----------------------------------------------------------------------------
-- group_post_reactions: rename reaction_type -> reaction and allow emoji values
-- -----------------------------------------------------------------------------
DO $$
BEGIN
  IF EXISTS (
    SELECT 1 FROM information_schema.columns
    WHERE table_schema = 'forge' AND table_name = 'group_post_reactions' AND column_name = 'reaction_type'
  ) THEN
    ALTER TABLE forge.group_post_reactions RENAME COLUMN reaction_type TO reaction;
  END IF;
END $$;

ALTER TABLE forge.group_post_reactions
  ALTER COLUMN reaction DROP DEFAULT;

ALTER TABLE forge.group_post_reactions
  DROP CONSTRAINT IF EXISTS group_post_reactions_reaction_type_check;

ALTER TABLE forge.group_post_reactions
  DROP CONSTRAINT IF EXISTS group_post_reactions_reaction_check;

ALTER TABLE forge.group_post_reactions
  ADD CONSTRAINT group_post_reactions_reaction_check
    CHECK (reaction = ANY (ARRAY['👍','🎉','💡','❤️','🤝']));

-- One user can have multiple different reactions on a post
ALTER TABLE forge.group_post_reactions
  DROP CONSTRAINT IF EXISTS group_post_reactions_post_id_user_id_key;

ALTER TABLE forge.group_post_reactions
  DROP CONSTRAINT IF EXISTS group_post_reactions_post_id_user_id_reaction_key;

ALTER TABLE forge.group_post_reactions
  ADD CONSTRAINT group_post_reactions_post_id_user_id_reaction_key
    UNIQUE (post_id, user_id, reaction);

-- -----------------------------------------------------------------------------
-- group_post_reports: missing table needed by moderation UI
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.group_post_reports (
  id          uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id     uuid NOT NULL REFERENCES forge.group_posts(id) ON DELETE CASCADE,
  reporter_id uuid NOT NULL REFERENCES forge.profiles(id) ON DELETE CASCADE,
  reason      text,
  status      text NOT NULL DEFAULT 'open',
  created_at  timestamptz NOT NULL DEFAULT now(),
  updated_at  timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT group_post_reports_status_check
    CHECK (status = ANY (ARRAY['open','resolved','removed','approved','archived']))
);

CREATE INDEX IF NOT EXISTS idx_group_post_reports_post_id
  ON forge.group_post_reports(post_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reports_reporter_id
  ON forge.group_post_reports(reporter_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reports_status
  ON forge.group_post_reports(status);

ALTER TABLE forge.group_post_reports ENABLE ROW LEVEL SECURITY;
ALTER TABLE forge.group_post_reports FORCE ROW LEVEL SECURITY;

-- Insert: reporter must be the current user, fully approved, and not employer
DROP POLICY IF EXISTS group_post_reports_insert ON forge.group_post_reports;
CREATE POLICY group_post_reports_insert ON forge.group_post_reports
  FOR INSERT TO authenticated
  WITH CHECK (
    reporter_id = (SELECT auth.uid())
    AND forge.fc_is_fully_approved((SELECT auth.uid()))
    AND NOT forge.is_employer((SELECT auth.uid()))
  );

-- Select: reporter can see own reports; group admins / platform admins can see all
DROP POLICY IF EXISTS group_post_reports_select ON forge.group_post_reports;
CREATE POLICY group_post_reports_select ON forge.group_post_reports
  FOR SELECT TO authenticated
  USING (
    reporter_id = (SELECT auth.uid())
    OR forge.is_platform_admin((SELECT auth.uid()))
    OR EXISTS (
      SELECT 1 FROM forge.group_posts gp
      WHERE gp.id = group_post_reports.post_id
        AND forge.is_group_admin(gp.group_id, (SELECT auth.uid()))
    )
  );

-- Update: group admins / platform admins only
DROP POLICY IF EXISTS group_post_reports_update ON forge.group_post_reports;
CREATE POLICY group_post_reports_update ON forge.group_post_reports
  FOR UPDATE TO authenticated
  USING (
    forge.is_platform_admin((SELECT auth.uid()))
    OR EXISTS (
      SELECT 1 FROM forge.group_posts gp
      WHERE gp.id = group_post_reports.post_id
        AND forge.is_group_admin(gp.group_id, (SELECT auth.uid()))
    )
  )
  WITH CHECK (
    forge.is_platform_admin((SELECT auth.uid()))
    OR EXISTS (
      SELECT 1 FROM forge.group_posts gp
      WHERE gp.id = group_post_reports.post_id
        AND forge.is_group_admin(gp.group_id, (SELECT auth.uid()))
    )
  );

-- Notify group admins when a new report is created
CREATE OR REPLACE FUNCTION forge.notify_admins_on_group_post_report()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_group_id uuid;
  v_admin_id uuid;
BEGIN
  SELECT group_id INTO v_group_id FROM forge.group_posts WHERE id = NEW.post_id;
  IF v_group_id IS NULL THEN
    RETURN NEW;
  END IF;

  FOR v_admin_id IN
    SELECT user_id FROM forge.group_members
    WHERE group_id = v_group_id
      AND role IN ('admin','moderator')
      AND status = 'active'
  LOOP
    PERFORM forge.create_group_notification(
      v_admin_id,
      'group_post_reported',
      'New post report',
      'A post in your group has been reported.',
      v_group_id,
      '/groups/' || v_group_id::text || '/manage',
      jsonb_build_object('report_id', NEW.id, 'post_id', NEW.post_id)
    );
  END LOOP;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_notify_admins_on_gpr ON forge.group_post_reports;
CREATE TRIGGER trg_notify_admins_on_gpr
  AFTER INSERT ON forge.group_post_reports
  FOR EACH ROW EXECUTE FUNCTION forge.notify_admins_on_group_post_report();

REVOKE ALL ON TABLE forge.group_post_reports FROM PUBLIC, anon;
GRANT SELECT, INSERT, UPDATE ON TABLE forge.group_post_reports TO authenticated;
GRANT ALL ON TABLE forge.group_post_reports TO service_role;

-- -----------------------------------------------------------------------------
-- update_group_rate_limit_settings
-- Merges rate-limit settings into the group's metadata JSONB.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.update_group_rate_limit_settings(
  p_group_id uuid,
  p_settings jsonb DEFAULT '{}'::jsonb
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.can_manage_group(p_group_id, auth.uid()) THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = '42501';
  END IF;

  UPDATE forge.groups
  SET metadata = jsonb_set(
    COALESCE(metadata, '{}'::jsonb),
    '{rate_limit_settings}',
    p_settings
  ),
  updated_at = now()
  WHERE id = p_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.update_group_rate_limit_settings(uuid, jsonb) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.update_group_rate_limit_settings(uuid, jsonb) TO authenticated, service_role;

-- Index the legacy-compatible user_id FK to keep unindexed_fk at 0
CREATE INDEX IF NOT EXISTS idx_group_posts_user_id ON forge.group_posts(user_id);

-- New trigger/helper functions must not be anon-executable (db_health_check gates)
REVOKE ALL ON FUNCTION forge.trg_group_posts_user_id_sync() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.trg_group_posts_user_id_sync() TO authenticated, service_role;

REVOKE ALL ON FUNCTION forge.trg_group_comments_edited() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.trg_group_comments_edited() TO authenticated, service_role;

REVOKE ALL ON FUNCTION forge.notify_admins_on_group_post_report() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.notify_admins_on_group_post_report() TO authenticated, service_role;
