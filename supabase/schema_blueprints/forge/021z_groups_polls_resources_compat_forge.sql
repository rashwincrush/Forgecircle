-- 021z_groups_polls_resources_compat_forge.sql
-- Align polls, options, votes, and resources tables for public -> forge
-- group migration (Batch 5). Adds legacy-compatible columns, sync triggers,
-- missing RPCs, and fixes resource write policy to authorize the uploader.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- group_polls: add legacy-compatible columns and sync triggers
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_polls
  ADD COLUMN IF NOT EXISTS created_by uuid,
  ADD COLUMN IF NOT EXISTS is_closed boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS is_multiple_choice boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS closes_at timestamptz;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.group_polls'::regclass AND conname = 'group_polls_created_by_fkey'
  ) THEN
    ALTER TABLE forge.group_polls
      ADD CONSTRAINT group_polls_created_by_fkey
      FOREIGN KEY (created_by) REFERENCES forge.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_group_polls_created_by ON forge.group_polls(created_by);

CREATE OR REPLACE FUNCTION forge.trg_group_polls_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- author_id <-> created_by
  IF NEW.author_id IS NULL AND NEW.created_by IS NOT NULL THEN
    NEW.author_id := NEW.created_by;
  END IF;
  IF NEW.created_by IS NULL AND NEW.author_id IS NOT NULL THEN
    NEW.created_by := NEW.author_id;
  END IF;

  -- ends_at <-> closes_at
  IF NEW.closes_at IS NULL AND NEW.ends_at IS NOT NULL THEN
    NEW.closes_at := NEW.ends_at;
  END IF;
  IF NEW.ends_at IS NULL AND NEW.closes_at IS NOT NULL THEN
    NEW.ends_at := NEW.closes_at;
  END IF;

  -- is_closed <-> status
  IF NEW.is_closed = true AND NEW.status = 'active' THEN
    NEW.status := 'closed';
  END IF;
  IF NEW.status = 'closed' THEN
    NEW.is_closed := true;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_polls_compat_sync ON forge.group_polls;
CREATE TRIGGER trg_group_polls_compat_sync
  BEFORE INSERT OR UPDATE ON forge.group_polls
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_polls_compat_sync();

-- Back-fill canonical author_id from created_by and end dates
UPDATE forge.group_polls
SET author_id = COALESCE(author_id, created_by),
    ends_at = COALESCE(ends_at, closes_at),
    closes_at = COALESCE(closes_at, ends_at),
    is_closed = (status = 'closed')
WHERE created_by IS NOT NULL OR closes_at IS NOT NULL;

-- -----------------------------------------------------------------------------
-- group_poll_options: add legacy position column and keep sort_order in sync
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_poll_options
  ADD COLUMN IF NOT EXISTS position integer NOT NULL DEFAULT 0;

CREATE INDEX IF NOT EXISTS idx_group_poll_options_position ON forge.group_poll_options(position);

CREATE OR REPLACE FUNCTION forge.trg_group_poll_options_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- If only position was supplied by legacy code, mirror it to sort_order.
  -- Otherwise mirror sort_order to position (modern UI path).
  IF NEW.sort_order = 0 AND NEW.position <> 0 THEN
    NEW.sort_order := NEW.position;
  END IF;
  NEW.position := NEW.sort_order;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_poll_options_compat_sync ON forge.group_poll_options;
CREATE TRIGGER trg_group_poll_options_compat_sync
  BEFORE INSERT OR UPDATE ON forge.group_poll_options
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_poll_options_compat_sync();

-- -----------------------------------------------------------------------------
-- group_poll_votes: add legacy poll_id and voter_id columns
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_poll_votes
  ADD COLUMN IF NOT EXISTS poll_id uuid,
  ADD COLUMN IF NOT EXISTS voter_id uuid;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.group_poll_votes'::regclass AND conname = 'group_poll_votes_poll_id_fkey'
  ) THEN
    ALTER TABLE forge.group_poll_votes
      ADD CONSTRAINT group_poll_votes_poll_id_fkey
      FOREIGN KEY (poll_id) REFERENCES forge.group_polls(id) ON DELETE CASCADE;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.group_poll_votes'::regclass AND conname = 'group_poll_votes_voter_id_fkey'
  ) THEN
    ALTER TABLE forge.group_poll_votes
      ADD CONSTRAINT group_poll_votes_voter_id_fkey
      FOREIGN KEY (voter_id) REFERENCES forge.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_group_poll_votes_poll_id ON forge.group_poll_votes(poll_id);
CREATE INDEX IF NOT EXISTS idx_group_poll_votes_voter_id ON forge.group_poll_votes(voter_id);

CREATE OR REPLACE FUNCTION forge.trg_group_poll_votes_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- user_id <-> voter_id
  IF NEW.user_id IS NULL AND NEW.voter_id IS NOT NULL THEN
    NEW.user_id := NEW.voter_id;
  END IF;
  IF NEW.voter_id IS NULL AND NEW.user_id IS NOT NULL THEN
    NEW.voter_id := NEW.user_id;
  END IF;

  -- Derive poll_id from option_id
  IF NEW.poll_id IS NULL AND NEW.option_id IS NOT NULL THEN
    SELECT poll_id INTO NEW.poll_id
    FROM forge.group_poll_options
    WHERE id = NEW.option_id;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_poll_votes_compat_sync ON forge.group_poll_votes;
CREATE TRIGGER trg_group_poll_votes_compat_sync
  BEFORE INSERT OR UPDATE ON forge.group_poll_votes
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_poll_votes_compat_sync();

-- -----------------------------------------------------------------------------
-- group_resources: add legacy-compatible columns and sync triggers
-- -----------------------------------------------------------------------------
ALTER TABLE forge.group_resources
  ADD COLUMN IF NOT EXISTS uploaded_by uuid,
  ADD COLUMN IF NOT EXISTS resource_type text NOT NULL DEFAULT 'link',
  ADD COLUMN IF NOT EXISTS url text,
  ADD COLUMN IF NOT EXISTS storage_path text,
  ADD COLUMN IF NOT EXISTS storage_bucket text NOT NULL DEFAULT 'group-resources',
  ADD COLUMN IF NOT EXISTS file_size integer,
  ADD COLUMN IF NOT EXISTS mime_type text,
  ADD COLUMN IF NOT EXISTS is_pinned boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS pin_order integer NOT NULL DEFAULT 0,
  ADD COLUMN IF NOT EXISTS download_count integer NOT NULL DEFAULT 0;

ALTER TABLE forge.group_resources
  DROP CONSTRAINT IF EXISTS group_resources_resource_type_check,
  ADD CONSTRAINT group_resources_resource_type_check
    CHECK (resource_type = ANY(ARRAY['link','document','image','video','other']));

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.group_resources'::regclass AND conname = 'group_resources_uploaded_by_fkey'
  ) THEN
    ALTER TABLE forge.group_resources
      ADD CONSTRAINT group_resources_uploaded_by_fkey
      FOREIGN KEY (uploaded_by) REFERENCES forge.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_group_resources_uploaded_by ON forge.group_resources(uploaded_by);

CREATE OR REPLACE FUNCTION forge.trg_group_resources_compat_sync()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  -- created_by <-> uploaded_by
  IF NEW.created_by IS NULL AND NEW.uploaded_by IS NOT NULL THEN
    NEW.created_by := NEW.uploaded_by;
  END IF;
  IF NEW.uploaded_by IS NULL AND NEW.created_by IS NOT NULL THEN
    NEW.uploaded_by := NEW.created_by;
  END IF;

  -- resource_url <-> url
  IF NEW.resource_url IS NULL AND NEW.url IS NOT NULL THEN
    NEW.resource_url := NEW.url;
  END IF;
  IF NEW.url IS NULL AND NEW.resource_url IS NOT NULL THEN
    NEW.url := NEW.resource_url;
  END IF;

  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_resources_compat_sync ON forge.group_resources;
CREATE TRIGGER trg_group_resources_compat_sync
  BEFORE INSERT OR UPDATE ON forge.group_resources
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_resources_compat_sync();

-- Back-fill legacy-compatible columns for any existing rows
UPDATE forge.group_resources
SET uploaded_by = COALESCE(uploaded_by, created_by),
    url = COALESCE(url, resource_url),
    resource_url = COALESCE(resource_url, url)
WHERE created_by IS NOT NULL OR resource_url IS NOT NULL;

-- Fix resource write policy: authorize the uploader, not the group creator
DROP POLICY IF EXISTS group_resources_write ON forge.group_resources;
CREATE POLICY group_resources_write ON forge.group_resources FOR ALL TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_resources.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        group_resources.created_by = (SELECT auth.uid())
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_resources.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        group_resources.created_by = (SELECT auth.uid())
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

-- -----------------------------------------------------------------------------
-- group_resources helper RPC: increment download count
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.increment_resource_download_count(p_resource_id uuid)
RETURNS integer
LANGUAGE sql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  UPDATE forge.group_resources
  SET download_count = COALESCE(download_count, 0) + 1
  WHERE id = p_resource_id
  RETURNING download_count;
$$;

-- -----------------------------------------------------------------------------
-- Revoke public/anon execute on all new functions and helper RPCs
-- -----------------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION forge.increment_resource_download_count(uuid) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_group_polls_compat_sync() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_group_poll_options_compat_sync() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_group_poll_votes_compat_sync() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_group_resources_compat_sync() FROM anon, PUBLIC;

GRANT EXECUTE ON FUNCTION forge.increment_resource_download_count(uuid) TO authenticated, service_role;
