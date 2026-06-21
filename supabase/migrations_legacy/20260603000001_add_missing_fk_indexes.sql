-- Migration: Add missing foreign key indexes for performance
-- Priority: HIGH - Email system and critical JOIN paths
-- Strategy: Standard CREATE INDEX (CONCURRENTLY not supported in transaction blocks)
-- Assumption: Current dataset is small, but will grow significantly
-- Note: For production with large tables, execute these individually with CONCURRENTLY outside of migration

-- ============================================================================
-- HIGH PRIORITY: Email System (High write volume + active JOINs)
-- ============================================================================

-- email_logs.queue_id → email_queue.id
-- Used in: bounce suppression trigger (JOIN with email_queue)
-- Write volume: HIGH (every email processed)
-- Read pattern: JOIN in trigger, potential analytics
CREATE INDEX IF NOT EXISTS idx_email_logs_queue_id 
ON public.email_logs(queue_id);

-- email_logs.recipient_user_id → profiles.id
-- Used in: RLS policies, user email history queries
-- Write volume: HIGH (every email sent)
-- Read pattern: User email history, compliance queries
CREATE INDEX IF NOT EXISTS idx_email_logs_recipient_user_id 
ON public.email_logs(recipient_user_id);

-- email_queue.recipient_user_id → profiles.id
-- Used in: bounce suppression trigger (JOIN with profiles)
-- Write volume: HIGH (every email queued)
-- Read pattern: Queue management, user-specific queue queries
CREATE INDEX IF NOT EXISTS idx_email_queue_recipient_user_id 
ON public.email_queue(recipient_user_id);

-- email_consent_audit.user_id → profiles.id
-- Used in: RLS policies, consent history queries
-- Write volume: MEDIUM (consent changes)
-- Read pattern: Compliance, user consent history
CREATE INDEX IF NOT EXISTS idx_email_consent_audit_user_id 
ON public.email_consent_audit(user_id);

-- email_suppression.created_by → profiles.id
-- Used in: Admin queries, audit trails
-- Write volume: LOW (suppression events)
-- Read pattern: Admin review, audit
CREATE INDEX IF NOT EXISTS idx_email_suppression_created_by 
ON public.email_suppression(created_by);

-- ============================================================================
-- MEDIUM PRIORITY: Group & Collaboration Features
-- ============================================================================

-- group_document_pins.pinned_by → profiles.id
-- Used in: RLS policies, user pin history
-- Write volume: MEDIUM (pinning activity)
-- Read pattern: User's pinned documents, group content management
CREATE INDEX IF NOT EXISTS idx_group_document_pins_pinned_by 
ON public.group_document_pins(pinned_by);

-- group_documents.created_by → profiles.id
-- Used in: RLS policies, ownership checks
-- Write volume: MEDIUM (document uploads)
-- Read pattern: User's documents, ownership verification
CREATE INDEX IF NOT EXISTS idx_group_documents_created_by 
ON public.group_documents(created_by);

-- group_polls.created_by → profiles.id
-- Used in: RLS policies, poll ownership
-- Write volume: MEDIUM (poll creation)
-- Read pattern: User's polls, ownership verification
CREATE INDEX IF NOT EXISTS idx_group_polls_created_by 
ON public.group_polls(created_by);

-- company_team_members.invited_by → profiles.id
-- Used in: Team management, invitation tracking
-- Write volume: LOW (team invitations)
-- Read pattern: Invitation history, team audit
CREATE INDEX IF NOT EXISTS idx_company_team_members_invited_by 
ON public.company_team_members(invited_by);

-- ============================================================================
-- MEDIUM PRIORITY: Job Application Workflow
-- ============================================================================

-- job_applications.status_changed_by → profiles.id
-- Used in: Status change tracking, audit trails
-- Write volume: MEDIUM (status updates)
-- Read pattern: Application history, admin audit
CREATE INDEX IF NOT EXISTS idx_job_applications_status_changed_by 
ON public.job_applications(status_changed_by);

-- ============================================================================
-- LOW PRIORITY: Email Template System (Small dataset, defer if needed)
-- ============================================================================

-- email_templates.created_by → profiles.id
-- Used in: Template ownership, admin queries
-- Write volume: LOW (template creation)
-- Read pattern: Template management, audit
CREATE INDEX IF NOT EXISTS idx_email_templates_created_by 
ON public.email_templates(created_by);

-- email_template_versions.changed_by → profiles.id
-- Used in: Version history, audit trails
-- Write volume: LOW (template updates)
-- Read pattern: Version history, audit
CREATE INDEX IF NOT EXISTS idx_email_template_versions_changed_by 
ON public.email_template_versions(changed_by);

-- email_template_versions.template_id → email_templates.id
-- Used in: Version history queries
-- Write volume: LOW (template updates)
-- Read pattern: Template version lookup
CREATE INDEX IF NOT EXISTS idx_email_template_versions_template_id 
ON public.email_template_versions(template_id);

-- ============================================================================
-- LOW PRIORITY: Template Approvals (Empty table, defer if needed)
-- ============================================================================

-- template_approvals.approved_by → profiles.id
-- Used in: Approval workflow, audit
-- Write volume: LOW (approvals)
-- Read pattern: Approval history, audit
CREATE INDEX IF NOT EXISTS idx_template_approvals_approved_by 
ON public.template_approvals(approved_by);

-- template_approvals.requested_by → profiles.id
-- Used in: Approval workflow, audit
-- Write volume: LOW (requests)
-- Read pattern: Request history, audit
CREATE INDEX IF NOT EXISTS idx_template_approvals_requested_by 
ON public.template_approvals(requested_by);

-- template_approvals.template_id → email_templates.id
-- Used in: Approval workflow
-- Write volume: LOW (approvals)
-- Read pattern: Pending approvals per template
CREATE INDEX IF NOT EXISTS idx_template_approvals_template_id 
ON public.template_approvals(template_id);

-- ============================================================================
-- LOW PRIORITY: Applicant Rankings (Empty table, defer if needed)
-- ============================================================================

-- applicant_rankings.application_id → job_applications.id
-- Used in: Ranking queries, application insights
-- Write volume: LOW (AI-generated rankings)
-- Read pattern: Ranking lookup, application insights
-- Note: This table may be deprecated (see migration 20260525_drop_applicant_rankings.sql)
-- Table was dropped in 20260525_drop_applicant_rankings.sql; skip index.
-- CREATE INDEX IF NOT EXISTS idx_applicant_rankings_application_id
-- ON public.applicant_rankings(application_id);

-- ============================================================================
-- VALIDATION QUERIES (Run after migration)
-- ============================================================================

-- Check index creation success:
-- SELECT schemaname, tablename, indexname 
-- FROM pg_indexes 
-- WHERE schemaname = 'public' 
-- AND indexname LIKE 'idx_%' 
-- ORDER BY tablename, indexname;

-- Monitor index usage after deployment:
-- SELECT schemaname, relname, indexrelname, idx_scan, idx_tup_read, idx_tup_fetch
-- FROM pg_stat_user_indexes
-- WHERE schemaname = 'public'
-- AND indexname LIKE 'idx_%'
-- ORDER BY idx_scan DESC;

-- Check for any remaining unindexed FKs:
-- SELECT tc.table_name, kcu.column_name, ccu.table_name AS foreign_table_name
-- FROM information_schema.table_constraints tc
-- JOIN information_schema.key_column_usage kcu ON tc.constraint_name = kcu.constraint_name
-- JOIN information_schema.constraint_column_usage ccu ON ccu.constraint_name = tc.constraint_name
-- LEFT JOIN pg_indexes i ON i.tablename = tc.table_name AND i.indexdef LIKE '%' || kcu.column_name || '%'
-- WHERE tc.constraint_type = 'FOREIGN KEY' 
-- AND tc.table_schema = 'public'
-- AND i.indexname IS NULL
-- ORDER BY tc.table_name, kcu.column_name;
