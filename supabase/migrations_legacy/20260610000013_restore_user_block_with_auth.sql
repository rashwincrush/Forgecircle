-- ============================================================================
-- CRITICAL FIX: Restore user_block function dropped by previous migration
-- Description: Restores user_block function which was incorrectly dropped in 
--              20260603_fix_security_definer_signatures.sql. This function is
--              actively used by the frontend for user safety features.
-- Risk: HIGH - Frontend depends on this function for blocking functionality
-- ============================================================================

begin;

-- ============================================================================
-- RESTORE: user_block function with auth.uid() validation
-- ============================================================================
create or replace function public.user_block(
  p_other_user_id uuid,
  p_reason text default null
)
returns boolean
language plpgsql
security definer
set search_path = public
as $$
declare
  v_user_id uuid := auth.uid();
begin
  -- Auth check - user must be authenticated
  if v_user_id is null then
    raise exception 'Authentication required' using errcode = '42501';
  end if;

  -- Cannot block self
  if p_other_user_id = v_user_id then
    raise exception 'Cannot block yourself' using errcode = '23514';
  end if;

  -- Insert into blocked_users table
  insert into public.blocked_users (blocker_id, blocked_id, reason)
  values (v_user_id, p_other_user_id, p_reason)
  on conflict (blocker_id, blocked_id) do nothing;

  -- End mentorship relationships between these users
  update public.mentorship_relationships
  set status = 'ended',
      ended_at = now(),
      end_reason = 'user_blocked'
  where (mentor_id = v_user_id and mentee_id = p_other_user_id)
     or (mentor_id = p_other_user_id and mentee_id = v_user_id)
    and status = 'active';

  -- Disconnect at connections layer
  delete from public.connections
  where (user_id_1 = v_user_id and user_id_2 = p_other_user_id)
     or (user_id_1 = p_other_user_id and user_id_2 = v_user_id);

  return true;
end;
$$;

-- Grant execute to authenticated role
grant execute on function public.user_block(uuid, text) to authenticated;
revoke all on function public.user_block(uuid, text) from anon;

-- ============================================================================
-- VALIDATION QUERIES
-- ============================================================================
-- Run these to verify the fix:
--
-- 1. Check function exists and has auth check:
-- SELECT proname, prosecdef, prosrc 
-- FROM pg_proc 
-- WHERE proname = 'user_block' 
-- AND prosecdef = true 
-- AND prosrc LIKE '%auth.uid()%';
--
-- 2. Test function call (requires valid JWT):
-- SELECT public.user_block('some-uuid', 'test reason');
-- ============================================================================

commit;
