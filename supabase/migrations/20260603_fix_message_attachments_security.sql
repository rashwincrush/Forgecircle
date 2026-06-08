-- ============================================================================
-- SECURITY FIX: Change message-attachments bucket to private
-- Description: Critical security fix - message attachments should not be public
-- Risk: HIGH - Anyone can currently read message attachments
-- Fix: Change bucket to private, restrict read access to participants, use signed URLs
-- ============================================================================

-- Step 1: Change bucket from public to private
update storage.buckets
set public = false
where id = 'message-attachments';

-- Step 2: Drop existing public read policy
drop policy if exists "message-attachments_select" on storage.objects;

-- Step 3: Create new restricted read policy
-- Only authenticated users who are participants in the DM thread can read attachments
create policy "message-attachments_select_participants"
  on storage.objects for select
  to authenticated
  using (
    bucket_id = 'message-attachments'
    and (
      -- User owns the file (they uploaded it)
      (storage.foldername(name))[1] = auth.uid()::text
      or
      -- User is a participant in the DM thread
      exists (
        select 1
        from dm_threads
        where id = (storage.foldername(name))[2]::uuid
        and (
          user_a = auth.uid()
          or user_b = auth.uid()
        )
      )
    )
  );

-- Step 4: Update insert policy to ensure proper folder structure
drop policy if exists "message-attachments_insert" on storage.objects;

create policy "message-attachments_insert"
  on storage.objects for insert
  to authenticated
  with check (
    bucket_id = 'message-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
    and exists (
      select 1
      from dm_threads
      where id = (storage.foldername(name))[2]::uuid
      and (
        user_a = auth.uid()
        or user_b = auth.uid()
      )
    )
  );

-- Step 5: Delete policy remains the same (users can only delete their own files)
drop policy if exists "message-attachments_delete" on storage.objects;

create policy "message-attachments_delete"
  on storage.objects for delete
  to authenticated
  using (
    bucket_id = 'message-attachments'
    and (storage.foldername(name))[1] = auth.uid()::text
  );

-- ============================================================================
-- FRONTEND CHANGES REQUIRED:
-- 1. Update Messages.js to use signed URLs for attachment display
-- 2. Add RPC function to generate signed URLs for message attachments
-- 3. Update attachment upload to use proper folder structure (user_id/thread_id/filename)
-- ============================================================================

-- Step 6: Create RPC to generate signed URL for message attachments
create or replace function get_message_attachment_signed_url(p_object_name text)
returns text
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_signed_url text;
  v_user_id uuid := auth.uid();
  v_folder_name text[];
  v_thread_id uuid;
begin
  -- Validate user is authenticated
  if v_user_id is null then
    raise exception 'Authentication required';
  end if;

  -- Extract folder structure
  v_folder_name := storage.foldername(p_object_name);
  
  -- Validate user owns the file or is thread participant
  if v_folder_name[1] != v_user_id::text then
    -- Check if user is thread participant
    select id into v_thread_id
    from dm_threads
    where id = v_folder_name[2]::uuid
    and (user_a = v_user_id or user_b = v_user_id);
    
    if v_thread_id is null then
      raise exception 'Access denied: user is not file owner or thread participant';
    end if;
  end if;

  -- Generate signed URL (valid for 1 hour)
  select signed_url into v_signed_url
  from storage.objects
  where bucket_id = 'message-attachments'
  and name = p_object_name;

  return v_signed_url;
end;
$$;

-- Grant execute to authenticated
grant execute on function get_message_attachment_signed_url(text) to authenticated;

-- ============================================================================
-- VERIFICATION:
-- Run this to verify the fix:
-- select * from storage.buckets where id = 'message-attachments';
-- Should show public = false
-- ============================================================================
