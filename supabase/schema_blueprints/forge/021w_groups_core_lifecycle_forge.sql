-- 021w_groups_core_lifecycle_forge.sql
-- Core group lifecycle RPCs used directly by the frontend groups module.
-- Batch 2 of the public -> forge group migration.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- create_group_and_add_admin
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.create_group_and_add_admin(
  group_name text,
  group_description text,
  group_is_private boolean,
  group_tags text[]
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id  uuid := auth.uid();
  v_role     text;
  v_group_id uuid;
  v_admin    record;
  v_limit    int;
  v_tenant_id uuid;
BEGIN
  PERFORM forge.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_role := forge.app_role_of(v_user_id);

  v_limit := CASE
    WHEN v_role IN ('admin', 'super_admin') THEN 50
    ELSE 5
  END;

  PERFORM forge.increment_group_rate_limit('group_create', v_limit, '1 day');

  IF v_role NOT IN ('alumni', 'admin', 'super_admin') THEN
    RAISE EXCEPTION 'Only alumni or admins can create groups' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.fc_is_fully_approved(v_user_id) OR forge.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Profile is not approved to create groups' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := forge.current_tenant_id();

  INSERT INTO forge.groups (
    tenant_id,
    name,
    description,
    is_private,
    visibility,
    tags,
    created_by,
    is_approved,
    approval_status,
    is_rejected,
    alumni_only,
    metadata
  )
  VALUES (
    v_tenant_id,
    trim(group_name),
    coalesce(trim(group_description), ''),
    coalesce(group_is_private, false),
    CASE WHEN coalesce(group_is_private, false) THEN 'private' ELSE 'tenant' END,
    coalesce(group_tags, ARRAY[]::text[]),
    v_user_id,
    false,
    'pending',
    false,
    false,
    '{}'::jsonb
  )
  RETURNING id INTO v_group_id;

  -- Notify platform / tenant admins that a group is pending approval
  FOR v_admin IN
    SELECT user_id AS id
    FROM forge.platform_memberships
    WHERE platform_role IN ('platform_owner'::forge.platform_role_enum, 'platform_admin'::forge.platform_role_enum)
      AND is_active = true
    UNION
    SELECT user_id AS id
    FROM forge.tenant_memberships
    WHERE tenant_id = v_tenant_id
      AND tenant_role IN ('admin'::forge.tenant_role_enum, 'tenant_admin'::forge.tenant_role_enum, 'institute_owner'::forge.tenant_role_enum)
      AND is_active = true
  LOOP
    PERFORM forge.create_group_notification_once(
      'group',
      v_admin.id,
      v_group_id,
      v_user_id,
      'New group "' || coalesce(trim(group_name), 'this group') || '" is pending approval.',
      'New group pending approval',
      '/admin/groups/' || v_group_id::text,
      300
    );
  END LOOP;

  -- Add creator as admin
  INSERT INTO forge.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (v_group_id, v_user_id, 'admin', 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    role      = EXCLUDED.role,
    status    = EXCLUDED.status,
    joined_at = EXCLUDED.joined_at,
    updated_at = now();

  RETURN v_group_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.create_group_and_add_admin(text, text, boolean, text[]) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.create_group_and_add_admin(text, text, boolean, text[]) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- list_groups_for_current_user
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.list_groups_for_current_user()
RETURNS TABLE(
  id uuid,
  name text,
  description text,
  is_private boolean,
  is_admin_only_posts boolean,
  is_approved boolean,
  approval_status text,
  is_rejected boolean,
  is_archived boolean,
  alumni_only boolean,
  created_by uuid,
  group_avatar_url text,
  tags text[],
  created_at timestamptz,
  updated_at timestamptz,
  is_member boolean,
  is_admin boolean
)
LANGUAGE plpgsql
STABLE
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF forge.get_actor_role(auth.uid()) = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot access groups' USING ERRCODE = '42501';
  END IF;

  RETURN QUERY
  SELECT
    g.id,
    g.name,
    g.description,
    g.is_private,
    g.is_admin_only_posts,
    g.is_approved,
    g.approval_status,
    g.is_rejected,
    g.is_archived,
    g.alumni_only,
    g.created_by,
    g.group_avatar_url,
    g.tags,
    g.created_at,
    g.updated_at,
    (gm.user_id IS NOT NULL)                  AS is_member,
    forge.is_group_admin(g.id, auth.uid())    AS is_admin
  FROM forge.groups g
  LEFT JOIN forge.group_members gm
    ON gm.group_id = g.id
   AND gm.user_id  = auth.uid();
END;
$$;

REVOKE ALL ON FUNCTION forge.list_groups_for_current_user() FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.list_groups_for_current_user() TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- list_groups_for_current_user_paged
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.list_groups_for_current_user_paged(
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE(
  id uuid,
  name text,
  description text,
  is_private boolean,
  is_admin_only_posts boolean,
  is_approved boolean,
  approval_status text,
  is_rejected boolean,
  is_archived boolean,
  alumni_only boolean,
  created_by uuid,
  group_avatar_url text,
  tags text[],
  created_at timestamptz,
  updated_at timestamptz,
  is_member boolean,
  is_admin boolean
)
LANGUAGE sql
STABLE
SET search_path = forge, pg_temp
AS $$
  SELECT
    g.id,
    g.name,
    g.description,
    g.is_private,
    g.is_admin_only_posts,
    g.is_approved,
    g.approval_status,
    g.is_rejected,
    g.is_archived,
    g.alumni_only,
    g.created_by,
    g.group_avatar_url,
    g.tags,
    g.created_at,
    g.updated_at,
    (gm.user_id IS NOT NULL)                  AS is_member,
    forge.is_group_admin(g.id, auth.uid())    AS is_admin
  FROM forge.groups g
  LEFT JOIN forge.group_members gm
    ON gm.group_id = g.id
   AND gm.user_id  = auth.uid()
  ORDER BY g.created_at DESC
  LIMIT GREATEST(p_limit, 1)
  OFFSET GREATEST(p_offset, 0);
$$;

REVOKE ALL ON FUNCTION forge.list_groups_for_current_user_paged(integer, integer) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.list_groups_for_current_user_paged(integer, integer) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- join_group
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.join_group(p_group_id uuid)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role    text;
  v_group   forge.groups%ROWTYPE;
  v_existing_status text;
BEGIN
  PERFORM forge.require_feature_flag('groups_enabled');

  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  PERFORM forge.increment_group_rate_limit('group_join', 5, '1 day');

  v_role := forge.app_role_of(v_user_id);

  IF v_role = 'employer' THEN
    RAISE EXCEPTION 'Employers cannot join groups' USING ERRCODE = '42501';
  END IF;

  IF NOT forge.fc_is_fully_approved(v_user_id) OR forge.app_profile_is_rejected() THEN
    RAISE EXCEPTION 'Your profile must be approved before joining groups' USING ERRCODE = '42501';
  END IF;

  SELECT * INTO v_group FROM forge.groups WHERE id = p_group_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.is_archived THEN
    RAISE EXCEPTION 'Group is archived and cannot be joined' USING ERRCODE = 'P0001';
  END IF;

  IF NOT (v_group.is_approved = true OR v_group.approval_status = 'approved') THEN
    RAISE EXCEPTION 'Group is not approved for joining' USING ERRCODE = 'P0001';
  END IF;

  IF v_group.alumni_only = true AND v_role = 'student' THEN
    RAISE EXCEPTION 'This group is for alumni only' USING ERRCODE = '42501';
  END IF;

  SELECT status INTO v_existing_status
  FROM forge.group_members
  WHERE group_members.group_id = p_group_id
    AND user_id = v_user_id;

  IF FOUND THEN
    IF v_existing_status = 'active' THEN
      RETURN 'active';
    ELSIF v_existing_status = 'pending' THEN
      RETURN 'pending';
    END IF;
  END IF;

  IF v_group.is_private THEN
    INSERT INTO forge.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
    VALUES (p_group_id, v_user_id, 'member', 'pending', now(), now(), now())
    ON CONFLICT (group_id, user_id)
    DO UPDATE SET
      status    = 'pending',
      joined_at = now(),
      updated_at = now();

    RETURN 'pending';
  END IF;

  INSERT INTO forge.group_members (group_id, user_id, role, status, joined_at, created_at, updated_at)
  VALUES (p_group_id, v_user_id, 'member', 'active', now(), now(), now())
  ON CONFLICT (group_id, user_id)
  DO UPDATE SET
    status    = 'active',
    joined_at = EXCLUDED.joined_at,
    updated_at = now();

  RETURN 'active';
END;
$$;

REVOKE ALL ON FUNCTION forge.join_group(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.join_group(uuid) TO authenticated, service_role;

-- -----------------------------------------------------------------------------
-- leave_group
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.leave_group(p_group_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  DELETE FROM forge.group_members
  WHERE group_id = p_group_id
    AND user_id  = v_user_id;
END;
$$;

REVOKE ALL ON FUNCTION forge.leave_group(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.leave_group(uuid) TO authenticated, service_role;
