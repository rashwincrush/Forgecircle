-- ============================================================================
-- ROLLBACK: SEC-001 Patch -- admin_delete_group_post Guard
-- Description: Restore the pre-patch function definition.
--              WARNING: This restores the UNSAFE_SPOOFABLE_GUARD vulnerability.
--              The function will again accept p_admin_id without verifying
--              auth.uid() == p_admin_id, allowing any authenticated user to
--              pass a group admin UUID and delete posts.
--              Only use if the patched function causes workflow breakage.
-- Risk: HIGH -- Restores spoofable admin identity
-- Approval Required: YES -- Human approval required
-- ============================================================================

begin;

-- Restore the original function with the spoofable guard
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
  v_admin_id uuid;
  v_is_admin boolean;
begin
  -- Original vulnerable pattern: coalesce(p_admin_id, auth.uid())
  v_admin_id := coalesce(p_admin_id, auth.uid());

  if v_admin_id is null then
    return jsonb_build_object('success', false, 'error', 'Not authenticated');
  end if;

  -- Get post details
  select * into v_post
  from public.group_posts
  where id = p_post_id;

  if v_post is null then
    return jsonb_build_object('success', false, 'error', 'Post not found');
  end if;

  v_group_id := v_post.group_id;

  -- Original check using potentially spoofed v_admin_id
  select exists (
    select 1 from public.group_memberships
    where group_id = v_group_id
      and user_id = v_admin_id
      and role = 'admin'
      and status = 'approved'
  ) into v_is_admin;

  if not v_is_admin then
    return jsonb_build_object(
      'success', false,
      'error', 'Only group admins can delete posts',
      'code', 'NOT_ADMIN'
    );
  end if;

  -- Soft delete the post (set deleted_at)
  update public.group_posts
  set deleted_at = now(),
      deleted_by = v_admin_id,
      updated_at = now()
  where id = p_post_id;

  -- Log the moderation action
  insert into public.activity_logs (
    user_id,
    action,
    entity_type,
    entity_id,
    metadata
  ) values (
    v_admin_id,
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
