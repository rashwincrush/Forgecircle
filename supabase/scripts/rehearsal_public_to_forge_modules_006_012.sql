-- =============================================================================
-- ForgeCircle Data Migration Rehearsal — public → forge (modules 006-012)
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Isolated-environment rehearsal only. Do NOT run against production.
--
-- Scope:
--   006 mentorship       — mentorships, mentorship_requests, relationships
--   007 messaging        — conversations, conversation_participants,
--                          dm_threads, dm_participants
--   008 notifications    — notifications
--   009 imports          — no public data in this rehearsal
--   010 global catalogs  — degree_programs (placeholder degree)
--   011 audit/support    — no public data in this rehearsal
--
-- Prerequisites:
--   forge schema (006-012) and core identity migration must already be applied.
-- =============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 007 MESSAGING
-- ---------------------------------------------------------------------------

-- conversations: public has participant_1/2 but forge uses title/type/created_by.
-- Defaults are supplied; created_by falls back to participant_1 when valid.
INSERT INTO forge.conversations (
  id, tenant_id, type, title, description, is_public, created_by, created_at, updated_at
)
SELECT
  p.id,
  p.tenant_id,
  'group',
  'Conversation ' || LEFT(p.id::text, 8),
  NULL,
  false,
  CASE WHEN p.participant_1 IN (SELECT id FROM forge.profiles) THEN p.participant_1 END,
  p.created_at,
  p.updated_at
FROM public.conversations p
WHERE p.tenant_id IN (SELECT id FROM forge.tenants)
ON CONFLICT (id) DO NOTHING;

INSERT INTO forge.conversation_participants (
  id, conversation_id, user_id, last_read_at, is_muted, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  cp.conversation_id,
  cp.user_id,
  NULL,
  false,
  cp.joined_at,
  cp.joined_at
FROM public.conversation_participants cp
WHERE cp.conversation_id IN (SELECT id FROM forge.conversations)
  AND cp.user_id IN (SELECT id FROM forge.profiles)
ON CONFLICT (conversation_id, user_id) DO NOTHING;

INSERT INTO forge.dm_threads (
  id, tenant_id, created_by, created_at, updated_at
)
SELECT
  dt.id,
  dt.tenant_id,
  CASE WHEN dt.user_a IN (SELECT id FROM forge.profiles) THEN dt.user_a END,
  dt.created_at,
  dt.created_at
FROM public.dm_threads dt
WHERE dt.tenant_id IN (SELECT id FROM forge.tenants)
ON CONFLICT (id) DO NOTHING;

INSERT INTO forge.dm_participants (
  id, dm_thread_id, user_id, created_at
)
SELECT
  gen_random_uuid(),
  dp.thread_id,
  dp.user_id,
  dp.joined_at
FROM public.dm_participants dp
WHERE dp.thread_id IN (SELECT id FROM forge.dm_threads)
  AND dp.user_id IN (SELECT id FROM forge.profiles)
ON CONFLICT (dm_thread_id, user_id) DO NOTHING;

-- messages, conversation_members, dm_messages are empty in this rehearsal.


-- ---------------------------------------------------------------------------
-- 008 NOTIFICATIONS
-- ---------------------------------------------------------------------------

INSERT INTO forge.notifications (
  id, tenant_id, user_id, channel, notification_type, title, body,
  payload, status, is_read, read_at, created_at, updated_at
)
SELECT
  n.id,
  n.tenant_id,
  n.recipient_id,
  'in_app'::forge.notification_channel_enum,
  n.type,
  n.title,
  COALESCE(n.body, n.message),
  n.metadata,
  CASE WHEN n.is_read THEN 'read'::forge.notification_status_enum
       ELSE 'sent'::forge.notification_status_enum END,
  n.is_read,
  n.read_at,
  n.created_at,
  n.updated_at
FROM public.notifications n
WHERE n.tenant_id IN (SELECT id FROM forge.tenants)
  AND n.recipient_id IN (SELECT id FROM forge.profiles)
ON CONFLICT (id) DO NOTHING;


-- ---------------------------------------------------------------------------
-- 010 GLOBAL CATALOGS
-- ---------------------------------------------------------------------------

-- degree_programs: public has label/code but forge requires a parent degree.
-- A legacy placeholder degree is created, then degree_programs are migrated.
WITH placeholder_degree AS (
  INSERT INTO forge.degrees (code, name, is_active)
  VALUES ('legacy-default', 'Legacy Default Degree', true)
  ON CONFLICT (code) DO NOTHING
  RETURNING id
),
degree_id AS (
  SELECT id FROM placeholder_degree
  UNION ALL
  SELECT id FROM forge.degrees WHERE code = 'legacy-default'
  LIMIT 1
)
INSERT INTO forge.degree_programs (
  degree_id, code, name, duration_months, is_active
)
SELECT
  (SELECT id FROM degree_id),
  p.code,
  p.label,
  NULL,
  true
FROM public.degree_programs p
ON CONFLICT (degree_id, code) DO NOTHING;

-- Other global catalog tables are empty in this rehearsal.


-- ---------------------------------------------------------------------------
-- 006 MENTORSHIP
-- ---------------------------------------------------------------------------

-- Placeholder programs and mentorship_programs per tenant, because legacy
-- tables did not have program_id / mentorship_program_id columns.
CREATE TEMP TABLE _mentorship_program_map (
  tenant_id uuid PRIMARY KEY,
  program_id uuid NOT NULL,
  mentorship_program_id uuid NOT NULL
);

INSERT INTO _mentorship_program_map (tenant_id, program_id, mentorship_program_id)
SELECT
  t.id,
  gen_random_uuid(),
  gen_random_uuid()
FROM forge.tenants t;

INSERT INTO forge.programs (
  id, tenant_id, name, program_type, status, created_at, updated_at
)
SELECT
  m.program_id,
  m.tenant_id,
  'Legacy Mentorship Program',
  'mentorship',
  'active',
  now(),
  now()
FROM _mentorship_program_map m
ON CONFLICT (id) DO NOTHING;

INSERT INTO forge.mentorship_programs (
  id, tenant_id, program_id, name, is_active, created_at, updated_at
)
SELECT
  m.mentorship_program_id,
  m.tenant_id,
  m.program_id,
  'Legacy Mentorship Program',
  true,
  now(),
  now()
FROM _mentorship_program_map m
ON CONFLICT (id) DO NOTHING;

-- mentorship_requests: legacy mentee_id/mentor_id map to requester/requested.
INSERT INTO forge.mentorship_requests (
  id, mentorship_program_id, requester_id, requested_user_id,
  requester_role, status, message, created_at, updated_at
)
SELECT
  r.id,
  m.mentorship_program_id,
  r.mentee_id,
  r.mentor_id,
  'mentee',
  r.status::text,
  r.message,
  r.created_at,
  r.updated_at
FROM public.mentorship_requests r
JOIN public.profiles req_p ON req_p.id = r.mentee_id
LEFT JOIN public.profiles res_p ON res_p.id = r.mentor_id
JOIN _mentorship_program_map m ON m.tenant_id = COALESCE(req_p.tenant_id, res_p.tenant_id)
WHERE r.mentee_id IN (SELECT id FROM forge.profiles)
  AND r.mentor_id IN (SELECT id FROM forge.profiles)
ON CONFLICT (id) DO NOTHING;

-- mentorships are derived from legacy mentorship_relationships.
INSERT INTO forge.mentorships (
  id, mentorship_program_id, mentor_id, mentee_id,
  status, start_date, end_date, created_at, updated_at
)
SELECT
  r.id,
  m.mentorship_program_id,
  r.mentor_id,
  r.mentee_id,
  r.status,
  r.start_date::date,
  r.end_date::date,
  r.created_at,
  r.updated_at
FROM public.mentorship_relationships r
JOIN _mentorship_program_map m ON m.tenant_id = r.tenant_id
WHERE r.tenant_id IN (SELECT id FROM forge.tenants)
  AND r.mentor_id IN (SELECT id FROM forge.profiles)
  AND r.mentee_id IN (SELECT id FROM forge.profiles)
ON CONFLICT (id) DO NOTHING;

INSERT INTO forge.mentorship_relationships (
  id, mentorship_id, status, relationship_type, notes, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  r.id,
  r.status,
  'mentor_mentee',
  r.goals::text,
  r.created_at,
  r.updated_at
FROM public.mentorship_relationships r
WHERE r.id IN (SELECT id FROM forge.mentorships)
ON CONFLICT (id) DO NOTHING;

DROP TABLE _mentorship_program_map;


-- ---------------------------------------------------------------------------
-- 009 IMPORTS / 011 AUDIT SUPPORT
-- ---------------------------------------------------------------------------
-- No public data in this rehearsal for import_batches, import_batch_rows,
-- csv_import_history, support_tickets, support_ticket_messages, admin_actions.


COMMIT;

-- ---------------------------------------------------------------------------
-- Verification counts
-- ---------------------------------------------------------------------------
SELECT
  table_name,
  (SELECT count(*) FROM information_schema.tables WHERE table_schema='public' AND table_name = t.table_name) AS public_has_table,
  (SELECT count(*) FROM information_schema.tables WHERE table_schema='forge' AND table_name = t.table_name) AS forge_has_table
FROM (VALUES
  ('conversations'), ('conversation_participants'), ('dm_threads'), ('dm_participants'),
  ('notifications'),
  ('degree_programs'),
  ('mentorship_requests'), ('mentorships'), ('mentorship_relationships')
) AS t(table_name)
ORDER BY 1;

SELECT
  'public.conversations' AS source, count(*) FROM public.conversations
UNION ALL SELECT 'forge.conversations', count(*) FROM forge.conversations
UNION ALL SELECT 'public.conversation_participants', count(*) FROM public.conversation_participants
UNION ALL SELECT 'forge.conversation_participants', count(*) FROM forge.conversation_participants
UNION ALL SELECT 'public.dm_threads', count(*) FROM public.dm_threads
UNION ALL SELECT 'forge.dm_threads', count(*) FROM forge.dm_threads
UNION ALL SELECT 'public.dm_participants', count(*) FROM public.dm_participants
UNION ALL SELECT 'forge.dm_participants', count(*) FROM forge.dm_participants
UNION ALL SELECT 'public.notifications', count(*) FROM public.notifications
UNION ALL SELECT 'forge.notifications', count(*) FROM forge.notifications
UNION ALL SELECT 'public.degree_programs', count(*) FROM public.degree_programs
UNION ALL SELECT 'forge.degree_programs', count(*) FROM forge.degree_programs
UNION ALL SELECT 'public.mentorship_requests', count(*) FROM public.mentorship_requests
UNION ALL SELECT 'forge.mentorship_requests', count(*) FROM forge.mentorship_requests
UNION ALL SELECT 'public.mentorship_relationships', count(*) FROM public.mentorship_relationships
UNION ALL SELECT 'forge.mentorships', count(*) FROM forge.mentorships
UNION ALL SELECT 'forge.mentorship_relationships', count(*) FROM forge.mentorship_relationships
ORDER BY 1;
