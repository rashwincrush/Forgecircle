-- Migration: Create 3 missing RPCs (CIRCLE-1310)
-- Date: 2026-08-03
-- Issue: CIRCLE-1310 — 3 RPCs missing from live DB
--
-- 1. request_connection(p_recipient uuid) — direct connection request
-- 2. get_outcome_leadership_summary_filtered(p_start_date date, p_end_date date) — date-range filtered admin summary
-- 3. get_job_application_resume_path_for_viewer(p_application_id uuid) — secure resume path access

-- ─── 1. request_connection ───────────────────────────────────────────────────
-- Follows the pattern of request_connection_for_job but takes a direct recipient UUID.
-- Frontend calls: supabase.rpc('request_connection', { p_recipient: recipientId })
-- Returns: TABLE(connection_id uuid, status text)

CREATE OR REPLACE FUNCTION public.request_connection(p_recipient uuid)
RETURNS TABLE(connection_id uuid, status text)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_id uuid;
  v_status text;
  v_tenant uuid := current_tenant_id();
begin
  if auth.uid() is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  if p_recipient is null or p_recipient = auth.uid() then
    raise exception 'Invalid or self connection' using errcode = 'P0001';
  end if;

  -- Verify recipient exists and is in the same tenant
  if not exists (
    select 1 from profiles p
    where p.id = p_recipient
      and p.tenant_id = v_tenant
      and coalesce(p.is_deleted, false) = false
  ) then
    raise exception 'Recipient not found' using errcode = 'P0002';
  end if;

  -- Idempotent insert
  insert into connections as c (requester_id, recipient_id, status, tenant_id)
  values (auth.uid(), p_recipient, 'pending', v_tenant)
  on conflict do nothing
  returning c.id, c.status into v_id, v_status;

  -- If already existed, fetch current state
  if v_id is null then
    select c.id, c.status
    into v_id, v_status
    from connections c
    where c.requester_id = auth.uid()
      and c.recipient_id = p_recipient
      and c.tenant_id = v_tenant
    limit 1;
  end if;

  return query select v_id, v_status;
end;
$function$;

-- ─── 2. get_outcome_leadership_summary_filtered ──────────────────────────────
-- Same as get_outcome_leadership_summary but with date range filter.
-- Frontend calls: supabase.rpc('get_outcome_leadership_summary_filtered', { p_start_date, p_end_date })
-- Returns: json with same structure as get_outcome_leadership_summary

CREATE OR REPLACE FUNCTION public.get_outcome_leadership_summary_filtered(
  p_start_date date,
  p_end_date date
)
RETURNS json
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_total_alumni bigint;
  v_verified_alumni bigint;
  v_active_mentorships bigint;
  v_jobs_posted bigint;
  v_events_published bigint;
  v_verified_donation_total numeric;
  v_donor_count bigint;
  v_mentor_sessions_completed bigint;
  v_result json;
BEGIN
  -- Admin body-check (mirrors get_outcome_leadership_summary pattern)
  IF NOT EXISTS (
    SELECT 1 FROM profiles p
    WHERE p.id = auth.uid()
      AND p.primary_role = ANY (ARRAY['admin'::text, 'platform_admin'::text]::app_role_enum[])
      AND p.approval_status = 'approved'::profile_approval_status
      AND COALESCE(p.is_deleted, false) = false
  ) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- 1. total_alumni: approved, non-deleted alumni (within date range based on created_at)
  SELECT COUNT(*) INTO v_total_alumni
  FROM profiles
  WHERE role = 'alumni'
    AND approval_status = 'approved'
    AND COALESCE(is_deleted, false) = false
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 2. verified_alumni: same as total_alumni for MVP
  v_verified_alumni := v_total_alumni;

  -- 3. active_mentorships: relationships with status='active' (created within range)
  SELECT COUNT(*) INTO v_active_mentorships
  FROM mentorship_relationships
  WHERE status = 'active'
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 4. jobs_posted: active + approved jobs (posted within range)
  SELECT COUNT(*) INTO v_jobs_posted
  FROM jobs
  WHERE status = 'active'
    AND approval_status = 'approved'
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 5. events_published: published + approved events (created within range)
  SELECT COUNT(*) INTO v_events_published
  FROM events
  WHERE status = 'published'
    AND approval_status = 'approved'
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 6. verified_donation_total: SUM(amount) where status IN (admin_verified, confirmed)
  SELECT COALESCE(SUM(amount), 0) INTO v_verified_donation_total
  FROM alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed')
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 7. donor_count: DISTINCT contributors with verified/confirmed contributions
  SELECT COUNT(DISTINCT contributor_id) INTO v_donor_count
  FROM alumni_giving_contributions
  WHERE status IN ('admin_verified', 'confirmed')
    AND created_at >= p_start_date
    AND created_at < (p_end_date + interval '1 day');

  -- 8. mentor_sessions_completed: sessions with status='completed' (within range)
  SELECT COUNT(*) INTO v_mentor_sessions_completed
  FROM mentorship_sessions
  WHERE status = 'completed'
    AND scheduled_at >= p_start_date
    AND scheduled_at < (p_end_date + interval '1 day');

  v_result := json_build_object(
    'total_alumni', v_total_alumni,
    'verified_alumni', v_verified_alumni,
    'active_mentorships', v_active_mentorships,
    'jobs_posted', v_jobs_posted,
    'events_published', v_events_published,
    'verified_donation_total', v_verified_donation_total,
    'donor_count', v_donor_count,
    'mentor_sessions_completed', v_mentor_sessions_completed,
    'start_date', p_start_date,
    'end_date', p_end_date,
    'fetched_at', now()
  );

  RETURN v_result;
END;
$function$;

-- ─── 3. get_job_application_resume_path_for_viewer ───────────────────────────
-- Securely returns the resume path for a viewer who has permission.
-- Uses the same permission logic as can_read_resume().
-- Frontend calls: supabase.rpc('get_job_application_resume_path_for_viewer', { p_application_id })
-- Returns: text (resume_path or resume_url) or NULL if no permission

CREATE OR REPLACE FUNCTION public.get_job_application_resume_path_for_viewer(
  p_application_id uuid
)
RETURNS text
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
declare
  v_resume_path text;
  v_resume_url text;
  v_applicant_id uuid;
  v_job_owner uuid;
  v_viewer_role text;
begin
  if auth.uid() is null then
    raise exception 'unauthorized' using errcode = '42501';
  end if;

  -- Get the application details
  select a.resume_path, a.resume_url, a.applicant_id,
         coalesce(j.posted_by, j.created_by, j.user_id)
    into v_resume_path, v_resume_url, v_applicant_id, v_job_owner
  from job_applications a
  join jobs j on j.id = a.job_id
  where a.id = p_application_id;

  if not found then
    raise exception 'Application not found' using errcode = 'P0002';
  end if;

  -- Get viewer's role from JWT
  v_viewer_role := coalesce(
    nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
    nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
    'alumni'
  );

  -- Check permission: applicant, job owner, or admin
  if auth.uid() = v_applicant_id
     or auth.uid() = v_job_owner
     or v_viewer_role in ('admin', 'super_admin', 'platform_admin')
  then
    -- Prefer resume_path, fall back to resume_url
    return coalesce(v_resume_path, v_resume_url);
  end if;

  -- No permission
  return null;
end;
$function$;

-- ─── Grants ──────────────────────────────────────────────────────────────────
-- PostgREST requires anon EXECUTE for schema cache (per AGENTS.md P22 RCA)
GRANT EXECUTE ON FUNCTION public.request_connection(uuid) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_outcome_leadership_summary_filtered(date, date) TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.get_job_application_resume_path_for_viewer(uuid) TO anon, authenticated;
