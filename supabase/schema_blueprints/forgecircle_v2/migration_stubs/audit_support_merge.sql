-- audit_support_merge.sql
-- Generated: 2026-07-19T10:36:43.517110+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: audit_events
-- Source: admin_actions (live)  ->  Target: audit_events (V2)
--
-- Notes:
--   audit_events.actor_tenant_role omitted; uses target default or NULL
--   audit_events.request_id omitted; uses target default or NULL
--   audit_events.ip_hash omitted; uses target default or NULL
--   audit_events.user_agent_hash omitted; uses target default or NULL
--   audit_events merge from admin_actions is lossy: actor_tenant_role unknown, before/after data missing.

INSERT INTO public.audit_events (
  id,
  scope_type,
  tenant_id,
  actor_id,
  actor_platform_role,
  action_code,
  entity_type,
  entity_id,
  before_data,
  after_data,
  metadata,
  created_at
)
SELECT
  s.id,
  COALESCE(s.scope_type, 'tenant')::audit_scope_type_enum,
  s.tenant_id,
  s.admin_id,
  'platform_admin'::platform_role_enum,
  s.action_type::text,
  COALESCE(s.target_type, 'unknown')::text,
  s.target_id,
  NULL,
  NULL,
  COALESCE(s.metadata, '{}'::jsonb),
  COALESCE(s.created_at, now())
FROM admin_actions s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.admin_actions' AS source, COUNT(*) AS source_rows FROM live.admin_actions;
SELECT 'v2.audit_events' AS target, COUNT(*) AS target_rows FROM public.audit_events;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: audit_events
-- Source: activity_events (live)  ->  Target: audit_events (V2)
--
-- Notes:
--   audit_events.actor_platform_role omitted; uses target default or NULL
--   audit_events.ip_hash omitted; uses target default or NULL
--   audit_events.user_agent_hash omitted; uses target default or NULL
--   audit_events merge from activity_events casts user-defined enums to text; verify enum label compatibility.

INSERT INTO public.audit_events (
  id,
  scope_type,
  tenant_id,
  actor_id,
  actor_tenant_role,
  action_code,
  entity_type,
  entity_id,
  before_data,
  after_data,
  metadata,
  request_id,
  created_at
)
SELECT
  s.id,
  COALESCE(s.scope_type, 'tenant')::audit_scope_type_enum,
  s.tenant_id,
  s.actor_id,
  COALESCE(s.actor_role::tenant_role_enum, 'member'::tenant_role_enum),
  s.action_code::text,
  COALESCE(s.entity_type::text, 'unknown')::text,
  s.entity_id,
  s.old_values,
  s.new_values,
  jsonb_build_object('action_label', s.action_label, 'entity_name', s.entity_name, 'route', s.route, 'source', s.source, 'impact', s.impact, 'idempotency_key', s.idempotency_key),
  s.idempotency_key::text,
  s.created_at
FROM activity_events s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.activity_events' AS source, COUNT(*) AS source_rows FROM live.activity_events;
SELECT 'v2.audit_events' AS target, COUNT(*) AS target_rows FROM public.audit_events;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: audit_events
-- Source: activity_log (live)  ->  Target: audit_events (V2)
--
-- Notes:
--   audit_events.actor_platform_role omitted; uses target default or NULL
--   audit_events.actor_tenant_role omitted; uses target default or NULL
--   audit_events.request_id omitted; uses target default or NULL
--   audit_events.ip_hash omitted; uses target default or NULL
--   audit_events.user_agent_hash omitted; uses target default or NULL
--   activity_log has no entity FK; entity_id falls back to user_id and entity_type is 'unknown'.

INSERT INTO public.audit_events (
  id,
  scope_type,
  tenant_id,
  actor_id,
  action_code,
  entity_type,
  entity_id,
  before_data,
  after_data,
  metadata,
  created_at
)
SELECT
  s.id,
  'tenant'::audit_scope_type_enum,
  s.tenant_id,
  s.user_id,
  s.activity_type::text,
  'unknown'::text,
  s.user_id,
  NULL,
  NULL,
  COALESCE(s.metadata, '{}'::jsonb),
  s.created_at
FROM activity_log s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.activity_log' AS source, COUNT(*) AS source_rows FROM live.activity_log;
SELECT 'v2.audit_events' AS target, COUNT(*) AS target_rows FROM public.audit_events;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: support_tickets
-- Source: support_tickets (live)  ->  Target: support_tickets (V2)
--
-- Notes:
--   support_tickets status/priority need cast to V2 enums; values must be verified. ticket_number, legacy_feedback_id, diagnostics, admin_notes, resolution_reason are dropped or could move to metadata.

INSERT INTO public.support_tickets (
  id,
  tenant_id,
  requester_id,
  assignee_id,
  status,
  priority,
  subject,
  description,
  category,
  source,
  resolved_at,
  closed_at,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  s.user_id,
  s.assigned_to,
  COALESCE(s.status::support_ticket_status_enum, 'open'::support_ticket_status_enum),
  COALESCE(s.severity::support_ticket_priority_enum, 'medium'::support_ticket_priority_enum),
  s.subject::text,
  s.description::text,
  COALESCE(s.ticket_type, s.module)::text,
  'legacy'::text,
  s.resolved_at,
  COALESCE(s.resolved_at, s.updated_at),
  s.created_at,
  s.updated_at
FROM support_tickets s
ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, assignee_id=EXCLUDED.assignee_id, closed_at=EXCLUDED.closed_at, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.support_tickets' AS source, COUNT(*) AS source_rows FROM live.support_tickets;
SELECT 'v2.support_tickets' AS target, COUNT(*) AS target_rows FROM public.support_tickets;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: support_ticket_messages
-- Source: support_ticket_messages (live)  ->  Target: support_ticket_messages (V2)
--
-- Notes:

INSERT INTO public.support_ticket_messages (
  id,
  support_ticket_id,
  author_id,
  is_internal,
  body,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.ticket_id,
  s.sender_id,
  s.is_internal,
  s.body::text,
  s.created_at,
  COALESCE(s.created_at, now())
FROM support_ticket_messages s
ON CONFLICT (id) DO UPDATE SET body=EXCLUDED.body, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.support_ticket_messages' AS source, COUNT(*) AS source_rows FROM live.support_ticket_messages;
SELECT 'v2.support_ticket_messages' AS target, COUNT(*) AS target_rows FROM public.support_ticket_messages;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
