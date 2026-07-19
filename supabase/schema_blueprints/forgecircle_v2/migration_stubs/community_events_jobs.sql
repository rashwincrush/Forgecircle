-- community_events_jobs.sql
-- Generated: 2026-07-19T10:36:43.485265+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: groups
-- Source: networking_groups (live)  ->  Target: groups (V2)
--
-- Notes:
--   groups.updated_at omitted; uses target default or NULL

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
  s.name,
  s.description,
  COALESCE(s.visibility, 'tenant')::text,
  s.admin_user_ids[1],
  s.created_at
FROM networking_groups s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, visibility=EXCLUDED.visibility, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.networking_groups' AS source, COUNT(*) AS source_rows FROM live.networking_groups;
SELECT 'v2.groups' AS target, COUNT(*) AS target_rows FROM public.groups;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: group_members
-- Source: networking_group_members (live)  ->  Target: group_members (V2)
--
-- Notes:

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
  COALESCE(s.role, 'member')::text,
  COALESCE(s.joined_at, now()),
  COALESCE(s.joined_at, now())
FROM networking_group_members s
ON CONFLICT (id) DO UPDATE SET role=EXCLUDED.role, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.networking_group_members' AS source, COUNT(*) AS source_rows FROM live.networking_group_members;
SELECT 'v2.group_members' AS target, COUNT(*) AS target_rows FROM public.group_members;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: event_attendees
-- Source: event_attendees (live)  ->  Target: event_attendees (V2)
--
-- Notes:
--   event_attendees.status omitted; uses target default or NULL
--   event_attendees depends on events table being populated first; currently events has no source.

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
  COALESCE(s.attendance_status, 'registered')::text,
  s.check_in_time,
  s.attendee_id,
  s.created_at,
  COALESCE(s.updated_at, s.created_at, now())
FROM event_attendees s
ON CONFLICT (event_id, user_id) DO UPDATE SET status=EXCLUDED.status, attended_at=EXCLUDED.attended_at, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.event_attendees' AS source, COUNT(*) AS source_rows FROM live.event_attendees;
SELECT 'v2.event_attendees' AS target, COUNT(*) AS target_rows FROM public.event_attendees;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: event_rsvps
-- Source: event_rsvps (live)  ->  Target: event_rsvps (V2)
--
-- Notes:
--   event_rsvps.status omitted; uses target default or NULL
--   event_rsvps.updated_at omitted; uses target default or NULL
--   event_rsvps depends on events table being populated first; currently events has no source.

INSERT INTO public.event_rsvps (
  id,
  event_id,
  user_id,
  created_at
)
SELECT
  s.id,
  s.event_id,
  s.user_id,
  s.created_at
FROM event_rsvps s
ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.event_rsvps' AS source, COUNT(*) AS source_rows FROM live.event_rsvps;
SELECT 'v2.event_rsvps' AS target, COUNT(*) AS target_rows FROM public.event_rsvps;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: companies
-- Source: companies (live)  ->  Target: companies (V2)
--
-- Notes:
--   companies.status mapping from verification_status/is_deleted is a heuristic.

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
  s.name,
  s.website,
  COALESCE(s.notes, '')::text,
  s.logo_url,
  CASE WHEN s.is_deleted THEN 'archived'::text WHEN s.verification_status = 'verified' THEN 'verified'::text ELSE 'pending'::text END,
  false,
  s.created_by,
  s.created_at,
  s.updated_at
FROM companies s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, status=EXCLUDED.status, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.companies' AS source, COUNT(*) AS source_rows FROM live.companies;
SELECT 'v2.companies' AS target, COUNT(*) AS target_rows FROM public.companies;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: placement_drives
-- Source: placement_drives (live)  ->  Target: placement_drives (V2)
--
-- Notes:
--   placement_drives mapping uses title->name and open_at/close_at->starts_at/ends_at. company_id and academic_year/season are dropped; consider metadata or V2 extension.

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
  s.title::text,
  s.description,
  s.open_at,
  s.close_at,
  COALESCE(s.status, 'draft')::text,
  s.created_by,
  s.created_at,
  s.updated_at
FROM placement_drives s
ON CONFLICT (id) DO UPDATE SET name=EXCLUDED.name, status=EXCLUDED.status, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.placement_drives' AS source, COUNT(*) AS source_rows FROM live.placement_drives;
SELECT 'v2.placement_drives' AS target, COUNT(*) AS target_rows FROM public.placement_drives;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
