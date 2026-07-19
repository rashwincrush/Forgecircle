-- audit_support_merge.sql
-- Final V2 migration for legacy audit events and support tickets.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 07 (run after 06 messaging/notifications/imports)
-- Rollback note: Run inside the 00_master.sql outer transaction. To roll back,
-- issue ROLLBACK before COMMIT. Do not run directly against production.

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- audit_events (source: live.admin_actions -> public.audit_events)
-- ---------------------------------------------------------------------------
-- Decision: admin_actions are platform-admin activity scoped to a tenant.
--   actor_tenant_role is omitted because the legacy admin role is captured in
--   actor_platform_role = 'platform_admin'. before_data/after_data are not
--   present in the legacy table. description is preserved in metadata.

SELECT public.migration_log_count('07_audit_support_merge.sql', 'live', 'admin_actions', 'before');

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
  CASE s.scope_type
    WHEN 'platform' THEN 'platform'::public.audit_scope_type_enum
    WHEN 'tenant' THEN 'tenant'::public.audit_scope_type_enum
    WHEN 'support_session' THEN 'support_session'::public.audit_scope_type_enum
    WHEN 'system' THEN 'system'::public.audit_scope_type_enum
    ELSE 'tenant'::public.audit_scope_type_enum
  END,
  s.tenant_id,
  s.admin_id,
  'platform_admin'::public.platform_role_enum,
  s.action_type,
  COALESCE(s.target_type, 'unknown'),
  s.target_id,
  NULL,
  NULL,
  jsonb_strip_nulls(
    COALESCE(s.metadata, '{}'::jsonb) ||
    jsonb_build_object(
      'source_table', 'admin_actions',
      'description', s.description
    )
  ),
  COALESCE(s.created_at, now())
FROM admin_actions s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.admin_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.admin_id))
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '07_audit_support_merge.sql',
  'admin_actions',
  s.id::text,
  'missing tenant_id in public.tenants or admin_id in public.profiles',
  to_jsonb(s)
FROM admin_actions s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.admin_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.admin_id));

SELECT public.migration_log_count('07_audit_support_merge.sql', 'public', 'audit_events', 'after');

-- ---------------------------------------------------------------------------
-- audit_events (source: live.activity_events -> public.audit_events)
-- ---------------------------------------------------------------------------
-- Decision: activity_events are tenant-scoped audit records. actor_role is
--   mapped to V2 tenant/platform roles via explicit CASE; unknown values fall
--   back to a tenant 'member' role with no platform role. action_code is kept
--   as free text. ip_address and user_agent are stored in metadata as text.

SELECT public.migration_log_count('07_audit_support_merge.sql', 'live', 'activity_events', 'before');

INSERT INTO public.audit_events (
  id,
  scope_type,
  tenant_id,
  actor_id,
  actor_platform_role,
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
  CASE s.scope_type
    WHEN 'platform' THEN 'platform'::public.audit_scope_type_enum
    WHEN 'tenant' THEN 'tenant'::public.audit_scope_type_enum
    WHEN 'support_session' THEN 'support_session'::public.audit_scope_type_enum
    WHEN 'system' THEN 'system'::public.audit_scope_type_enum
    ELSE 'tenant'::public.audit_scope_type_enum
  END,
  s.tenant_id,
  s.actor_id,
  CASE s.actor_role
    WHEN 'platform_owner' THEN 'platform_owner'::public.platform_role_enum
    WHEN 'platform_admin' THEN 'platform_admin'::public.platform_role_enum
    WHEN 'implementation_admin' THEN 'implementation_admin'::public.platform_role_enum
    WHEN 'support_admin' THEN 'support_admin'::public.platform_role_enum
    WHEN 'billing_admin' THEN 'billing_admin'::public.platform_role_enum
    WHEN 'auditor' THEN 'auditor'::public.platform_role_enum
    WHEN 'super_admin' THEN 'platform_owner'::public.platform_role_enum
    ELSE NULL
  END,
  CASE s.actor_role
    WHEN 'tenant_owner' THEN 'tenant_owner'::public.tenant_role_enum
    WHEN 'tenant_admin' THEN 'tenant_admin'::public.tenant_role_enum
    WHEN 'admin' THEN 'tenant_admin'::public.tenant_role_enum
    WHEN 'placement_admin' THEN 'placement_admin'::public.tenant_role_enum
    WHEN 'placement_officer' THEN 'placement_officer'::public.tenant_role_enum
    WHEN 'alumni_admin' THEN 'alumni_admin'::public.tenant_role_enum
    WHEN 'content_moderator' THEN 'content_moderator'::public.tenant_role_enum
    WHEN 'employer' THEN 'employer'::public.tenant_role_enum
    WHEN 'mentor' THEN 'mentor'::public.tenant_role_enum
    WHEN 'alumni' THEN 'alumni'::public.tenant_role_enum
    WHEN 'student' THEN 'student'::public.tenant_role_enum
    WHEN 'member' THEN 'member'::public.tenant_role_enum
    ELSE NULL
  END,
  s.action_code,
  COALESCE(s.entity_type::text, 'unknown'),
  s.entity_id,
  s.old_values,
  s.new_values,
  jsonb_strip_nulls(
    jsonb_build_object(
      'action_label', s.action_label,
      'entity_name', s.entity_name,
      'route', s.route,
      'source', s.source,
      'impact', s.impact,
      'category', s.category::text,
      'idempotency_key', s.idempotency_key,
      'ip_address', s.ip_address::text,
      'user_agent', s.user_agent
    )
  ),
  s.idempotency_key,
  COALESCE(s.created_at, now())
FROM activity_events s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.actor_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.actor_id))
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '07_audit_support_merge.sql',
  'activity_events',
  s.id::text,
  'missing tenant_id in public.tenants or actor_id in public.profiles',
  to_jsonb(s)
FROM activity_events s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.actor_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.actor_id));

SELECT public.migration_log_count('07_audit_support_merge.sql', 'public', 'audit_events', 'after');

-- ---------------------------------------------------------------------------
-- audit_events (source: live.activity_log -> public.audit_events)
-- ---------------------------------------------------------------------------
-- Decision: activity_log has no entity FK, so entity_type is 'unknown' and
--   entity_id falls back to user_id. activity_type becomes action_code.
--   description is preserved in metadata.

SELECT public.migration_log_count('07_audit_support_merge.sql', 'live', 'activity_log', 'before');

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
  'tenant'::public.audit_scope_type_enum,
  s.tenant_id,
  s.user_id,
  s.activity_type,
  'unknown',
  s.user_id,
  NULL,
  NULL,
  jsonb_strip_nulls(
    COALESCE(s.metadata, '{}'::jsonb) ||
    jsonb_build_object(
      'source_table', 'activity_log',
      'description', s.description
    )
  ),
  COALESCE(s.created_at, now())
FROM activity_log s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.user_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id))
ON CONFLICT (id) DO NOTHING;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '07_audit_support_merge.sql',
  'activity_log',
  s.id::text,
  'missing tenant_id in public.tenants or user_id in public.profiles',
  to_jsonb(s)
FROM activity_log s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id));

SELECT public.migration_log_count('07_audit_support_merge.sql', 'public', 'audit_events', 'after');

-- ---------------------------------------------------------------------------
-- support_tickets (source: live.support_tickets -> public.support_tickets)
-- ---------------------------------------------------------------------------
-- Decision: status and severity are mapped to V2 enums through explicit CASE.
--   ticket_number, legacy_feedback_id, role_at_creation, page, screenshot_path,
--   diagnostics, admin_notes and resolution_reason are not represented in V2
--   support_tickets and are discarded (live snapshot remains the archive).
--   closed_at is derived only when the mapped status is resolved or closed.

SELECT public.migration_log_count('07_audit_support_merge.sql', 'live', 'support_tickets', 'before');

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
  CASE s.status
    WHEN 'open' THEN 'open'::public.support_ticket_status_enum
    WHEN 'new' THEN 'open'::public.support_ticket_status_enum
    WHEN 'pending' THEN 'pending'::public.support_ticket_status_enum
    WHEN 'in_progress' THEN 'pending'::public.support_ticket_status_enum
    WHEN 'awaiting_response' THEN 'pending'::public.support_ticket_status_enum
    WHEN 'resolved' THEN 'resolved'::public.support_ticket_status_enum
    WHEN 'solved' THEN 'resolved'::public.support_ticket_status_enum
    WHEN 'completed' THEN 'resolved'::public.support_ticket_status_enum
    WHEN 'done' THEN 'resolved'::public.support_ticket_status_enum
    WHEN 'closed' THEN 'closed'::public.support_ticket_status_enum
    WHEN 'archived' THEN 'closed'::public.support_ticket_status_enum
    ELSE 'open'::public.support_ticket_status_enum
  END,
  CASE s.severity
    WHEN 'low' THEN 'low'::public.support_ticket_priority_enum
    WHEN 'minor' THEN 'low'::public.support_ticket_priority_enum
    WHEN 'medium' THEN 'medium'::public.support_ticket_priority_enum
    WHEN 'normal' THEN 'medium'::public.support_ticket_priority_enum
    WHEN 'moderate' THEN 'medium'::public.support_ticket_priority_enum
    WHEN 'high' THEN 'high'::public.support_ticket_priority_enum
    WHEN 'urgent' THEN 'high'::public.support_ticket_priority_enum
    WHEN 'critical' THEN 'critical'::public.support_ticket_priority_enum
    WHEN 'severe' THEN 'critical'::public.support_ticket_priority_enum
    ELSE 'medium'::public.support_ticket_priority_enum
  END,
  s.subject,
  s.description,
  COALESCE(s.ticket_type, s.module),
  'legacy',
  s.resolved_at,
  CASE
    WHEN s.status IN ('closed', 'archived') THEN COALESCE(s.resolved_at, s.updated_at)
    WHEN s.status IN ('resolved', 'solved', 'completed', 'done') THEN s.resolved_at
    ELSE NULL
  END,
  s.created_at,
  s.updated_at
FROM support_tickets s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND s.user_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
  AND (s.assigned_to IS NULL OR EXISTS (SELECT 1 FROM public.profiles p2 WHERE p2.id = s.assigned_to))
ON CONFLICT (id) DO UPDATE SET
  status = EXCLUDED.status,
  assignee_id = EXCLUDED.assignee_id,
  closed_at = EXCLUDED.closed_at,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '07_audit_support_merge.sql',
  'support_tickets',
  s.id::text,
  'missing tenant_id in public.tenants, requester user_id in public.profiles, or assignee_id in public.profiles',
  to_jsonb(s)
FROM support_tickets s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR s.user_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id)
   OR (s.assigned_to IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p2 WHERE p2.id = s.assigned_to));

SELECT public.migration_log_count('07_audit_support_merge.sql', 'public', 'support_tickets', 'after');

-- ---------------------------------------------------------------------------
-- support_ticket_messages (source: live.support_ticket_messages -> public.support_ticket_messages)
-- ---------------------------------------------------------------------------
-- Decision: legacy sender_role and attachment_paths are not represented in V2
--   support_ticket_messages and are discarded.

SELECT public.migration_log_count('07_audit_support_merge.sql', 'live', 'support_ticket_messages', 'before');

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
  s.body,
  s.created_at,
  COALESCE(s.created_at, now())
FROM support_ticket_messages s
WHERE s.ticket_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.support_tickets t WHERE t.id = s.ticket_id)
  AND s.sender_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.sender_id)
ON CONFLICT (id) DO UPDATE SET
  body = EXCLUDED.body,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '07_audit_support_merge.sql',
  'support_ticket_messages',
  s.id::text,
  'missing support_ticket_id in public.support_tickets or sender_id in public.profiles',
  to_jsonb(s)
FROM support_ticket_messages s
WHERE s.ticket_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.support_tickets t WHERE t.id = s.ticket_id)
   OR s.sender_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.sender_id);

SELECT public.migration_log_count('07_audit_support_merge.sql', 'public', 'support_ticket_messages', 'after');
