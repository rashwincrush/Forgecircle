-- ============================================================================
-- DATABASE INDEX MONITORING & VALIDATION QUERIES
-- Purpose: Monitor index usage, performance, and identify optimization opportunities
-- Run these queries periodically to assess index effectiveness
-- ============================================================================

-- ============================================================================
-- 1. CHECK UNINDEXED FOREIGN KEYS
-- ============================================================================
-- Run this to identify any remaining unindexed FKs after migration
SELECT 
    tc.table_name,
    kcu.column_name,
    ccu.table_name AS foreign_table_name,
    ccu.column_name AS foreign_column_name,
    tc.constraint_name
FROM 
    information_schema.table_constraints tc 
    JOIN information_schema.key_column_usage kcu
      ON tc.constraint_name = kcu.constraint_name
      AND tc.table_schema = kcu.table_schema
    JOIN information_schema.constraint_column_usage ccu
      ON ccu.constraint_name = tc.constraint_name
      AND ccu.table_schema = tc.table_schema
    LEFT JOIN pg_indexes i
      ON i.tablename = tc.table_name
      AND i.indexdef LIKE '%' || kcu.column_name || '%'
WHERE 
    tc.constraint_type = 'FOREIGN KEY' 
    AND tc.table_schema = 'public'
    AND i.indexname IS NULL
ORDER BY 
    tc.table_name, kcu.column_name;

-- ============================================================================
-- 2. INDEX USAGE STATISTICS
-- ============================================================================
-- Monitor which indexes are actually being used
-- High idx_scan = actively used
-- Low/zero idx_scan = candidate for removal (unless critical for specific queries)
SELECT 
    schemaname,
    relname AS table_name,
    indexrelname AS index_name,
    idx_scan AS index_scans,
    idx_tup_read AS tuples_read,
    idx_tup_fetch AS tuples_fetched,
    CASE 
        WHEN idx_scan = 0 THEN 'UNUSED'
        WHEN idx_scan < 10 THEN 'LOW_USAGE'
        WHEN idx_scan < 100 THEN 'MEDIUM_USAGE'
        ELSE 'HIGH_USAGE'
    END AS usage_category
FROM 
    pg_stat_user_indexes
WHERE 
    schemaname = 'public'
ORDER BY 
    idx_scan DESC;

-- ============================================================================
-- 3. INDEX SIZE ANALYSIS
-- ============================================================================
-- Check index sizes to assess storage impact
SELECT 
    schemaname,
    tablename,
    indexname,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size,
    pg_relation_size(indexrelid) AS size_bytes
FROM 
    pg_stat_user_indexes
WHERE 
    schemaname = 'public'
ORDER BY 
    size_bytes DESC;

-- ============================================================================
-- 4. TABLE SIZE vs INDEX SIZE RATIO
-- ============================================================================
-- Assess if indexes are consuming too much space relative to table size
SELECT 
    schemaname,
    tablename,
    pg_size_pretty(pg_total_relation_size(schemaname||'.'||tablename)) AS total_size,
    pg_size_pretty(pg_relation_size(schemaname||'.'||tablename)) AS table_size,
    pg_size_pretty(pg_indexes_size(schemaname||'.'||tablename)) AS indexes_size,
    ROUND(
        (pg_indexes_size(schemaname||'.'||tablename)::numeric / 
         pg_total_relation_size(schemaname||'.'||tablename)) * 100, 2
    ) AS index_size_percentage
FROM 
    pg_tables
WHERE 
    schemaname = 'public'
ORDER BY 
    pg_total_relation_size(schemaname||'.'||tablename) DESC;

-- ============================================================================
-- 5. MISSING INDEXES ON HIGH-VOLUME TABLES
-- ============================================================================
-- Identify tables with high row counts but potentially missing indexes
SELECT 
    schemaname,
    relname AS table_name,
    n_live_tup AS live_rows,
    n_dead_tup AS dead_rows,
    seq_scan AS sequential_scans,
    seq_tup_read AS seq_tuples_read,
    idx_scan AS index_scans,
    idx_tup_fetch AS idx_tuples_fetched,
    ROUND(
        CASE 
            WHEN seq_scan + idx_scan > 0 
            THEN (idx_scan::numeric / (seq_scan + idx_scan)) * 100 
            ELSE 0 
        END, 2
    ) AS index_scan_percentage
FROM 
    pg_stat_user_tables
WHERE 
    schemaname = 'public'
    AND n_live_tup > 1000
ORDER BY 
    n_live_tup DESC;

-- ============================================================================
-- 6. SLOW QUERY ANALYSIS (Requires pg_stat_statements extension)
-- ============================================================================
-- If pg_stat_statements is enabled, identify slow queries that might need indexes
-- Enable with: CREATE EXTENSION IF NOT EXISTS pg_stat_statements;
SELECT 
    query,
    calls,
    total_exec_time / 1000 AS total_time_ms,
    mean_exec_time / 1000 AS mean_time_ms,
    max_exec_time / 1000 AS max_time_ms,
    rows
FROM 
    pg_stat_statements
WHERE 
    query NOT LIKE '%pg_stat%'
    AND query NOT LIKE '%information_schema%'
ORDER BY 
    mean_exec_time DESC
LIMIT 20;

-- ============================================================================
-- 7. DUPLICATE OR REDUNDANT INDEXES
-- ============================================================================
-- Identify indexes that might be redundant (e.g., single column covered by composite)
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM 
    pg_indexes
WHERE 
    schemaname = 'public'
    AND indexname NOT LIKE '%pkey'
ORDER BY 
    tablename, indexname;

-- ============================================================================
-- 8. INDEX FRAGMENTATION CHECK
-- ============================================================================
-- Check for indexes that might need reindexing (high bloat)
-- This is a simplified check; for detailed analysis, use pgstattuple extension
SELECT 
    schemaname,
    tablename,
    indexrelname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM 
    pg_stat_user_indexes
WHERE 
    schemaname = 'public'
    AND idx_scan > 1000
ORDER BY 
    idx_scan DESC;

-- ============================================================================
-- 9. RECENTLY CREATED INDEXES
-- ============================================================================
-- Monitor newly created indexes to ensure they're being used
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM 
    pg_indexes
WHERE 
    schemaname = 'public'
    AND indexname LIKE 'idx_%'
ORDER BY 
    indexname;

-- ============================================================================
-- 10. EMAIL SYSTEM SPECIFIC MONITORING
-- ============================================================================
-- Monitor indexes on email-related tables (high write volume)
SELECT 
    schemaname,
    relname,
    indexrelname,
    idx_scan,
    idx_tup_read,
    idx_tup_fetch,
    pg_size_pretty(pg_relation_size(indexrelid)) AS index_size
FROM 
    pg_stat_user_indexes
WHERE 
    schemaname = 'public'
    AND relname IN ('email_logs', 'email_queue', 'email_templates', 'email_consent_audit')
ORDER BY 
    relname, idx_scan DESC;

-- ============================================================================
-- 11. VALIDATION: CHECK SPECIFIC NEW INDEXES FROM MIGRATION
-- ============================================================================
-- Verify the indexes created in 20260603_add_missing_fk_indexes.sql
SELECT 
    schemaname,
    tablename,
    indexname,
    indexdef
FROM 
    pg_indexes
WHERE 
    schemaname = 'public'
    AND indexname IN (
        'idx_email_logs_queue_id',
        'idx_email_logs_recipient_user_id',
        'idx_email_queue_recipient_user_id',
        'idx_email_consent_audit_user_id',
        'idx_email_suppression_created_by',
        'idx_group_document_pins_pinned_by',
        'idx_group_documents_created_by',
        'idx_group_polls_created_by',
        'idx_company_team_members_invited_by',
        'idx_job_applications_status_changed_by',
        'idx_email_templates_created_by',
        'idx_email_template_versions_changed_by',
        'idx_email_template_versions_template_id',
        'idx_template_approvals_approved_by',
        'idx_template_approvals_requested_by',
        'idx_template_approvals_template_id',
        'idx_applicant_rankings_application_id'
    )
ORDER BY 
    tablename, indexname;

-- ============================================================================
-- 12. WRITE PERFORMANCE IMPACT ASSESSMENT
-- ============================================================================
-- Monitor write performance on tables with new indexes
SELECT 
    schemaname,
    relname,
    n_tup_ins AS inserts,
    n_tup_upd AS updates,
    n_tup_del AS deletes,
    n_tup_hot_upd AS hot_updates,
    seq_scan,
    idx_scan
FROM 
    pg_stat_user_tables
WHERE 
    schemaname = 'public'
    AND relname IN (
        'email_logs',
        'email_queue',
        'group_documents',
        'group_polls',
        'job_applications'
    )
ORDER BY 
    (n_tup_ins + n_tup_upd + n_tup_del) DESC;

-- ============================================================================
-- RECOMMENDATIONS
-- ============================================================================
-- 1. Run query #1 weekly to ensure no new unindexed FKs are introduced
-- 2. Run query #2 monthly to identify unused indexes for potential removal
-- 3. Run query #3 quarterly to monitor index storage growth
-- 4. Run query #5 monthly to identify tables needing additional indexes
-- 5. Run query #10 weekly for email system performance monitoring
-- 6. Run query #11 immediately after migration to verify index creation
-- 7. Run query #12 weekly to monitor write performance impact
-- 8. Consider partial indexes for low-cardinality columns
-- 9. Consider composite indexes for frequently joined column combinations
-- 10. Use CONCURRENTLY for all index creation in production to avoid locking
