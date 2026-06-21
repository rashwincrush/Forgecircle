-- ============================================================================
-- SECURITY FIX: Harden search_path on functions with mutable search_path
-- Description: Critical security fix - add SET search_path = public, pg_temp
--              to all functions with mutable search_path
-- Risk: HIGH - SQL injection risk via mutable search_path
-- ============================================================================

-- Function 1: notify_job_rejected
create or replace function notify_job_rejected(
  p_application_id uuid,
  p_job_id uuid,
  p_employer_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_applicant_id uuid;
  v_job_title text;
begin
  -- Get applicant and job details
  select applicant_id into v_applicant_id
  from job_applications
  where id = p_application_id;

  select title into v_job_title
  from jobs
  where id = p_job_id;

  -- Create notification
  insert into notifications (user_id, type, title, message, metadata)
  values (
    v_applicant_id,
    'job_application_rejected',
    'Application Rejected',
    'Your application for ' || v_job_title || ' was not selected',
    jsonb_build_object(
      'job_id', p_job_id,
      'application_id', p_application_id,
      'employer_id', p_employer_id
    )
  );

  return true;
end;
$$;

-- Function 2: notify_admins_new_job
create or replace function notify_admins_new_job(
  p_job_id uuid,
  p_employer_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_job_title text;
begin
  select title into v_job_title
  from jobs
  where id = p_job_id;

  -- Notify all admins
  insert into notifications (user_id, type, title, message, metadata)
  select 
    id,
    'new_job_pending_approval',
    'New Job Pending Approval',
    'New job "' || v_job_title || '" requires approval',
    jsonb_build_object(
      'job_id', p_job_id,
      'employer_id', p_employer_id
    )
  from profiles
  where role in ('admin', 'super_admin')
  and is_deleted = false;

  return true;
end;
$$;

-- Function 3: notify_mentor_request
create or replace function notify_mentor_request(
  p_mentor_id uuid,
  p_mentee_id uuid,
  p_request_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_mentee_name text;
begin
  select full_name into v_mentee_name
  from profiles
  where id = p_mentee_id;

  insert into notifications (user_id, type, title, message, metadata)
  values (
    p_mentor_id,
    'mentorship_request',
    'New Mentorship Request',
    v_mentee_name || ' has requested mentorship',
    jsonb_build_object(
      'request_id', p_request_id,
      'mentee_id', p_mentee_id
    )
  );

  return true;
end;
$$;

-- Function 4: notify_mentee_response
create or replace function notify_mentee_response(
  p_mentee_id uuid,
  p_mentor_id uuid,
  p_request_id uuid,
  p_status text
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_mentor_name text;
  v_status_text text;
begin
  select full_name into v_mentor_name
  from profiles
  where id = p_mentor_id;

  v_status_text := case p_status
    when 'accepted' then 'accepted'
    when 'rejected' then 'declined'
    else 'responded to'
  end;

  insert into notifications (user_id, type, title, message, metadata)
  values (
    p_mentee_id,
    'mentorship_response',
    'Mentorship Response',
    v_mentor_name || ' has ' || v_status_text || ' your mentorship request',
    jsonb_build_object(
      'request_id', p_request_id,
      'mentor_id', p_mentor_id,
      'status', p_status
    )
  );

  return true;
end;
$$;

-- Function 5: notify_admins_new_mentor
create or replace function notify_admins_new_mentor(
  p_mentor_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_mentor_name text;
begin
  select full_name into v_mentor_name
  from profiles
  where id = p_mentor_id;

  insert into notifications (user_id, type, title, message, metadata)
  select 
    id,
    'new_mentor_pending_approval',
    'New Mentor Pending Approval',
    v_mentor_name || ' has applied to become a mentor',
    jsonb_build_object('mentor_id', p_mentor_id)
  from profiles
  where role in ('admin', 'super_admin')
  and is_deleted = false;

  return true;
end;
$$;

-- Function 6: notify_account_approved
create or replace function notify_account_approved(
  p_user_id uuid
)
returns boolean
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  insert into notifications (user_id, type, title, message, metadata)
  values (
    p_user_id,
    'account_approved',
    'Account Approved',
    'Your account has been approved',
    jsonb_build_object('user_id', p_user_id)
  );

  return true;
end;
$$;

-- Function 7: process_email_queue
create or replace function process_email_queue(
  p_batch_size integer default 10
)
returns integer
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_processed_count integer := 0;
  v_email_record email_queue%rowtype;
begin
  -- Process pending emails
  for v_email_record in
    select * from email_queue
    where status = 'pending'
    and scheduled_at <= now()
    order by created_at
    limit p_batch_size
    for update skip locked
  loop
    -- Update status to processing
    update email_queue
    set status = 'processing',
        attempts = attempts + 1,
        last_attempt_at = now()
    where id = v_email_record.id;

    -- Here you would integrate with email provider (SendGrid/SMTP)
    -- For now, mark as sent (mock implementation)
    update email_queue
    set status = 'sent',
        sent_at = now()
    where id = v_email_record.id;

    v_processed_count := v_processed_count + 1;
  end loop;

  return v_processed_count;
end;
$$;

-- Function 8: trg_fn_notify_admins_new_job (trigger function)
create or replace function trg_fn_notify_admins_new_job()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if TG_OP = 'INSERT' then
    perform notify_admins_new_job(NEW.id, NEW.employer_id);
    return NEW;
  end if;
  return NULL;
end;
$$;

-- Function 9: trg_fn_notify_admins_new_event (trigger function)
create or replace function trg_fn_notify_admins_new_event()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if TG_OP = 'INSERT' then
    -- Notify admins of new event
    insert into notifications (user_id, type, title, message, metadata)
    select 
      id,
      'new_event_pending_approval',
      'New Event Pending Approval',
      'New event "' || NEW.title || '" requires approval',
      jsonb_build_object('event_id', NEW.id, 'creator_id', NEW.created_by)
    from profiles
    where role in ('admin', 'super_admin')
    and is_deleted = false;
    return NEW;
  end if;
  return NULL;
end;
$$;

-- Function 10: trg_fn_notify_mentor_new_request (trigger function)
create or replace function trg_fn_notify_mentor_new_request()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  if TG_OP = 'INSERT' then
    perform notify_mentor_request(NEW.mentor_id, NEW.mentee_id, NEW.id);
    return NEW;
  end if;
  return NULL;
end;
$$;

-- Function 11: auto_suppress_hard_bounce
-- Ensure bounce_type exists for the trigger/function below
alter table public.email_logs add column if not exists bounce_type text;

drop trigger if exists trg_hard_bounce_auto_suppress on email_logs;
drop function if exists auto_suppress_hard_bounce();

create function auto_suppress_hard_bounce()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
declare
  v_suppressed_count integer := 0;
begin
  -- Auto-suppress emails that have hard bounced 3+ times
  insert into email_suppression (user_id, email, reason, source)
  select distinct
    eq.recipient_user_id,
    p.email,
    'hard_bounce',
    'auto_suppression'
  from email_logs el
  join email_queue eq on eq.id = el.queue_id
  join profiles p on p.id = eq.recipient_user_id
  where el.status = 'bounced'
  and el.bounce_type = 'hard'
  and not exists (
    select 1 from email_suppression es
    where es.user_id = eq.recipient_user_id
  )
  group by eq.recipient_user_id, p.email
  having count(*) >= 3;

  get diagnostics v_suppressed_count = row_count;

  return null;
end;
$$;

-- Recreate trigger
create trigger trg_hard_bounce_auto_suppress
after insert on email_logs
for each row
when (NEW.status = 'bounced' and NEW.bounce_type = 'hard')
execute function auto_suppress_hard_bounce();

-- Function 12: guard_job_approval_fields
drop function if exists guard_job_approval_fields();

create function guard_job_approval_fields()
returns trigger
language plpgsql
security definer
set search_path = public, pg_temp
as $$
begin
  -- Prevent non-admins from modifying approval fields
  if TG_OP = 'UPDATE' then
    if (
      OLD.is_approved is distinct from NEW.is_approved or
      OLD.approved_by is distinct from NEW.approved_by or
      OLD.approved_at is distinct from NEW.approved_at or
      OLD.rejection_reason is distinct from NEW.rejection_reason
    ) then
      if not exists (
        select 1 from profiles
        where id = auth.uid()
        and role in ('admin', 'super_admin')
      ) then
        raise exception 'Only admins can modify approval fields';
      end if;
    end if;
    return NEW;
  end if;
  return NULL;
end;
$$;

-- ============================================================================
-- VERIFICATION:
-- Run this to verify all functions have hardened search_path:
-- select proname, prosecdef, prosrc from pg_proc 
-- where proname in (
--   'notify_job_rejected', 'notify_admins_new_job', 'notify_mentor_request',
--   'notify_mentee_response', 'notify_admins_new_mentor', 'notify_account_approved',
--   'process_email_queue', 'trg_fn_notify_admins_new_job', 'trg_fn_notify_admins_new_event',
--   'trg_fn_notify_mentor_new_request', 'auto_suppress_hard_bounce', 'guard_job_approval_fields'
-- )
-- and prosrc not like '%set search_path = public, pg_temp%';
-- Should return 0 rows
-- ============================================================================
