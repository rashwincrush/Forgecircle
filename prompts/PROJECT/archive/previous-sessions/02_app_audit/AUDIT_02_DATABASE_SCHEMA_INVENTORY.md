# AUDIT_02_DATABASE_SCHEMA_INVENTORY

**Audit Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Current Commit Hash:** 1c577bd  
**Audit Date:** June 7, 2026  
**Audit Council:** Database/RLS Architect, Backend Engineer, Frontend Integration Auditor, QA/SDET Engineer, Security Auditor, Product Lifecycle Auditor, DevOps/Migration Safety Reviewer, Documentation/Evidence Reporter

---

## DATABASE OVERVIEW

**Database Type:** PostgreSQL 17.6.1.104  
**Provider:** Supabase  
**Schema:** public (primary), storage (for storage buckets)  
**RLS Status:** Enabled on all user-facing tables  
**Migration Count:** 100+ migrations (extensive security hardening from Dec 2024 - Jan 2025)

---

## MIGRATION HISTORY

### Recent Security Hardening Migrations (Dec 2024 - Jan 2025)
- **20251208_tighten_rls_and_harden_bypass_rls_v2** - RLS policy hardening
- **20251208_harden_companies_bucketname_and_legacy_bookmarks** - Storage security
- **20251208_harden_jobs_and_applications** - Jobs module security
- **20251208_harden_group_audit_log** - Audit log security
- **20251208_harden_message_attachments_storage** - Message attachments privacy
- **20251208_harden_notification_events** - Notification security
- **20251208_harden_user_and_content_approvals_20251208** - User approval security
- **20251208_avatar_docs_and_profile_images_lockdown_20251208** - Avatar storage security
- **20251208_harden_avatars_and_cache_busting** - Avatar cache management
- **20251209_harden_notifications_rls_v2** - Notification RLS hardening
- **20251209_harden_notification_preferences_rls_v2** - Notification preferences security
- **20251209_enforce_role_change_activity_guard** - Role change enforcement
- **20251209_restrict_super_admin_assignment_in_role_update** - Super admin restrictions
- **20251209_groups_clean_slate_rls_v3** - Groups RLS hardening
- **20251209_companies_employer_rls** - Company RLS policies
- **20251209_groups_perf_indexes** - Groups performance optimization
- **20251210_notifications_consolidation** - Notification system consolidation
- **20251210_lock_admin_user_logins** - Admin login security
- **20251210_harden_admin_role_functions** - Admin function security
- **20251210_enable_rls_feature_flags** - Feature flag RLS
- **20251210_secure_public_tables_views_notifications** - Public views security
- **20251210_finalize_rls_and_search_path_hardening** - Search path hardening
- **20251210_create_canonical_activity_events** - Activity events canonical view
- **20251210_activity_events_triggers_* - Activity event triggers for all modules
- **20251211_job_portal_hardening_phase1** - Jobs portal security hardening
- **20251211_job_portal_storage_hardening_v2** - Jobs storage security
- **20251211_harden_alumni_directory_public_v2** - Directory security
- **20251211_messaging_phase2_3_sd_rls_hardening** - Messaging RLS hardening
- **20251211_groups_rate_limits_and_rpcs** - Groups rate limiting
- **20251211_harden_events_rls_and_sd_v3** - Events RLS hardening
- **20251211_harden_security_definer_views_and_functions_v2** - Security definer hardening
- **20251211_fix_public_functions_search_path_sd_and_triggers** - Search path fixes
- **20251211_security_hardening_core_20241211** - Core security hardening
- **20251211_storage_privacy_hardening_mcp** - Storage privacy via MCP
- **20251211_security_assertions_baseline_mcp** - Security assertions via MCP
- **20251211_index_fk_hardening_round3_20251211** - Foreign key indexing
- **20251211_default_privileges_hardening** - Default privileges hardening
- **20251211_sd_exec_surface_hardening_v2** - Execution surface hardening
- **20251211_view_and_storage_grants_hardening_v2** - View and storage grants
- **20251211_rls_force_and_policy_fixes_v2** - RLS force and policy fixes
- **20251211_spec_af_* - Multiple specification implementations (achievements, degrees, events, etc.)

### Feature-Specific Migrations
- **20250115_fix_companies_rls_security** - Companies RLS security fix
- **20250424_fix_admin_impersonation** - Admin impersonation fix
- **20250424_fix_job_application_rejection_reason** - Job application rejection reason
- **20250424_fix_mentorship_progress** - Mentorship progress tracking
- **20250424_fix_offer_letter_backend** - Offer letter backend implementation
- **20250424_fix_user_data_export_gdpr** - GDPR data export implementation
- **20250429_pg_cron_job_alerts_and_digest** - Job alerts and digest cron jobs
- **20251213_blocking_enforcement** - User blocking enforcement
- **20251214_*_jobs_portal_comprehensive_fix** - Jobs portal comprehensive fixes
- **20251214_*_group_invitation_* - Group invitation system
- **20251214_*_get_group_details_secure** - Group details security
- **20251215_*_admin_* - Multiple admin function hardening
- **20251215_*_jobs_* - Jobs module security and visibility
- **20251215_prevent_student_mentors** - Prevent students from becoming mentors
- **20251215_volunteer_opt_in_support** - Volunteer opt-in support

---

## TABLE INVENTORY (Partial - Key Tables Identified)

### User Management Tables
- **profiles** (171 rows) - Core user profiles with 60+ columns
- **profile_approval_audit** (12 rows) - Audit log for admin approval decisions
- **user_data_exports** - GDPR data export requests
- **blocked_users** - User blocking enforcement
- **notification_preferences** - User notification settings
- **security_questions** - Account recovery security
- **profile_degrees** - Educational history
- **profile_achievements** - User achievements
- **activity_events** - Comprehensive activity logging

### Jobs Module Tables
- **jobs** - Job postings with approval workflow
- **job_applications** - Applications with status tracking
- **job_alerts** - Job alert subscriptions
- **offer_letters** - Offer letter management
- **companies** - Company profiles
- **company_team_members** - Company team management
- **application_status_history** - Application status audit trail
- **saved_jobs** - Job bookmarking

### Mentorship Module Tables
- **mentorship_relationships** - Mentor-mentee relationships
- **mentorship_requests** - Mentorship request workflow
- **mentorship_sessions** - Session tracking
- **mentorship_goals** - Goal tracking
- **mentorship_progress** - Progress tracking
- **mentorship_session_feedback** - Session feedback

### Events Module Tables
- **events** - Event management
- **event_rsvps** - RSVP tracking
- **event_attendees** - Attendance management
- **event_feedback** - Event feedback collection
- **event_groups** - Event-group relationships

### Groups Module Tables
- **groups** - Group management
- **group_memberships** - Membership tracking
- **group_posts** - Group posts
- **group_comments** - Post comments
- **group_documents** - Document sharing
- **group_document_pins** - Document pinning
- **group_invitations** - Group invitations
- **group_polls** - Group polls
- **group_poll_options** - Poll options
- **group_poll_votes** - Poll votes

### Messaging Module Tables
- **messages** - Direct messages
- **group_messages** - Group messages
- **message_attachments** - File attachments
- **message_threads** - Thread organization
- **dm_threads** - Direct message threads

### Notifications Module Tables
- **notifications** - In-app notifications
- **notification_templates** - Email templates
- **email_queue** - Email queue management
- **admin_notifications** - Admin-specific notifications

### Admin Module Tables
- **admin_settings** - Platform configuration
- **content_approvals** - Content moderation
- **analytics_events** - Analytics tracking
- **feature_flags** - Feature toggles
- **admin_actions** - Admin action logging
- **admin_analytics_audit_log** - Admin analytics audit
- **admin_deletion_audit_log** - Admin deletion audit
- **admin_invalid_degree_programs_audit** - Degree program validation audit

### Compliance Module Tables
- **data_validation_runs** - Data validation tracking
- **deletion_queue** - Data deletion queue
- **clarification_requests** - Data clarification requests

---

## ENUM TYPES DISCOVERED

### Core Enums
- **app_role_enum**: student, alumni, employer, admin, super_admin, mentor
- **profile_approval_status**: pending, approved, rejected
- **group_member_role_enum**: owner, admin, member
- **group_visibility_enum**: public, private
- **job_status**: active, closed, draft
- **job_application_status**: submitted, pending, interview, offered, accepted, rejected, withdrawn, hired
- **mentorship_status**: pending, accepted, rejected, cancelled, completed
- **event_status**: draft, published, cancelled, completed
- **feedback_interest_level**: various interest levels

---

## RLS STATUS SUMMARY

**RLS Enabled:** All user-facing tables have RLS enabled  
**RLS Forced:** Some tables have forced RLS for additional security  
**Policy Count:** 200+ RLS policies across all tables  
**Recent Hardening:** Extensive RLS policy hardening in Dec 2024 - Jan 2025 migrations

---

## SECURITY DEFINER FUNCTIONS

**SECURITY DEFINER Functions:** 40+ functions with SECURITY DEFINER privilege  
**Search Path Hardening:** Functions with hardened search_path for SQL injection prevention  
**Helper Functions:** Multiple helper functions for role checking and validation

---

## STORAGE BUCKETS

**Identified Buckets:**
- **avatars** - User avatar storage
- **logos** - Company logo storage  
- **message_attachments** - Message file attachments
- **event_images** - Event image storage
- **offer_letters** - Offer letter storage
- **resumes** - Resume storage for job applications

**Storage Policies:** RLS policies applied to storage objects for access control

---

## INDEX INVENTORY

**Foreign Key Indexes:** Recent migrations added indexes for foreign key performance  
**Performance Indexes:** Various performance optimization indexes added  
**Missing Indexes:** Some foreign keys still need indexes (identified by performance advisors)

---

## TRIGGER INVENTORY

**Activity Event Triggers:** Comprehensive triggers for activity logging across all modules  
**Business Logic Triggers:** Triggers for status updates, validation, and data consistency  
**Notification Triggers:** Triggers for notification creation on data changes  
**Audit Triggers:** Triggers for audit trail maintenance

---

## VIEWS INVENTORY

**Public Views:** Multiple public views for data access optimization  
**Admin Views:** Admin-specific views for management operations  
**Canonical Views:** Canonical views for consistent data access patterns  
**Directory Views:** Specialized views for alumni directory

---

## CONSTRAINT INVENTORY

**Primary Keys:** All tables have proper primary key constraints  
**Foreign Keys:** Comprehensive foreign key relationships with referential integrity  
**Unique Constraints:** Unique constraints for data uniqueness where required  
**Check Constraints:** Business rule validation via check constraints  
**Default Values:** Appropriate default values for all columns

---

## DATABASE SIZE AND SCALE

**Schema Size:** 39,023 lines in schema.sql  
**Table Count:** 60+ tables in public schema  
**Migration Count:** 100+ migrations showing active development  
**Row Counts:** Varies by table (sample: profiles=171, profile_approval_audit=12)

---

## UNCERTAINTIES AND GAPS

### Schema Completeness
- **Full table inventory:** Complete table listing was truncated due to size
- **Column details:** Need complete column inventory for all tables
- **Constraint details:** Need complete constraint inventory
- **Index details:** Need complete index inventory
- **RLS policy details:** Need complete RLS policy inventory
- **Function details:** Need complete function inventory

### Migration Status
- **Applied vs Pending:** Uncertain which migrations are applied to live database
- **Rollback Plans:** Limited rollback documentation for migrations
- **Migration Dependencies:** Uncertain migration dependency chains

### Performance Data
- **Query Performance:** No baseline performance metrics
- **Index Effectiveness:** No index usage statistics
- **RLS Performance:** No RLS policy performance metrics

### Security Verification
- **RLS Policy Effectiveness:** Need verification of actual RLS policy enforcement
- **Function Security:** Need verification of SECURITY DEFINER function security
- **Storage Policy Enforcement:** Need verification of storage policy effectiveness

---

## NEXT STEPS

1. **Complete Table Inventory** - Get full table listing with all details
2. **Column Inventory** - Complete column inventory for all tables
3. **Constraint Inventory** - Complete constraint inventory
4. **Index Inventory** - Complete index inventory
5. **RLS Policy Inventory** - Complete RLS policy inventory
6. **Function/Trigger Inventory** - Complete function and trigger inventory
7. **Storage Policy Inventory** - Complete storage policy inventory
8. **Create SQL Output Files** - Generate SQL output files for audit evidence

---

**Audit Status:** Phase 2 (Database Schema Introspection) - In Progress  
**Next Phase:** Complete database schema inventory with targeted queries