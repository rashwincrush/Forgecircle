-- community_events_jobs.sql
-- Final V2 migration for community groups, events, and jobs/placements.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 05 (run after identity, catalog, and alumni directory)
--
-- Rollback note:
--   To undo this file, delete rows from public.groups, public.group_members,
--   public.event_attendees, public.event_rsvps, public.companies, and
--   public.placement_drives whose ids came from live.networking_groups,
--   live.networking_group_members, live.event_attendees, live.event_rsvps,
--   live.companies, and live.placement_drives (or restore the pre-migration snapshot).

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- groups (source: live.networking_groups -> public.groups)
-- Decision: live.networking_groups maps to public.groups. The live table has
-- no updated_at, so updated_at uses the target default. visibility is normalized
-- to the public/tenant/private set used by V2 group policies.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'networking_groups', 'before');

INSERT INTO public.groups (
  id,
  tenant_id,
  name,
  description,
  visibility,
  created_by,
  created_at
)
SELECT
  s.id,
  s.tenant_id,
  COALESCE(s.name, ''),
  s.description,
  CASE
    WHEN s.visibility IN ('public', 'tenant', 'private') THEN s.visibility
    ELSE 'tenant'
  END,
  s.admin_user_ids[1],
  COALESCE(s.created_at, now())
FROM networking_groups s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (
    s.admin_user_ids IS NULL
    OR s.admin_user_ids[1] IS NULL
    OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.admin_user_ids[1])
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  visibility = EXCLUDED.visibility,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'networking_groups',
  s.id::text,
  'missing tenant_id in public.tenants or first admin_user_ids entry in public.profiles',
  to_jsonb(s)
FROM networking_groups s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (
     s.admin_user_ids IS NOT NULL
     AND s.admin_user_ids[1] IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.admin_user_ids[1])
   );

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'groups', 'after');

-- ---------------------------------------------------------------------------
-- group_members (source: live.networking_group_members -> public.group_members)
-- Decision: live.networking_group_members is a membership snapshot, so it maps
-- to public.group_members (the V2 snapshot table). public.group_memberships is
-- the separate membership-request workflow table and is intentionally not
-- backfilled because live has no request-lifecycle data. role is normalized to
-- admin/member defaults.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'networking_group_members', 'before');

INSERT INTO public.group_members (
  id,
  group_id,
  user_id,
  role,
  joined_at,
  updated_at
)
SELECT
  s.id,
  s.group_id,
  s.user_id,
  CASE
    WHEN s.role IN ('admin', 'moderator', 'owner') THEN 'admin'
    WHEN s.role IN ('member', 'user') THEN 'member'
    ELSE COALESCE(s.role, 'member')
  END,
  COALESCE(s.joined_at, now()),
  COALESCE(s.joined_at, now())
FROM networking_group_members s
WHERE s.group_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.groups g WHERE g.id = s.group_id)
  AND s.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
ON CONFLICT (id) DO UPDATE SET
  role = EXCLUDED.role,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'networking_group_members',
  s.id::text,
  'missing group_id in public.groups or user_id in public.profiles',
  to_jsonb(s)
FROM networking_group_members s
WHERE s.group_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.groups g WHERE g.id = s.group_id)
   OR s.user_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id);

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'group_members', 'after');

-- ---------------------------------------------------------------------------
-- event_attendees (source: live.event_attendees -> public.event_attendees)
-- Parent guard: the live source has no events table, so every child row is only
-- migrated when its parent event already exists in public.events. status is
-- normalized to the V2 event_attendees check constraint values.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'event_attendees', 'before');

INSERT INTO public.event_attendees (
  id,
  event_id,
  user_id,
  status,
  attended_at,
  checked_in_by,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.event_id,
  s.user_id,
  CASE
    WHEN s.attendance_status IN ('registered', 'confirmed', 'booked', 'signed_up') THEN 'registered'
    WHEN s.attendance_status IN ('attended', 'checked_in', 'checked in', 'present') THEN 'attended'
    WHEN s.attendance_status IN ('cancelled', 'declined', 'withdrawn') THEN 'cancelled'
    WHEN s.attendance_status IN ('no_show', 'noshow', 'absent') THEN 'no_show'
    ELSE 'registered'
  END,
  s.check_in_time,
  s.attendee_id,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, s.created_at, now())
FROM event_attendees s
WHERE s.event_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.events e WHERE e.id = s.event_id)
  AND s.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
  AND (
    s.attendee_id IS NULL
    OR EXISTS (SELECT 1 FROM public.profiles p2 WHERE p2.id = s.attendee_id)
  )
ON CONFLICT (event_id, user_id) DO UPDATE SET
  status = EXCLUDED.status,
  attended_at = EXCLUDED.attended_at,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'event_attendees',
  s.id::text,
  'missing event_id in public.events, user_id in public.profiles, or checked_in_by (attendee_id) in public.profiles',
  to_jsonb(s)
FROM event_attendees s
WHERE s.event_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = s.event_id)
   OR s.user_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
   OR (
     s.attendee_id IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.profiles p2 WHERE p2.id = s.attendee_id)
   );

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'event_attendees', 'after');

-- ---------------------------------------------------------------------------
-- event_rsvps (source: live.event_rsvps -> public.event_rsvps)
-- Parent guard: the live source has no events table, so child rows are only
-- migrated when the parent event already exists in public.events. status uses
-- the live attendance_status if present; otherwise V2 default 'going'.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'event_rsvps', 'before');

INSERT INTO public.event_rsvps (
  id,
  event_id,
  user_id,
  status,
  created_at
)
SELECT
  s.id,
  s.event_id,
  s.user_id,
  COALESCE(NULLIF(s.attendance_status, ''), 'going'),
  COALESCE(s.created_at, now())
FROM event_rsvps s
WHERE s.event_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.events e WHERE e.id = s.event_id)
  AND s.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
ON CONFLICT (id) DO UPDATE SET
  status = EXCLUDED.status,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'event_rsvps',
  s.id::text,
  'missing event_id in public.events or user_id in public.profiles',
  to_jsonb(s)
FROM event_rsvps s
WHERE s.event_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.events e WHERE e.id = s.event_id)
   OR s.user_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id);

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'event_rsvps', 'after');

-- ---------------------------------------------------------------------------
-- companies (source: live.companies -> public.companies)
-- status is derived from live.verification_status and live.is_deleted using V2
-- text values. is_featured defaults to false because the legacy field has no
-- equivalent in the live snapshot.
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'companies', 'before');

INSERT INTO public.companies (
  id,
  tenant_id,
  name,
  website,
  description,
  logo_url,
  status,
  is_featured,
  created_by,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  COALESCE(s.name, ''),
  s.website,
  COALESCE(s.notes, '')::text,
  s.logo_url,
  CASE
    WHEN s.is_deleted THEN 'archived'
    WHEN s.verification_status = 'verified' THEN 'verified'
    WHEN s.verification_status IN ('pending', 'in_review', 'under_review', 'unverified') THEN 'pending'
    ELSE 'pending'
  END,
  false,
  s.created_by,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, s.created_at, now())
FROM companies s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (
    s.created_by IS NULL
    OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by)
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  status = EXCLUDED.status,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'companies',
  s.id::text,
  'missing tenant_id in public.tenants or created_by in public.profiles',
  to_jsonb(s)
FROM companies s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (
     s.created_by IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by)
   );

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'companies', 'after');

-- ---------------------------------------------------------------------------
-- placement_drives (source: live.placement_drives -> public.placement_drives)
-- title -> name and open_at/close_at -> starts_at/ends_at. status is normalized
-- to the V2 placement_drive_status_enum values (draft, active, closed, archived).
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('05_community_events_jobs.sql', 'live', 'placement_drives', 'before');

INSERT INTO public.placement_drives (
  id,
  tenant_id,
  name,
  description,
  starts_at,
  ends_at,
  status,
  created_by,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  COALESCE(s.title, '')::text,
  s.description,
  s.open_at,
  s.close_at,
  CASE
    WHEN s.status IN ('draft', 'active', 'closed', 'archived') THEN s.status
    WHEN s.status IN ('published', 'open', 'live') THEN 'active'
    WHEN s.status IN ('completed', 'ended', 'done') THEN 'closed'
    ELSE 'draft'
  END,
  s.created_by,
  COALESCE(s.created_at, now()),
  COALESCE(s.updated_at, s.created_at, now())
FROM placement_drives s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (
    s.created_by IS NULL
    OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by)
  )
ON CONFLICT (id) DO UPDATE SET
  name = EXCLUDED.name,
  status = EXCLUDED.status,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '05_community_events_jobs.sql',
  'placement_drives',
  s.id::text,
  'missing tenant_id in public.tenants or created_by in public.profiles',
  to_jsonb(s)
FROM placement_drives s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (
     s.created_by IS NOT NULL
     AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by)
   );

SELECT public.migration_log_count('05_community_events_jobs.sql', 'public', 'placement_drives', 'after');

-- ---------------------------------------------------------------------------
-- Missing parent source note
-- ---------------------------------------------------------------------------
-- The live schema has no events, jobs, or group_posts parent tables. V2 seed
-- rows in public.events and public.jobs are the starting source of truth. All
-- child table inserts above are guarded by EXISTS checks against the relevant
-- public parent tables, and rows that fail those guards are quarantined in
-- public.migration_failed_rows.
