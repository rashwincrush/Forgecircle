-- Alumni Standalone Database Schema Audit
-- Project: sjksibkuxvduuuvakwqx
-- Generated: 2025-06-05
-- Total Tables: 119
-- Schema: public

-- ============================================================================
-- TABLE: profiles (158 rows)
-- ============================================================================
-- Core user profile table - central identity table
CREATE TABLE IF NOT EXISTS public.profiles (
    id UUID PRIMARY KEY,
    email TEXT NOT NULL CHECK (email = lower(email)),
    first_name TEXT CHECK (first_name IS NULL OR length(btrim(first_name)) >= 1 AND length(btrim(first_name)) <= 100),
    last_name TEXT CHECK (last_name IS NULL OR length(btrim(last_name)) >= 1 AND length(btrim(last_name)) <= 100),
    full_name TEXT,
    avatar_url TEXT CHECK (avatar_url IS NULL OR avatar_url ~ '^https?://.+' AND length(avatar_url) <= 2048),
    graduation_year INTEGER,
    degree TEXT,
    major TEXT,
    current_company TEXT,
    current_position TEXT,
    location TEXT,
    bio TEXT,
    linkedin_url TEXT,
    twitter_url TEXT,
    website_url TEXT,
    is_verified BOOLEAN DEFAULT false,
    is_mentor BOOLEAN DEFAULT false,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    mentor_availability TEXT,
    mentor_topics TEXT[],
    mentor_status TEXT DEFAULT 'pending' CHECK (mentor_status = ANY (ARRAY['pending', 'approved', 'rejected'])),
    mentee_status TEXT DEFAULT 'pending' CHECK (mentee_status = ANY (ARRAY['pending', 'approved', 'rejected'])),
    alumni_verification_status TEXT DEFAULT 'pending' CHECK (alumni_verification_status = ANY (ARRAY['pending', 'approved', 'rejected'])),
    verification_document_url TEXT,
    verification_notes TEXT,
    verification_reviewed_by UUID,
    verification_reviewed_at TIMESTAMPTZ,
    department TEXT,
    phone TEXT CHECK (phone ~ '^\+?[0-9]{7,15}$'),
    facebook_id TEXT,
    skills JSONB DEFAULT '[]'::jsonb CHECK (skills IS NULL OR jsonb_typeof(skills) = 'array'),
    account_type TEXT,
    student_id TEXT,
    is_employer BOOLEAN DEFAULT false,
    company_name TEXT,
    company_website TEXT,
    industry TEXT,
    phone_number TEXT,
    is_admin BOOLEAN DEFAULT false,
    role app_role_enum DEFAULT 'alumni' CHECK (role = ANY (ARRAY['student', 'alumni', 'employer', 'admin', 'super_admin'])),
    job_title TEXT,
    years_experience INTEGER,
    current_location TEXT,
    degree_program TEXT,
    current_job_title TEXT,
    major_specialization TEXT,
    biography TEXT,
    privacy_level TEXT DEFAULT 'public',
    is_online BOOLEAN DEFAULT false,
    last_seen TIMESTAMPTZ,
    username TEXT,
    about TEXT,
    headline TEXT,
    company TEXT,
    experience TEXT,
    specialization TEXT,
    achievements JSONB DEFAULT '[]'::jsonb CHECK (achievements IS NULL OR jsonb_typeof(achievements) = 'array'),
    interests JSONB DEFAULT '[]'::jsonb CHECK (interests IS NULL OR jsonb_typeof(interests) = 'array'),
    languages TEXT[] DEFAULT '{}',
    social_links JSONB DEFAULT '{}'::jsonb,
    is_deleted BOOLEAN DEFAULT false,
    deleted_at TIMESTAMPTZ,
    is_blocked BOOLEAN DEFAULT false,
    blocked_at TIMESTAMPTZ,
    blocked_by UUID,
    block_reason TEXT,
    approval_status profile_approval_status DEFAULT 'pending',
    is_approved BOOLEAN DEFAULT false,
    approved_at TIMESTAMPTZ,
    approved_by UUID,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    college_id TEXT,
    college_name TEXT,
    batch_year INTEGER,
    degree_id UUID REFERENCES degree_programs(id),
    department_id UUID REFERENCES departments(id),
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: jobs (26 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.jobs (
    id UUID PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT NOT NULL,
    company_id UUID REFERENCES companies(id),
    posted_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    location TEXT,
    job_type TEXT,
    salary_range TEXT,
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    deleted_at TIMESTAMPTZ,
    is_approved BOOLEAN DEFAULT false,
    approved_at TIMESTAMPTZ,
    approved_by UUID,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    application_deadline TIMESTAMPTZ,
    skills_required TEXT[],
    experience_level TEXT,
    remote_allowed BOOLEAN DEFAULT false,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: job_applications (40 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.job_applications (
    id UUID PRIMARY KEY,
    job_id UUID REFERENCES jobs(id),
    applicant_id UUID REFERENCES profiles(id),
    status TEXT DEFAULT 'pending',
    applied_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    cover_letter TEXT,
    resume_url TEXT,
    is_withdrawn BOOLEAN DEFAULT false,
    withdrawn_at TIMESTAMPTZ,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    offer_status TEXT,
    offer_letter_id UUID REFERENCES offer_letters(id),
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: events (1 row)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.events (
    id UUID PRIMARY KEY,
    title TEXT NOT NULL,
    description TEXT,
    event_date TIMESTAMPTZ,
    location TEXT,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    max_attendees INTEGER,
    current_attendees INTEGER DEFAULT 0,
    event_type TEXT,
    is_approved BOOLEAN DEFAULT false,
    approved_at TIMESTAMPTZ,
    approved_by UUID,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    reminder_sent BOOLEAN DEFAULT false,
    reminder_sent_at TIMESTAMPTZ,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: groups (1 row)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.groups (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    description TEXT,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    is_private BOOLEAN DEFAULT false,
    member_count INTEGER DEFAULT 0,
    group_type TEXT,
    is_approved BOOLEAN DEFAULT false,
    approved_at TIMESTAMPTZ,
    approved_by UUID,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    invitation_tracking_enabled BOOLEAN DEFAULT false,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: mentorship_relationships (1 row)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_relationships (
    id UUID PRIMARY KEY,
    mentor_id UUID REFERENCES profiles(id),
    mentee_id UUID REFERENCES profiles(id),
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    request_id UUID REFERENCES mentorship_requests(id),
    start_date TIMESTAMPTZ,
    end_date TIMESTAMPTZ,
    goals TEXT,
    meeting_frequency TEXT,
    is_active BOOLEAN DEFAULT true,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: mentorship_requests (2 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.mentorship_requests (
    id UUID PRIMARY KEY,
    mentor_id UUID REFERENCES profiles(id),
    mentee_id UUID REFERENCES profiles(id),
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    message TEXT,
    goals TEXT,
    meeting_frequency TEXT,
    is_withdrawn BOOLEAN DEFAULT false,
    withdrawn_at TIMESTAMPTZ,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: connections (13 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.connections (
    id UUID PRIMARY KEY,
    requester_id UUID REFERENCES profiles(id),
    receiver_id UUID REFERENCES profiles(id),
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_blocked BOOLEAN DEFAULT false,
    blocked_by UUID,
    blocked_at TIMESTAMPTZ,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: notifications (556 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.notifications (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES profiles(id),
    type TEXT NOT NULL,
    title TEXT,
    message TEXT,
    data JSONB,
    is_read BOOLEAN DEFAULT false,
    read_at TIMESTAMPTZ,
    created_at TIMESTAMPTZ DEFAULT now(),
    expires_at TIMESTAMPTZ,
    action_url TEXT,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: dm_threads (17 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.dm_threads (
    id UUID PRIMARY KEY,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    context_type TEXT,
    context_id UUID,
    last_message_at TIMESTAMPTZ,
    last_message_excerpt TEXT,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: dm_participants (34 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.dm_participants (
    id UUID PRIMARY KEY,
    thread_id UUID REFERENCES dm_threads(id),
    user_id UUID REFERENCES profiles(id),
    joined_at TIMESTAMPTZ DEFAULT now(),
    left_at TIMESTAMPTZ,
    is_active BOOLEAN DEFAULT true,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: companies (7 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.companies (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    website TEXT,
    industry TEXT,
    description TEXT,
    logo_url TEXT,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    is_deleted BOOLEAN DEFAULT false,
    is_approved BOOLEAN DEFAULT false,
    approved_at TIMESTAMPTZ,
    approved_by UUID,
    rejection_reason TEXT,
    rejected_at TIMESTAMPTZ,
    rejected_by UUID,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: email_queue (671 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.email_queue (
    id UUID PRIMARY KEY,
    template_id UUID REFERENCES email_templates(id),
    recipient_id UUID REFERENCES profiles(id),
    recipient_email TEXT,
    subject TEXT,
    body TEXT,
    status TEXT DEFAULT 'pending',
    created_at TIMESTAMPTZ DEFAULT now(),
    sent_at TIMESTAMPTZ,
    error_message TEXT,
    retry_count INTEGER DEFAULT 0,
    max_retries INTEGER DEFAULT 3,
    scheduled_for TIMESTAMPTZ,
    metadata JSONB,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: email_templates (39 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.email_templates (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    subject TEXT NOT NULL,
    body TEXT NOT NULL,
    description TEXT,
    is_active BOOLEAN DEFAULT true,
    created_by UUID REFERENCES profiles(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    notification_type TEXT,
    template_type TEXT,
    version INTEGER DEFAULT 1,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: departments (89 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.departments (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    code TEXT,
    description TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: degree_programs (11 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.degree_programs (
    id UUID PRIMARY KEY,
    name TEXT NOT NULL,
    code TEXT,
    description TEXT,
    department_id UUID REFERENCES departments(id),
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    is_active BOOLEAN DEFAULT true,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: degrees (12 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.degrees (
    id UUID PRIMARY KEY,
    profile_id UUID REFERENCES profiles(id),
    degree_program_id UUID REFERENCES degree_programs(id),
    graduation_year INTEGER,
    institution TEXT,
    major TEXT,
    gpa TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    updated_at TIMESTAMPTZ DEFAULT now(),
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: user_activity_logs (149 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.user_activity_logs (
    id UUID PRIMARY KEY,
    user_id UUID REFERENCES profiles(id),
    action TEXT NOT NULL,
    entity_type TEXT,
    entity_id UUID,
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT now(),
    ip_address TEXT,
    user_agent TEXT,
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: admin_actions (222 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.admin_actions (
    id UUID PRIMARY KEY,
    admin_id UUID REFERENCES profiles(id),
    action TEXT NOT NULL,
    entity_type TEXT,
    entity_id UUID,
    metadata JSONB,
    created_at TIMESTAMPTZ DEFAULT now(),
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: activity_events (778 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.activity_events (
    id UUID PRIMARY KEY,
    actor_id UUID REFERENCES profiles(id),
    action TEXT NOT NULL,
    entity_type TEXT,
    entity_id UUID,
    metadata JSONB,
    source TEXT,
    created_at TIMESTAMPTZ DEFAULT now(),
    e2e_run_id TEXT
);

-- ============================================================================
-- TABLE: profile_approval_audit (12 rows)
-- ============================================================================
CREATE TABLE IF NOT EXISTS public.profile_approval_audit (
    id UUID PRIMARY KEY,
    profile_id UUID REFERENCES profiles(id),
    admin_id UUID REFERENCES profiles(id),
    old_approval_status profile_approval_status,
    new_approval_status profile_approval_status,
    old_is_approved BOOLEAN,
    new_is_approved BOOLEAN,
    old_alumni_verification_status TEXT,
    new_alumni_verification_status TEXT,
    decision TEXT CHECK (decision = ANY (ARRAY['approve', 'reject', 'block', 'unblock', 'deactivate', 'reactivate'])),
    notes TEXT,
    created_at TIMESTAMPTZ DEFAULT now()
);

-- ============================================================================
-- ADDITIONAL TABLES (0-50 rows each)
-- ============================================================================
-- achievements (0 rows) - User achievements
-- activity_log (182 rows) - Legacy activity log
-- activity_logs (0 rows) - Alternative activity log
-- admin_analytics_audit_log (0 rows) - Admin analytics audit
-- admin_deletion_audit_log (0 rows) - Deletion audit
-- admin_impersonation_sessions (0 rows) - Admin impersonation tracking
-- admin_invalid_degree_programs_audit (5 rows) - Invalid degree audit
-- admin_narratives (1 row) - College narratives
-- admin_notifications (30 rows) - Admin notifications
-- ai_usage_logs (2 rows) - AI feature usage
-- alert_transition_suggestions (0 rows) - Job alert suggestions
-- application_insights (0 rows) - Job application insights
-- auth_config (6 rows) - Authentication configuration
-- avatar_oauth_backup (35 rows) - Avatar OAuth backup
-- avatar_upload_log (14 rows) - Avatar upload tracking
-- blocked_user_actions_log (0 rows) - Blocked user actions
-- calendar_consent_audit (0 rows) - Calendar consent audit
-- clarification_requests (0 rows) - Data clarification requests
-- company_team_members (0 rows) - Company team members
-- content_approvals (0 rows) - Content approval workflow
-- content_moderation (0 rows) - Content moderation
-- conversation_members (0 rows) - Conversation members
-- conversation_participants (2 rows) - Conversation participants
-- conversations (1 row) - Conversations
-- csv_import_history (21 rows) - CSV import tracking
-- data_validation_runs (0 rows) - Data validation runs
-- deletion_queue (0 rows) - Deletion queue
-- dm_messages (0 rows) - Direct messages
-- education_history (0 rows) - Education history
-- email_consent_audit (0 rows) - Email consent audit
-- email_logs (2 rows) - Email logs
-- email_preferences (7 rows) - Email preferences
-- email_rate_limits (0 rows) - Email rate limiting
-- email_suppression (0 rows) - Email suppression list
-- email_template_versions (0 rows) - Email template versions
-- email_webhook_events (0 rows) - Email webhook events
-- event_attendees (0 rows) - Event attendees
-- event_feedback (0 rows) - Event feedback
-- event_groups (0 rows) - Event groups
-- event_rsvps (0 rows) - Event RSVPs
-- feature_flags (0 rows) - Feature flags
-- group_audit_log (26 rows) - Group audit log
-- group_comments (2 rows) - Group comments
-- group_document_pins (0 rows) - Group document pins
-- group_documents (0 rows) - Group documents
-- group_invitations (0 rows) - Group invitations
-- group_members (0 rows) - Group members
-- group_membership_audit (0 rows) - Group membership audit
-- group_memberships (0 rows) - Group memberships
-- group_poll_options (0 rows) - Group poll options
-- group_poll_votes (0 rows) - Group poll votes
-- group_polls (0 rows) - Group polls
-- group_post_reports (0 rows) - Group post reports
-- group_posts (2 rows) - Group posts
-- group_rate_limits (18 rows) - Group rate limiting
-- job_alert_matches (0 rows) - Job alert matching
-- job_alerts (6 rows) - Job alerts
-- job_application_audit (0 rows) - Job application audit
-- job_bookmarks (0 rows) - Job bookmarks
-- job_offer_responses (0 rows) - Job offer responses
-- mentee_profiles (0 rows) - Mentee profiles
-- mentees (0 rows) - Mentees
-- mentor_availability (0 rows) - Mentor availability
-- mentor_calendar_auth (0 rows) - Mentor calendar OAuth
-- mentor_profiles (0 rows) - Mentor profiles
-- mentors (5 rows) - Mentors
-- mentorship_appointments (0 rows) - Mentorship appointments
-- mentorship_feedback (0 rows) - Mentorship feedback
-- mentorship_goals (0 rows) - Mentorship goals
-- mentorship_messages (0 rows) - Mentorship messages
-- mentorship_plans (0 rows) - Mentorship plans
-- mentorship_programs (0 rows) - Mentorship programs
-- mentorship_progress (0 rows) - Mentorship progress
-- mentorship_schedule_audit (0 rows) - Mentorship schedule audit
-- mentorship_session_feedback (0 rows) - Mentorship session feedback
-- mentorship_sessions (0 rows) - Mentorship sessions
-- mentorships (0 rows) - Mentorships
-- messages (0 rows) - Messages
-- networking_group_members (0 rows) - Networking group members
-- networking_groups (0 rows) - Networking groups
-- notification_audit (128 rows) - Notification audit
-- notification_audit_log (0 rows) - Notification audit log
-- notification_events (0 rows) - Notification events
-- notification_preferences (0 rows) - Notification preferences
-- offer_letters (0 rows) - Job offer letters
-- password_reset_tokens (2 rows) - Password reset tokens
-- permissions (16 rows) - RBAC permissions
-- profile_achievements (4 rows) - Profile achievements
-- profile_approval_log (112 rows) - Profile approval log
-- profile_degrees (13 rows) - Profile degrees
-- programs (16 rows) - Academic programs
-- resources (0 rows) - Resources
-- resume_profiles (0 rows) - Resume profiles
-- role_permissions (53 rows) - Role permissions mapping
-- roles (10 rows) - RBAC roles
-- security_question_attempts (21 rows) - Security question attempts
-- security_questions (0 rows) - Security questions
-- sessions_history (0 rows) - Mentorship session history
-- smtp_settings (0 rows) - SMTP configuration
-- social_links (22 rows) - Social media links
-- system_alerts (0 rows) - System alerts
-- system_analytics (0 rows) - System analytics
-- template_approvals (0 rows) - Template approvals
-- user_data_deletion_requests (0 rows) - GDPR deletion requests
-- user_data_exports (0 rows) - GDPR data exports
-- user_feedback (0 rows) - User feedback
-- user_rate_limits (0 rows) - User rate limiting
-- user_resumes (0 rows) - User resumes
-- user_roles (147 rows) - User role assignments

-- ============================================================================
-- ENUM TYPES
-- ============================================================================
CREATE TYPE app_role_enum AS ENUM ('student', 'alumni', 'employer', 'admin', 'super_admin', 'mentor');
CREATE TYPE profile_approval_status AS ENUM ('pending', 'approved', 'rejected');

-- ============================================================================
-- RLS STATUS
-- ============================================================================
-- All 119 tables have RLS ENABLED
-- Total RLS policies: 400+ (see rls_policies_matrix.md for details)
