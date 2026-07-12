-- FC-UI-12R: Allow employer participation in Groups
-- Removes employer-specific blocks from group discovery, membership, and discussion
-- while preserving: no group creation, no group management, no admin controls for employers

-- 1. Update can_read_group: remove employer block
CREATE OR REPLACE FUNCTION public.can_read_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
  RETURNS boolean
  LANGUAGE sql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT ( (SELECT NOT g.is_private FROM public.groups g WHERE g.id = p_group_id)
           OR public.is_member_of_group(p_group_id, p_user_id) );
$function$;

-- 2. Update can_post_group: remove employer CASE branch
CREATE OR REPLACE FUNCTION public.can_post_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
  RETURNS boolean
  LANGUAGE sql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    WHEN EXISTS (
      SELECT 1 FROM public.groups g
      WHERE g.id = p_group_id
        AND COALESCE(g.is_archived,false)=false
        AND COALESCE(g.is_admin_only_posts,false)=true
    ) THEN public.is_group_admin(p_group_id, p_user_id)
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- 3. Update can_comment_group: remove employer CASE branch
CREATE OR REPLACE FUNCTION public.can_comment_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
  RETURNS boolean
  LANGUAGE sql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
AS $function$
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- 4. Update can_view_group: remove employer CASE branch
CREATE OR REPLACE FUNCTION public.can_view_group(p_group_id uuid, p_user_id uuid DEFAULT auth.uid())
  RETURNS boolean
  LANGUAGE sql
  STABLE SECURITY DEFINER
  SET search_path TO 'public', 'pg_temp'
AS $function$
  WITH g AS (SELECT * FROM public.groups WHERE id = p_group_id)
  SELECT CASE
    WHEN public.is_platform_admin(p_user_id) THEN true
    WHEN EXISTS (SELECT 1 FROM g WHERE is_private = false AND COALESCE(is_archived,false)=false AND COALESCE(is_approved,true)=true) THEN true
    ELSE public.is_member_of_group(p_group_id, p_user_id)
  END;
$function$;

-- 5. Update groups_select_public_approved: remove (NOT fc_is_employer()) AND
DROP POLICY IF EXISTS "groups_select_public_approved" ON public.groups;
CREATE POLICY "groups_select_public_approved"
  ON public.groups
  FOR SELECT
  USING (
    (NOT is_user_blocked(auth.uid()))
    AND (NOT app_profile_is_rejected())
    AND fc_is_fully_approved(auth.uid())
    AND (COALESCE(is_approved, false) = true)
    AND (COALESCE(is_archived, false) = false)
    AND (COALESCE(is_rejected, false) = false)
  );

-- 6. Update groups_select_member: remove (NOT fc_is_employer()) AND
DROP POLICY IF EXISTS "groups_select_member" ON public.groups;
CREATE POLICY "groups_select_member"
  ON public.groups
  FOR SELECT
  USING (is_member_of_group(id, auth.uid()));

-- 7. Update gm_insert_self_public: remove (NOT is_employer(auth.uid())) AND
DROP POLICY IF EXISTS "gm_insert_self_public" ON public.group_members;
CREATE POLICY "gm_insert_self_public"
  ON public.group_members
  FOR INSERT
  WITH CHECK (
    user_id = auth.uid()
    AND fc_is_fully_approved(auth.uid())
    AND EXISTS (
      SELECT 1 FROM groups g
      WHERE g.id = group_members.group_id
        AND g.is_private = false
        AND g.is_approved = true
        AND g.is_archived = false
    )
  );

-- 8. Update gm_insert_by_admin: remove (NOT is_employer(user_id)) from check
DROP POLICY IF EXISTS "gm_insert_by_admin" ON public.group_members;
CREATE POLICY "gm_insert_by_admin"
  ON public.group_members
  FOR INSERT
  WITH CHECK (is_group_admin(group_id, auth.uid()));
