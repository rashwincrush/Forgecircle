-- messaging_notifications_imports.sql
-- Final V2 migration for messaging, notifications, and imports.
-- Source schema: live (loaded from forgecircle_live snapshot)
-- Target schema: public (V2 blueprint)
-- Load order: 06 (run after identity, catalog, alumni, community)

SET search_path = live, public;

-- ---------------------------------------------------------------------------
-- conversations  (source: live.dm_threads -> public.conversations)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'dm_threads', 'before');

INSERT INTO public.conversations (
  id, tenant_id, type, title, description, is_public, created_by, created_at
)
SELECT
  s.id,
  s.tenant_id,
  'direct'::text,
  COALESCE(s.context_type, 'direct')::text,
  s.last_message_excerpt::text,
  false,
  s.user_a,
  s.created_at
FROM dm_threads s
WHERE EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.user_a IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_a))
ON CONFLICT (id) DO UPDATE SET
  title = EXCLUDED.title,
  description = EXCLUDED.description,
  is_public = EXCLUDED.is_public,
  created_by = EXCLUDED.created_by,
  updated_at = now();

-- Quarantine dm_threads rows dropped because of missing tenant or creator
INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'dm_threads',
  s.id::text,
  'missing tenant_id in public.tenants or created_by (user_a) in public.profiles',
  to_jsonb(s)
FROM dm_threads s
WHERE NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.user_a IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_a));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'conversations', 'after');

-- ---------------------------------------------------------------------------
-- conversation_participants  (source: live.dm_participants)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'dm_participants', 'before');

INSERT INTO public.conversation_participants (
  id, conversation_id, user_id, last_read_at, is_muted, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  s.thread_id,
  s.user_id,
  s.joined_at,
  false,
  s.joined_at,
  s.joined_at
FROM dm_participants s
WHERE EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = s.thread_id)
  AND (s.user_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id))
ON CONFLICT (conversation_id, user_id) DO UPDATE SET
  last_read_at = EXCLUDED.last_read_at,
  is_muted = EXCLUDED.is_muted,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'dm_participants',
  COALESCE(s.thread_id::text, '') || '/' || COALESCE(s.user_id::text, ''),
  'missing conversation_id in public.conversations or user_id in public.profiles',
  to_jsonb(s)
FROM dm_participants s
WHERE NOT EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = s.thread_id)
   OR (s.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'conversation_participants', 'after');

-- ---------------------------------------------------------------------------
-- messages  (source: live.dm_messages -> public.messages)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'dm_messages', 'before');

INSERT INTO public.messages (
  id, conversation_id, sender_id, content, sent_at, created_at
)
SELECT
  m.id,
  m.thread_id,
  m.sender_id,
  m.body::text,
  m.created_at,
  m.created_at
FROM dm_messages m
WHERE EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = m.thread_id)
  AND (m.sender_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = m.sender_id))
ON CONFLICT (id) DO UPDATE SET
  content = EXCLUDED.content,
  sent_at = EXCLUDED.sent_at;

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'dm_messages',
  m.id::text,
  'missing thread_id in public.conversations or sender_id in public.profiles',
  to_jsonb(m)
FROM dm_messages m
WHERE NOT EXISTS (SELECT 1 FROM public.conversations c WHERE c.id = m.thread_id)
   OR (m.sender_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = m.sender_id));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'messages', 'after');

-- ---------------------------------------------------------------------------
-- notification_preferences  (source: live.notification_preferences)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'notification_preferences', 'before');

INSERT INTO public.notification_preferences (
  id, user_id, tenant_id, channel, notification_type, is_enabled,
  quiet_hours_start, quiet_hours_end, created_at, updated_at
)
SELECT
  gen_random_uuid(),
  s.user_id,
  s.tenant_id,
  ch.channel::public.notification_channel_enum,
  COALESCE(s.notification_type, s.category::text, 'general')::text,
  ch.is_enabled,
  NULL::time without time zone,
  NULL::time without time zone,
  s.created_at,
  s.updated_at
FROM notification_preferences s
CROSS JOIN LATERAL (
  VALUES
    ('email', s.email_enabled),
    ('push',  s.push_enabled),
    ('in_app', s.in_app_enabled)
) AS ch(channel, is_enabled)
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.user_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id))
ON CONFLICT (user_id, tenant_id, channel, notification_type) DO NOTHING;

-- NOTE: live.notification_preferences stores boolean flags per channel in one row.
-- V2 normalizes one row per (user, tenant, channel). email, push, and in_app are
-- backfilled here. telegram and digest are not V2 channels; users will reconfigure
-- those through the V2 notification preferences UI.

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'notification_preferences',
  s.id::text,
  'missing tenant_id in public.tenants or user_id in public.profiles',
  to_jsonb(s)
FROM notification_preferences s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'notification_preferences', 'after');

-- ---------------------------------------------------------------------------
-- import_batches  (source: live.import_batches)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'import_batches', 'before');

INSERT INTO public.import_batches (
  id, tenant_id, module_key, source, original_filename, file_url, status,
  row_count, processed_count, success_count, error_count, metadata,
  initiated_by, started_at, completed_at, created_at, updated_at
)
SELECT
  s.id,
  s.tenant_id,
  COALESCE(s.summary->>'module_key', 'unknown')::text,
  COALESCE(s.summary->>'source', 'csv')::text,
  COALESCE(s.summary->>'filename', 'unknown')::text,
  s.summary->>'file_url'::text,
  CASE s.status
    WHEN 'success' THEN 'completed'::public.import_status_enum
    WHEN 'done' THEN 'completed'::public.import_status_enum
    ELSE COALESCE(s.status::public.import_status_enum, 'pending'::public.import_status_enum)
  END,
  COALESCE((s.summary->>'row_count')::integer, 0),
  0,
  0,
  0,
  s.summary,
  s.created_by,
  now(),
  CASE WHEN s.status IN ('completed','done') THEN COALESCE(s.updated_at, now()) END,
  s.created_at,
  s.updated_at
FROM import_batches s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.created_by IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by))
ON CONFLICT (id) DO UPDATE SET
  status = EXCLUDED.status,
  metadata = EXCLUDED.metadata,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'import_batches',
  s.id::text,
  'missing tenant_id in public.tenants or created_by in public.profiles',
  to_jsonb(s)
FROM import_batches s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.created_by IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.created_by));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'import_batches', 'after');

-- ---------------------------------------------------------------------------
-- import_batch_rows  (source: live.import_batch_rows)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'import_batch_rows', 'before');

INSERT INTO public.import_batch_rows (
  id, import_batch_id, row_number, raw_data, normalized_data, status,
  error_messages, created_at, updated_at
)
SELECT
  s.id,
  s.batch_id,
  s.source_row_index,
  s.raw_data,
  jsonb_build_object('target_table', s.target_table, 'target_id', s.target_id),
  CASE s.status
    WHEN 'success' THEN 'completed'::public.import_status_enum
    WHEN 'done' THEN 'completed'::public.import_status_enum
    ELSE COALESCE(s.status::public.import_status_enum, 'pending'::public.import_status_enum)
  END,
  CASE WHEN s.error_message IS NOT NULL THEN ARRAY[s.error_message] ELSE ARRAY[]::text[] END,
  s.created_at,
  COALESCE(s.created_at, now())
FROM import_batch_rows s
WHERE EXISTS (SELECT 1 FROM public.import_batches b WHERE b.id = s.batch_id)
ON CONFLICT (id) DO UPDATE SET
  status = EXCLUDED.status,
  error_messages = EXCLUDED.error_messages,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'import_batch_rows',
  s.id::text,
  'missing batch_id in public.import_batches',
  to_jsonb(s)
FROM import_batch_rows s
WHERE NOT EXISTS (SELECT 1 FROM public.import_batches b WHERE b.id = s.batch_id);

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'import_batch_rows', 'after');

-- ---------------------------------------------------------------------------
-- csv_import_history  (source: live.csv_import_history)
-- ---------------------------------------------------------------------------
SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'live', 'csv_import_history', 'before');

INSERT INTO public.csv_import_history (
  id, user_id, tenant_id, file_name, row_count, status, import_batch_id, created_at, updated_at
)
SELECT
  s.id,
  s.user_id,
  s.tenant_id,
  s.filename::text,
  s.record_count,
  CASE s.status
    WHEN 'success' THEN 'completed'::public.import_status_enum
    WHEN 'done' THEN 'completed'::public.import_status_enum
    ELSE COALESCE(s.status::public.import_status_enum, 'pending'::public.import_status_enum)
  END,
  s.batch_id,
  s.created_at,
  s.updated_at
FROM csv_import_history s
WHERE s.tenant_id IS NOT NULL
  AND EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
  AND (s.user_id IS NULL OR EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id))
  AND (s.batch_id IS NULL OR EXISTS (SELECT 1 FROM public.import_batches b WHERE b.id = s.batch_id))
ON CONFLICT (id) DO UPDATE SET
  status = EXCLUDED.status,
  row_count = EXCLUDED.row_count,
  updated_at = now();

INSERT INTO public.migration_failed_rows (migration_file, source_table, source_id, reason, payload)
SELECT
  '06_messaging_notifications_imports.sql',
  'csv_import_history',
  s.id::text,
  'missing tenant_id, user_id, or batch_id reference',
  to_jsonb(s)
FROM csv_import_history s
WHERE s.tenant_id IS NULL
   OR NOT EXISTS (SELECT 1 FROM public.tenants t WHERE t.id = s.tenant_id)
   OR (s.user_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.profiles p WHERE p.id = s.user_id))
   OR (s.batch_id IS NOT NULL AND NOT EXISTS (SELECT 1 FROM public.import_batches b WHERE b.id = s.batch_id));

SELECT public.migration_log_count('06_messaging_notifications_imports.sql', 'public', 'csv_import_history', 'after');

-- ---------------------------------------------------------------------------
-- Backfill import_batches.metadata from csv_import_history
-- ---------------------------------------------------------------------------
UPDATE public.import_batches b
SET metadata = COALESCE(b.metadata, '{}'::jsonb) || jsonb_build_object(
  'targetTable', s.target_table,
  'validationMode', s.validation_mode,
  'duplicateStrategy', s.duplicate_strategy,
  'columnMapping', s.mapping_config,
  'validationSummary', s.validation_summary,
  'errorDetails', s.error_details
)
FROM csv_import_history s
WHERE s.batch_id = b.id;

-- Rollback note:
--   To undo this file, delete from public.conversations, public.conversation_participants,
--   public.messages, public.notification_preferences, public.import_batches,
--   public.import_batch_rows, and public.csv_import_history for ids that came from live.*
--   (or restore the V2 public schema from the pre-migration snapshot).
