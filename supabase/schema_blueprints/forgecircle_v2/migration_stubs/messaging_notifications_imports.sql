-- messaging_notifications_imports.sql
-- Generated: 2026-07-19T10:36:43.500101+00:00Z
-- Source DB: postgresql://postgres:postgres@127.0.0.1:54322/forgecircle_live
-- Target DB: postgresql://postgres:postgres@127.0.0.1:54322/postgres
--
-- RUN AS service_role OR WITH RLS DISABLED IN AN ISOLATED MIGRATION ENVIRONMENT.
-- DO NOT run directly against production until reviewed, tested, and approved.

-- Migration stub: conversations
-- Source: dm_threads (live)  ->  Target: conversations (V2)
--
-- Notes:
--   conversations.updated_at omitted; uses target default or NULL
--   conversations source candidate is dm_threads. created_by=user_a is a guess; live conversations table has participant_1/participant_2 and mentorship_relationship_id. Decide authoritative source.

INSERT INTO public.conversations (
  id,
  tenant_id,
  type,
  title,
  description,
  is_public,
  created_by,
  created_at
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
ON CONFLICT (id) DO UPDATE SET updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.dm_threads' AS source, COUNT(*) AS source_rows FROM live.dm_threads;
SELECT 'v2.conversations' AS target, COUNT(*) AS target_rows FROM public.conversations;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: conversation_participants
-- Source: dm_participants (live)  ->  Target: conversation_participants (V2)
--
-- Notes:
--   conversation_participants mapped from dm_participants. is_muted defaults to false. live conversation_participants has conversation_id; choose authoritative source.

INSERT INTO public.conversation_participants (
  id,
  conversation_id,
  user_id,
  last_read_at,
  is_muted,
  created_at,
  updated_at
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
ON CONFLICT (conversation_id, user_id) DO UPDATE SET last_read_at=EXCLUDED.last_read_at, is_muted=EXCLUDED.is_muted, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.dm_participants' AS source, COUNT(*) AS source_rows FROM live.dm_participants;
SELECT 'v2.conversation_participants' AS target, COUNT(*) AS target_rows FROM public.conversation_participants;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: messages
-- Source: dm_messages (live)  ->  Target: messages (V2)
--
-- Notes:
--   messages mapped from dm_messages joined to dm_threads. live messages table has conversation_id/content/created_at; choose authoritative source.

INSERT INTO public.messages (
  id,
  conversation_id,
  sender_id,
  content,
  sent_at,
  created_at
)
SELECT
  m.id,
  m.thread_id,
  m.sender_id,
  m.body::text,
  m.created_at,
  m.created_at
FROM dm_messages m, dm_threads t WHERE m.thread_id = t.id
ON CONFLICT (id) DO UPDATE SET content=EXCLUDED.content, sent_at=EXCLUDED.sent_at;

-- Validation: compare migrated row counts
SELECT 'live.dm_messages' AS source, COUNT(*) AS source_rows FROM live.dm_messages;
SELECT 'v2.messages' AS target, COUNT(*) AS target_rows FROM public.messages;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: notification_preferences
-- Source: notification_preferences (live)  ->  Target: notification_preferences (V2)
--
-- Notes:
--   notification_preferences needs a pivot: one row per channel (email/push/in_app/telegram/digest). Stub only maps email; remaining channels require additional INSERTs or JSON normalization.

INSERT INTO public.notification_preferences (
  id,
  user_id,
  tenant_id,
  channel,
  notification_type,
  is_enabled,
  quiet_hours_start,
  quiet_hours_end,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.user_id,
  s.tenant_id,
  'email'::notification_channel_enum,
  s.notification_type::text,
  s.email_enabled,
  NULL::time without time zone,
  NULL::time without time zone,
  s.created_at,
  s.updated_at
FROM notification_preferences s
ON CONFLICT (id) DO NOTHING;

-- Validation: compare migrated row counts
SELECT 'live.notification_preferences' AS source, COUNT(*) AS source_rows FROM live.notification_preferences;
SELECT 'v2.notification_preferences' AS target, COUNT(*) AS target_rows FROM public.notification_preferences;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: import_batches
-- Source: import_batches (live)  ->  Target: import_batches (V2)
--
-- Notes:
--   import_batches mapping is lossy: live summary jsonb keys are unknown. module_key/source/filename/file_url/row_count are guessed from summary JSON.

INSERT INTO public.import_batches (
  id,
  tenant_id,
  module_key,
  source,
  original_filename,
  file_url,
  status,
  row_count,
  processed_count,
  success_count,
  error_count,
  metadata,
  initiated_by,
  started_at,
  completed_at,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.tenant_id,
  COALESCE(s.summary->>'module_key', 'unknown')::text,
  COALESCE(s.summary->>'source', 'csv')::text,
  COALESCE(s.summary->>'filename', 'unknown')::text,
  s.summary->>'file_url'::text,
  CASE s.status
    WHEN 'success' THEN 'completed'::import_status_enum
    WHEN 'done' THEN 'completed'::import_status_enum
    ELSE COALESCE(s.status::import_status_enum, 'pending'::import_status_enum)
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
ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, metadata=EXCLUDED.metadata, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.import_batches' AS source, COUNT(*) AS source_rows FROM live.import_batches;
SELECT 'v2.import_batches' AS target, COUNT(*) AS target_rows FROM public.import_batches;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: import_batch_rows
-- Source: import_batch_rows (live)  ->  Target: import_batch_rows (V2)
--
-- Notes:
--   import_batch_rows.status needs cast to import_status_enum. normalized_data is synthetic from target_table/target_id.

INSERT INTO public.import_batch_rows (
  id,
  import_batch_id,
  row_number,
  raw_data,
  normalized_data,
  status,
  error_messages,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.batch_id,
  s.source_row_index,
  s.raw_data,
  jsonb_build_object('target_table', s.target_table, 'target_id', s.target_id),
  CASE s.status
    WHEN 'success' THEN 'completed'::import_status_enum
    WHEN 'done' THEN 'completed'::import_status_enum
    ELSE COALESCE(s.status::import_status_enum, 'pending'::import_status_enum)
  END,
  CASE WHEN s.error_message IS NOT NULL THEN ARRAY[s.error_message] ELSE ARRAY[]::text[] END,
  s.created_at,
  COALESCE(s.created_at, now())
FROM import_batch_rows s
ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, error_messages=EXCLUDED.error_messages, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.import_batch_rows' AS source, COUNT(*) AS source_rows FROM live.import_batch_rows;
SELECT 'v2.import_batch_rows' AS target, COUNT(*) AS target_rows FROM public.import_batch_rows;

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.

-- Migration stub: csv_import_history
-- Source: csv_import_history (live)  ->  Target: csv_import_history (V2)
--
-- Notes:
--   csv_import_history.file_size_bytes omitted; uses target default or NULL
--   csv_import_history.file_size_bytes missing in source; default null.

INSERT INTO public.csv_import_history (
  id,
  user_id,
  tenant_id,
  file_name,
  row_count,
  status,
  import_batch_id,
  created_at,
  updated_at
)
SELECT
  s.id,
  s.user_id,
  s.tenant_id,
  s.filename::text,
  s.record_count,
  CASE s.status
    WHEN 'success' THEN 'completed'::import_status_enum
    WHEN 'done' THEN 'completed'::import_status_enum
    ELSE COALESCE(s.status::import_status_enum, 'pending'::import_status_enum)
  END,
  s.batch_id,
  s.created_at,
  s.updated_at
FROM csv_import_history s
ON CONFLICT (id) DO UPDATE SET status=EXCLUDED.status, row_count=EXCLUDED.row_count, updated_at=now();

-- Validation: compare migrated row counts
SELECT 'live.csv_import_history' AS source, COUNT(*) AS source_rows FROM live.csv_import_history;
SELECT 'v2.csv_import_history' AS target, COUNT(*) AS target_rows FROM public.csv_import_history;

-- Backfill import_batches.metadata with settings that live only on csv_import_history.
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

-- RLS / load note:
-- Run this migration as service_role or with RLS disabled on the target DB.
-- Re-enable RLS and validate with two_tenant_tests.sql after all data is loaded.
