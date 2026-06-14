-- Migration: Group Moderator Role + 30-Day Archive Auto-Delete
-- Date: 2026-06-15
-- Purpose: Add moderator role support, archive TTL tracking, and automated cleanup

-- ── 1. Extend group_members.role to accept moderator ──
ALTER TABLE public.group_members
  DROP CONSTRAINT IF EXISTS group_members_role_check;

ALTER TABLE public.group_members
  ADD CONSTRAINT group_members_role_check
  CHECK (role = ANY (ARRAY['admin'::text, 'moderator'::text, 'member'::text]));

-- ── 2. Add archive tracking columns to groups ──
ALTER TABLE public.groups
  ADD COLUMN IF NOT EXISTS archived_at timestamptz,
  ADD COLUMN IF NOT EXISTS archive_ttl_days int DEFAULT 30 NOT NULL,
  ADD COLUMN IF NOT EXISTS unarchived_at timestamptz;

-- Backfill archived_at for existing archived groups
UPDATE public.groups
  SET archived_at = updated_at
  WHERE is_archived = true AND archived_at IS NULL;

-- ── 3. Update archive_group() to stamp archived_at and handle TTL carryover ──
CREATE OR REPLACE FUNCTION public.archive_group(
  p_group_id uuid,
  p_archived boolean DEFAULT true
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_user_id   uuid := auth.uid();
  v_role_text text;
  v_is_platform_admin boolean := false;
  v_is_group_admin    boolean := false;
  v_ttl_remaining int;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  SELECT role::text INTO v_role_text
  FROM public.profiles WHERE id = v_user_id;

  IF v_role_text IN ('admin', 'super_admin') THEN
    v_is_platform_admin := true;
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id  = v_user_id
      AND gm.role     = 'admin'
      AND (gm.status = 'active' OR gm.status IS NULL)
  ) INTO v_is_group_admin;

  IF NOT (v_is_platform_admin OR v_is_group_admin) THEN
    RAISE EXCEPTION 'Only site admins or group admins can archive/unarchive a group'
      USING ERRCODE = 'P0001';
  END IF;

  IF p_archived THEN
    -- Archiving: set timestamp; preserve any remaining TTL from prior archive
    SELECT COALESCE(archive_ttl_days, 30) INTO v_ttl_remaining
    FROM public.groups WHERE id = p_group_id;

    UPDATE public.groups
    SET is_archived       = true,
        archived_at       = now(),
        archive_ttl_days  = v_ttl_remaining,
        unarchived_at     = null,
        updated_at        = now()
    WHERE id = p_group_id;
  ELSE
    -- Unarchiving: clear archived_at, keep remaining TTL for re-archive
    SELECT GREATEST(0, archive_ttl_days - GREATEST(0, EXTRACT(DAY FROM (now() - archived_at)))::int)
    INTO v_ttl_remaining
    FROM public.groups
    WHERE id = p_group_id;

    UPDATE public.groups
    SET is_archived       = false,
        archived_at       = null,
        archive_ttl_days  = v_ttl_remaining,
        unarchived_at     = now(),
        updated_at        = now()
    WHERE id = p_group_id;
  END IF;

  BEGIN
    PERFORM log_group_action(
      p_group_id,
      CASE WHEN p_archived THEN 'group_archived' ELSE 'group_unarchived' END,
      jsonb_build_object('actor_id', v_user_id, 'ttl_remaining', v_ttl_remaining)
    );
  EXCEPTION WHEN undefined_function THEN NULL;
  END;
END;
$$;

-- ── 4. Update set_member_role() to accept moderator and guard last-admin ──
CREATE OR REPLACE FUNCTION public.set_member_role(
  p_group_id uuid,
  p_user_id  uuid,
  p_role     text
) RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_caller_id   uuid := auth.uid();
  v_is_admin    boolean;
  v_old_role    text;
  v_group_name  text;
  v_admin_count bigint;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  v_is_admin := is_group_admin(p_group_id, v_caller_id)
                OR is_platform_admin(v_caller_id);

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Not authorized to change member roles' USING ERRCODE = '42501';
  END IF;

  -- Only allow 'admin', 'moderator', or 'member'
  IF p_role NOT IN ('admin','moderator','member') THEN
    RAISE EXCEPTION 'Invalid group role: %', p_role USING ERRCODE = 'P0001';
  END IF;

  SELECT role INTO v_old_role
  FROM public.group_members
  WHERE group_id = p_group_id AND user_id = p_user_id;

  IF NOT FOUND THEN
    RAISE EXCEPTION 'Target user is not a member of this group' USING ERRCODE = 'P0001';
  END IF;

  -- Last-admin guard: prevent demoting the last admin
  IF v_old_role = 'admin' AND p_role <> 'admin' THEN
    SELECT COUNT(*) INTO v_admin_count
    FROM public.group_members
    WHERE group_id = p_group_id
      AND role = 'admin'
      AND (status = 'active' OR status IS NULL);

    IF v_admin_count <= 1 THEN
      RAISE EXCEPTION 'Cannot demote the last admin. Promote another member first.'
        USING ERRCODE = 'P0001';
    END IF;
  END IF;

  UPDATE public.group_members
  SET role = p_role
  WHERE group_id = p_group_id AND user_id = p_user_id;

  -- Notify on promotion to admin
  IF v_old_role <> 'admin' AND p_role = 'admin' THEN
    SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;
    PERFORM public.create_group_notification_once(
      'group', p_user_id, p_group_id, v_caller_id,
      'You have been promoted to group admin for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Promoted to group admin',
      '/groups/' || p_group_id::text || '/manage',
      300
    );
  END IF;

  -- Notify on promotion to moderator
  IF v_old_role <> 'moderator' AND p_role = 'moderator' THEN
    SELECT name INTO v_group_name FROM public.groups WHERE id = p_group_id;
    PERFORM public.create_group_notification_once(
      'group', p_user_id, p_group_id, v_caller_id,
      'You have been appointed as moderator for "' || COALESCE(v_group_name, 'this group') || '" .',
      'Appointed moderator',
      '/groups/' || p_group_id::text,
      300
    );
  END IF;
END;
$$;

-- ── 5. Create function to delete expired archived groups ──
CREATE OR REPLACE FUNCTION public.delete_expired_archived_groups()
RETURNS TABLE(deleted_group_id uuid, group_name text, days_archived int)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_cutoff timestamptz := now() - interval '30 days';
BEGIN
  RETURN QUERY
  WITH candidates AS (
    SELECT g.id, g.name, g.archived_at, g.archive_ttl_days
    FROM public.groups g
    WHERE g.is_archived = true
      AND g.archived_at IS NOT NULL
      AND g.archived_at < (now() - (g.archive_ttl_days || ' days')::interval)
  ),
  deleted AS (
    DELETE FROM public.groups
    WHERE id IN (SELECT id FROM candidates)
    RETURNING id, name
  )
  SELECT d.id, d.name, EXTRACT(DAY FROM (now() - c.archived_at))::int
  FROM deleted d
  JOIN candidates c ON c.id = d.id;
END;
$$;

-- ── 6. Daily cleanup cron job ──
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_extension WHERE extname = 'pg_cron') THEN
    PERFORM cron.schedule(
      'delete-expired-archived-groups-daily',
      '0 2 * * *',
      $$SELECT * FROM public.delete_expired_archived_groups()$$
    );
  END IF;
EXCEPTION WHEN OTHERS THEN
  RAISE NOTICE 'Could not schedule cron job: %', SQLERRM;
END $$;

-- ── 7. RLS helper: is_group_moderator ──
CREATE OR REPLACE FUNCTION public.is_group_moderator(p_group_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.group_members gm
    WHERE gm.group_id = p_group_id
      AND gm.user_id  = p_user_id
      AND gm.role     = 'moderator'
      AND (gm.status = 'active' OR gm.status IS NULL)
  );
$$;

-- ── 8. Update can_manage_group to include moderators for limited actions ──
CREATE OR REPLACE FUNCTION public.can_manage_group(p_group_id uuid, p_user_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
  SELECT is_platform_admin(p_user_id)
      OR is_group_admin(p_group_id, p_user_id)
      OR is_group_moderator(p_group_id, p_user_id);
$$;

-- ── 9. Update is_group_admin to remain strict (admins only) ──
-- (Already defined; leave unchanged — moderators are NOT admins)

-- ── 10. Update group_posts DELETE policy to allow moderators ──
DROP POLICY IF EXISTS gp_delete_admin ON public.group_posts;
CREATE POLICY gp_delete_admin ON public.group_posts
  FOR DELETE TO authenticated
  USING (
    is_group_admin(group_id, auth.uid())
    OR is_group_moderator(group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  );

-- ── 11. Update group_posts UPDATE policy for moderators (edit any post) ──
DROP POLICY IF EXISTS gp_update_admin ON public.group_posts;
CREATE POLICY gp_update_admin ON public.group_posts
  FOR UPDATE TO authenticated
  USING (
    is_group_admin(group_id, auth.uid())
    OR is_group_moderator(group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  )
  WITH CHECK (
    is_group_admin(group_id, auth.uid())
    OR is_group_moderator(group_id, auth.uid())
    OR is_platform_admin(auth.uid())
  );

-- ── 12. Update group_comments DELETE policy for moderators ──
DROP POLICY IF EXISTS gc_delete_admin ON public.group_comments;
CREATE POLICY gc_delete_admin ON public.group_comments
  FOR DELETE TO authenticated
  USING (
    is_group_admin(post_id::uuid, auth.uid())
    OR is_group_moderator(post_id::uuid, auth.uid())
    OR is_platform_admin(auth.uid())
  );

-- ── 13. Add RLS + RPC for reporting posts ──
-- Report table already exists (group_post_reports); add RLS
ALTER TABLE public.group_post_reports FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS gpr_insert_self ON public.group_post_reports;
CREATE POLICY gpr_insert_self ON public.group_post_reports
  FOR INSERT TO authenticated
  WITH CHECK (
    reporter_id = auth.uid()
    AND NOT is_employer(auth.uid())
    AND fc_is_fully_approved(auth.uid())
  );

DROP POLICY IF EXISTS gpr_select_own ON public.group_post_reports;
CREATE POLICY gpr_select_own ON public.group_post_reports
  FOR SELECT TO authenticated
  USING (reporter_id = auth.uid() OR is_platform_admin(auth.uid()));

-- ── 14. Create RPC for reporting with rate limit ──
CREATE OR REPLACE FUNCTION public.report_group_post(
  p_post_id uuid,
  p_reason  text
) RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_report_id uuid;
BEGIN
  PERFORM public.increment_group_rate_limit('report_post', 10, '1 day');

  INSERT INTO public.group_post_reports (post_id, reporter_id, reason, status)
  VALUES (p_post_id, auth.uid(), p_reason, 'open')
  RETURNING id INTO v_report_id;

  RETURN v_report_id;
END;
$$;

-- ── 15. Create group_post_reactions table for persisted emoji reactions ──
CREATE TABLE IF NOT EXISTS public.group_post_reactions (
  id         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  post_id    uuid NOT NULL REFERENCES public.group_posts(id) ON DELETE CASCADE,
  user_id    uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  reaction   text NOT NULL CHECK (reaction IN ('👍','🎉','💡','❤️','🤝')),
  created_at timestamptz DEFAULT now(),
  UNIQUE (post_id, user_id, reaction)
);

ALTER TABLE public.group_post_reactions FORCE ROW LEVEL SECURITY;

CREATE POLICY gprx_insert_self ON public.group_post_reactions
  FOR INSERT TO authenticated
  WITH CHECK (user_id = auth.uid() AND NOT is_employer(auth.uid()));

CREATE POLICY gprx_delete_self ON public.group_post_reactions
  FOR DELETE TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY gprx_select_visible ON public.group_post_reactions
  FOR SELECT TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.group_posts gp
      WHERE gp.id = post_id
        AND can_read_group(gp.group_id, auth.uid())
    )
  );

CREATE INDEX IF NOT EXISTS idx_group_post_reactions_post ON public.group_post_reactions(post_id);
CREATE INDEX IF NOT EXISTS idx_group_post_reactions_user ON public.group_post_reactions(user_id);

-- ── 16. Add trigger to auto-remove reactions when user leaves group ──
CREATE OR REPLACE FUNCTION public.remove_user_group_reactions()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
BEGIN
  DELETE FROM public.group_post_reactions
  WHERE user_id = OLD.user_id
    AND post_id IN (
      SELECT id FROM public.group_posts WHERE group_id = OLD.group_id
    );
  RETURN OLD;
END;
$$;

DROP TRIGGER IF EXISTS trg_remove_reactions_on_leave ON public.group_members;
CREATE TRIGGER trg_remove_reactions_on_leave
  AFTER DELETE ON public.group_members
  FOR EACH ROW
  EXECUTE FUNCTION public.remove_user_group_reactions();
