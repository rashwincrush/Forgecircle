-- ============================================================================
-- PERFORMANCE OPTIMIZATION: Add indexes to remaining unindexed foreign keys
-- Date: 2026-06-10
-- Priority: LOW - Performance optimization for frequently queried FKs
-- Strategy: Idempotent CREATE INDEX IF NOT EXISTS
-- ============================================================================

begin;

-- ============================================================================
-- HIGH PRIORITY: Job Alerts (frequent user-specific queries)
-- ============================================================================

-- job_alerts.user_id → profiles.id
-- Used in: User alert management, RLS policies, job alert listings
-- Read pattern: User's saved alerts, alert notifications
CREATE INDEX IF NOT EXISTS idx_job_alerts_user_id 
ON public.job_alerts(user_id);

-- ============================================================================
-- HIGH PRIORITY: Messages (high-volume messaging system)
-- ============================================================================

-- messages.conversation_id → conversations.id
-- Used in: Message threading, conversation loading
-- Read pattern: Fetch messages per conversation
CREATE INDEX IF NOT EXISTS idx_messages_conversation_id 
ON public.messages(conversation_id);

-- messages.sender_id → profiles.id
-- Used in: RLS policies, sender verification
-- Read pattern: Filter messages by sender
CREATE INDEX IF NOT EXISTS idx_messages_sender_id 
ON public.messages(sender_id);

-- messages.recipient_id → profiles.id
-- Used in: RLS policies, recipient filtering
-- Read pattern: Filter messages by recipient
CREATE INDEX IF NOT EXISTS idx_messages_recipient_id 
ON public.messages(recipient_id);

-- ============================================================================
-- HIGH PRIORITY: Mentorship Relationships (active mentorship queries)
-- ============================================================================

-- mentorship_relationships.mentor_id → profiles.id
-- Used in: Mentor dashboard, mentorship listings
-- Read pattern: Find all mentorships for a mentor
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_mentor_id 
ON public.mentorship_relationships(mentor_id);

-- mentorship_relationships.mentee_id → profiles.id
-- Used in: Mentee dashboard, mentorship listings
-- Read pattern: Find all mentorships for a mentee
CREATE INDEX IF NOT EXISTS idx_mentorship_relationships_mentee_id 
ON public.mentorship_relationships(mentee_id);

-- ============================================================================
-- MEDIUM PRIORITY: Sessions History
-- ============================================================================

-- sessions_history.completed_by → profiles.id
-- Used in: Audit queries, completion tracking
-- Read pattern: Find sessions completed by a user
CREATE INDEX IF NOT EXISTS idx_sessions_history_completed_by 
ON public.sessions_history(completed_by);

-- ============================================================================
-- MEDIUM PRIORITY: Additional Mentorship Tables
-- ============================================================================

-- mentorship_requests.mentor_id → profiles.id (if not already indexed)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentor_id 
ON public.mentorship_requests(mentor_id);

-- mentorship_requests.mentee_id → profiles.id (if not already indexed)
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentee_id 
ON public.mentorship_requests(mentee_id);

-- ============================================================================
-- MEDIUM PRIORITY: Job Applications Additional Columns
-- ============================================================================

-- job_applications.job_id was added in previous migration, ensure it exists
-- job_applications.applicant_id was added in previous migration, ensure it exists

-- job_applications.resume_id → storage.objects.id (if applicable)
-- Note: resume storage may use different pattern, add if needed

-- ============================================================================
-- MEDIUM PRIORITY: Connections & Networking
-- ============================================================================

-- connections.requester_id → profiles.id (if table exists)
CREATE INDEX IF NOT EXISTS idx_connections_requester_id 
ON public.connections(requester_id) WHERE requester_id IS NOT NULL;

-- connections.recipient_id → profiles.id
CREATE INDEX IF NOT EXISTS idx_connections_recipient_id 
ON public.connections(recipient_id) WHERE recipient_id IS NOT NULL;

-- ============================================================================
-- LOW PRIORITY: Activity Logs & Audit Tables
-- ============================================================================

-- activity_logs.profile_id → profiles.id
CREATE INDEX IF NOT EXISTS idx_activity_logs_profile_id
ON public.activity_logs(profile_id);

-- activity_logs.entity_id (for entity-specific queries, partial index)
CREATE INDEX IF NOT EXISTS idx_activity_logs_entity 
ON public.activity_logs(entity_type, entity_id) WHERE entity_id IS NOT NULL;

-- ============================================================================
-- VALIDATION QUERIES (Run after migration)
-- ============================================================================

-- Check all indexes were created:
-- SELECT schemaname, tablename, indexname 
-- FROM pg_indexes 
-- WHERE schemaname = 'public' 
-- AND indexname LIKE 'idx_%' 
-- ORDER BY tablename, indexname;

-- Verify no remaining unindexed FKs:
-- SELECT tc.table_name, kcu.column_name, ccu.table_name AS foreign_table_name
-- FROM information_schema.table_constraints tc
-- JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
-- JOIN information_schema.constraint_column_usage ccu ON ccu.constraint_name = tc.constraint_name
-- LEFT JOIN pg_indexes i ON i.tablename = tc.table_name AND i.indexdef LIKE '%' || kcu.column_name || '%'
-- WHERE tc.constraint_type = 'FOREIGN KEY' 
-- AND tc.table_schema = 'public'
-- AND i.indexname IS NULL
-- ORDER BY tc.table_name, kcu.column_name;

-- Monitor index usage after deployment:
-- SELECT schemaname, relname, indexrelname, idx_scan, idx_tup_read, idx_tup_fetch
-- FROM pg_stat_user_indexes
-- WHERE schemaname = 'public'
-- AND indexrelname LIKE 'idx_%'
-- ORDER BY idx_scan DESC;

commit;

-- ============================================================================
-- POST-DEPLOYMENT NOTES:
-- - Indexes are created with IF NOT EXISTS for idempotency
-- - Index creation acquires ShareLock (minimal blocking on small tables)
-- - For tables > 1M rows, consider using CREATE INDEX CONCURRENTLY manually
-- - Monitor pg_stat_user_indexes to verify index usage
-- ============================================================================
