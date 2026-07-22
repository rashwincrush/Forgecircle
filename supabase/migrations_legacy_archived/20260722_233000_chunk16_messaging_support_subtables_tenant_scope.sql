-- ============================================================================
-- Chunk 16: Messaging/DM and support ticket sub-tables tenant isolation
-- Date: 2026-07-22
-- Tables: conversation_participants, dm_participants, dm_messages,
--         support_ticket_messages, support_ticket_status_history
-- ============================================================================

-- Part 1: Add tenant_id columns, backfill, set NOT NULL + default + indexes
-- Backfill: conversation_participants from user_id -> profiles.tenant_id
--           dm_participants from user_id -> profiles.tenant_id
--           dm_messages from thread_id -> dm_threads.tenant_id
--           support_ticket_messages from ticket_id -> support_tickets.tenant_id
--           support_ticket_status_history from ticket_id -> support_tickets.tenant_id

-- Part 2: RESTRICTIVE tenant_scope RLS policies on all 5 tables

-- Part 3: Make 5 SECURITY DEFINER functions tenant-aware:
--   send_dm_message (4-arg): set tenant_id on INSERT, filter rate limit by tenant
--   ensure_dm_thread_with: set tenant_id on dm_participants INSERT
--   find_or_create_conversation: set tenant_id on conversation_participants INSERT
--   get_or_create_conversation (2-arg): set tenant_id on conversation_participants INSERT
--   add_support_ticket_message: set tenant_id on INSERT, filter rate limit by tenant
