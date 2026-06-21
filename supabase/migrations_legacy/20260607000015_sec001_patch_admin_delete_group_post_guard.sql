-- ============================================================================
-- SECURITY FIX: SEC-001 Patch -- admin_delete_group_post Guard
-- Description: Fix spoofable p_admin_id parameter. The function previously
--   accepted p_admin_id and used coalesce(p_admin_id, auth.uid()) without
--   verifying auth.uid() == p_admin_id. This allowed any authenticated user
--   to pass a group admin's UUID and delete posts they shouldn't.
-- Risk: HIGH -- Spoofable admin identity allows unauthorized post deletion
-- Approval Required: YES -- Do not apply without human approval
-- ============================================================================

begin;

-- ============================================================================
-- admin_delete_group_post(p_post_id uuid, p_admin_id uuid DEFAULT NULL::uuid)
-- ============================================================================
-- Previous Issue: UNSAFE_SPOOFABLE_GUARD
--   v_admin_id := coalesce(p_admin_id, auth.uid()) -- trusts client input
--   No verification that auth.uid() == p_admin_id
-- Fix:
--   1. auth.uid() must not be null (authenticated)
--   2. If p_admin_id provided, must equal auth.uid() (prevent spoofing)
--   3. Caller must be platform admin OR group admin (using auth.uid())
--   4. Preserve existing soft-delete + audit logging behavior
-- ============================================================================

CREATE OR REPLACE FUNCTION public.admin_delete_group_post(
  p_post_id uuid,
  p_admin_id uuid DEFAULT NULL::uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
declare
  v_post record;
  v_group_id uuid;
  v_is_admin boolean;
  v_is_platform_admin boolean;
begin
  -- GUARD 1: Caller must be authenticated
  if auth.uid() is null then
    return jsonb_build_object('success', false, 'error', 'Not authenticated');
  end if;

  -- GUARD 2: Prevent p_admin_id spoofing
  -- If client sends p_admin_id, it MUST match the authenticated caller.
  -- The function must never trust a client-supplied admin identity.
  if p_admin_id is not null and p_admin_id <> auth.uid() then
    return jsonb_build_object(
      'success', false,
      'error', 'Unauthorized: admin identity mismatch',
      'code', 'IDENTITY_MISMATCH'
    );
  end if;

  -- Get post details
  select * into v_post
  from public.group_posts
  where id = p_post_id;

  if v_post is null then
    return jsonb_build_object('success', false, 'error', 'Post not found');
  end if;

  v_group_id := v_post.group_id;

  -- GUARD 3: Caller must be platform admin OR group admin
  -- Check platform admin first (admin/super_admin in profiles)
  select exists (
    select 1 from public.profiles
    where id = auth.uid()
      and role in ('admin', 'super_admin')
  ) into v_is_platform_admin;

  if v_is_platform_admin then
    v_is_admin := true;
  else
    -- Check group admin using ONLY auth.uid() (never client-supplied p_admin_id)
    select exists (
      select 1 from public.group_memberships
      where group_id = v_group_id
        and user_id = auth.uid()
        and role in ('owner', 'admin')
        and status = 'approved'
    ) into v_is_admin;
  end if;

  if not v_is_admin then
    return jsonb_build_object(
      'success', false,
      'error', 'Only platform admins or group admins can delete posts',
      'code', 'NOT_ADMIN'
    );
  end if;

  -- EXISTING BEHAVIOR: Soft delete the post (set deleted_at)
  update public.group_posts
  set deleted_at = now(),
      deleted_by = auth.uid(),
      updated_at = now()
  where id = p_post_id;

  -- EXISTING BEHAVIOR: Log the moderation action
  insert into public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    metadata
  ) values (
    auth.uid(),
    'admin_deleted_post',
    'group_post',
    p_post_id,
    jsonb_build_object(
      'group_id', v_group_id,
      'original_author_id', v_post.user_id,
      'deleted_at', now(),
      'reason', 'Admin moderation'
    )
  );

  return jsonb_build_object(
    'success', true,
    'message', 'Post deleted by admin',
    'post_id', p_post_id,
    'group_id', v_group_id
  );
exception when others then
  return jsonb_build_object('success', false, 'error', sqlerrm);
end;
$function$;

commit;
