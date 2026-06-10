-- ============================================================================
-- LOCAL ONLY: Reset UAT Data for Founder Manual Testing
-- Branch: chore/local-production-clone-founder-uat
-- Date: 2026-06-10
-- SAFETY: This script includes an environment guard. It will ABORT if run
--         against production or any non-local database.
-- ============================================================================

-- ── PHASE 10: Environment Guard ─────────────────────────────────────────────
DO $$
DECLARE
  can_reset boolean;
  is_prod boolean;
  env_name text;
BEGIN
  SELECT reset_allowed, is_production, environment
  INTO can_reset, is_prod, env_name
  FROM public.environment_marker
  WHERE id = 1;

  IF env_name IS DISTINCT FROM 'local' THEN
    RAISE EXCEPTION 'RESET BLOCKED: environment is %, expected local', env_name;
  END IF;

  IF is_prod IS DISTINCT FROM false THEN
    RAISE EXCEPTION 'RESET BLOCKED: database is marked production';
  END IF;

  IF can_reset IS DISTINCT FROM true THEN
    RAISE EXCEPTION 'RESET BLOCKED: reset_allowed is not true';
  END IF;
END $$;

-- ── PHASE 11: Delete child / junction tables first (respect FK order) ──────

DELETE FROM public.campaign_contributions;
DELETE FROM public.group_campaigns;
DELETE FROM public.group_poll_votes;
DELETE FROM public.group_poll_options;
DELETE FROM public.group_polls;
DELETE FROM public.group_comments;
DELETE FROM public.group_post_reports;
DELETE FROM public.group_posts;
DELETE FROM public.group_documents;
DELETE FROM public.group_document_pins;
DELETE FROM public.group_invitations;
DELETE FROM public.group_members;
DELETE FROM public.group_membership_audit;
DELETE FROM public.group_moderation_state;
DELETE FROM public.group_rate_limits;
DELETE FROM public.group_audit_log;
DELETE FROM public.groups;
DELETE FROM public.networking_group_members;
DELETE FROM public.networking_groups;

DELETE FROM public.event_payment_records;
DELETE FROM public.event_payment_settings;
DELETE FROM public.event_attendees;
DELETE FROM public.event_rsvps;
DELETE FROM public.event_feedback;
DELETE FROM public.detailed_event_feedback;
DELETE FROM public.event_stats;
DELETE FROM public.event_attendance_counts;
DELETE FROM public.events;
DELETE FROM public.event_groups;

DELETE FROM public.job_applications;
DELETE FROM public.job_bookmarks;
DELETE FROM public.job_alerts;
DELETE FROM public.job_alert_matches;
DELETE FROM public.user_jobs_with_bookmark;
DELETE FROM public.jobs;
DELETE FROM public.job_postings;
DELETE FROM public.job_offer_responses;
DELETE FROM public.offer_letters;

DELETE FROM public.mentorship_sessions;
DELETE FROM public.mentorship_session_feedback;
DELETE FROM public.mentorship_feedback;
DELETE FROM public.mentorship_goals;
DELETE FROM public.mentorship_plans;
DELETE FROM public.mentorship_progress;
DELETE FROM public.mentorship_messages;
DELETE FROM public.mentorship_appointments;
DELETE FROM public.mentorship_schedule_audit;
DELETE FROM public.mentorship_relationships;
DELETE FROM public.mentorship_requests;
DELETE FROM public.mentees;
DELETE FROM public.mentee_profiles;
DELETE FROM public.mentors;
DELETE FROM public.mentor_profiles;
DELETE FROM public.mentor_availability;
DELETE FROM public.mentor_calendar_auth;
DELETE FROM public.mentors_directory;
DELETE FROM public.mentorship_programs;
DELETE FROM public.mentorship_stats;
DELETE FROM public.mentorships;

DELETE FROM public.messages;
DELETE FROM public.conversation_participants;
DELETE FROM public.conversation_members;
DELETE FROM public.conversations;
DELETE FROM public.dm_messages;
DELETE FROM public.dm_participants;
DELETE FROM public.dm_threads;

DELETE FROM public.notifications;
DELETE FROM public.notification_audit;
DELETE FROM public.notification_audit_log;
DELETE FROM public.notification_events;
DELETE FROM public.notification_preferences;
DELETE FROM public.notification_stats;
DELETE FROM public.bell_notifications;
DELETE FROM public.admin_bell_notifications;

DELETE FROM public.content_approvals;
DELETE FROM public.content_moderation;
DELETE FROM public.clarification_requests;
DELETE FROM public.user_feedback;
DELETE FROM public.connections;
DELETE FROM public.user_activity_logs;
DELETE FROM public.activity_events;
DELETE FROM public.activity_logs;
DELETE FROM public.activity_log;
DELETE FROM public.admin_actions;
DELETE FROM public.admin_analytics_audit_log;
DELETE FROM public.admin_deletion_audit_log;
DELETE FROM public.admin_impersonation_sessions;
DELETE FROM public.admin_invalid_degree_programs_audit;
DELETE FROM public.admin_narratives;
DELETE FROM public.admin_notifications;
DELETE FROM public.admin_profile_metrics;
DELETE FROM public.admin_user_logins;
DELETE FROM public.data_validation_runs;
DELETE FROM public.csv_import_history;
DELETE FROM public.user_data_deletion_requests;
DELETE FROM public.user_data_exports;
DELETE FROM public.email_queue;
DELETE FROM public.email_logs;
DELETE FROM public.email_webhook_events;
DELETE FROM public.email_action_tokens;
DELETE FROM public.email_rate_limits;
DELETE FROM public.email_suppression;
DELETE FROM public.password_reset_tokens;
DELETE FROM public.security_question_attempts;
DELETE FROM public.blocked_user_actions_log;
DELETE FROM public.payment_rate_limits;

DELETE FROM public.user_resumes;
DELETE FROM public.resume_profiles;
DELETE FROM public.education_history;
DELETE FROM public.profile_degrees;
DELETE FROM public.profile_education_view;
DELETE FROM public.profile_experience_view;
DELETE FROM public.profile_achievements;
DELETE FROM public.profile_achievements_view;
DELETE FROM public.profile_social_links;
DELETE FROM public.profile_about_view;
DELETE FROM public.social_links;
DELETE FROM public.companies;
DELETE FROM public.company_team_members;
DELETE FROM public.degrees;
DELETE FROM public.degree_programs;
DELETE FROM public.departments;
DELETE FROM public.programs;
DELETE FROM public.resources;
DELETE FROM public.achievements;

-- News and related
DELETE FROM public.news_views;
DELETE FROM public.news;
DELETE FROM public.news_categories;

-- ── Preserve only ashwinproject2024@gmail.com ───────────────────────────────
DELETE FROM public.profiles
WHERE email <> 'ashwinproject2024@gmail.com';

-- Verify preservation
SELECT email, role, approval_status
FROM public.profiles;
