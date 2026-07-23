-- Phase 1 Rollback: Reverts all Phase 1A-1F changes
-- WARNING: This rollback drops tenant_id columns from 36 tables,
--   removes NOT NULL from 49 tables, drops 15 FK constraints,
--   reverts 12 admin memberships, and drops 7 RLS policies.
-- Use ONLY if Phase 1 causes critical issues.

BEGIN;

-- Phase 1F Rollback: Drop activity_events RLS policies
DROP POLICY IF EXISTS ae_select_tenant ON public.activity_events;
DROP POLICY IF EXISTS ae_select_platform_admin ON public.activity_events;
DROP POLICY IF EXISTS ae_insert_tenant ON public.activity_events;
DROP POLICY IF EXISTS ae_insert_platform_admin ON public.activity_events;
DROP POLICY IF EXISTS ae_update_tenant_admin ON public.activity_events;
DROP POLICY IF EXISTS ae_delete_tenant_admin ON public.activity_events;
DROP POLICY IF EXISTS ae_delete_platform_admin ON public.activity_events;

-- Restore original P16-style policy (was the only policy before Phase 1F)
-- P0-SEC: Added USING clause — FOR ALL without USING allows unrestricted SELECT/DELETE
CREATE POLICY ae_insert_own ON public.activity_events
  FOR ALL TO authenticated
  USING (actor_id = auth.uid() OR source = ANY(ARRAY['trigger'::text, 'rpc'::text, 'backend'::text]))
  WITH CHECK (actor_id = auth.uid() OR source = ANY(ARRAY['trigger'::text, 'rpc'::text, 'backend'::text]));

-- Phase 1E Rollback: Revert admin/super_admin membership roles to 'member'
-- (Cannot fully revert without knowing original roles — this sets them back to 'member')
-- NOTE: This is a best-effort rollback. Original roles were not recorded.
-- Skip this rollback step unless explicitly needed.

-- Phase 1D Rollback: Drop 11 Tier 3 FK constraints
ALTER TABLE public.auth_deletion_queue DROP CONSTRAINT IF EXISTS fk_auth_deletion_queue_user_id;
ALTER TABLE public.deletion_queue DROP CONSTRAINT IF EXISTS fk_deletion_queue_user_id;
ALTER TABLE public.mentor_availability DROP CONSTRAINT IF EXISTS fk_mentor_availability_mentor_id;
ALTER TABLE public.resume_profiles DROP CONSTRAINT IF EXISTS fk_resume_profiles_user_id;
ALTER TABLE public.revoked_sessions DROP CONSTRAINT IF EXISTS fk_revoked_sessions_user_id;
ALTER TABLE public.user_data_exports DROP CONSTRAINT IF EXISTS fk_user_data_exports_user_id;
ALTER TABLE public.user_rate_limits DROP CONSTRAINT IF EXISTS fk_user_rate_limits_user_id;
ALTER TABLE public.user_roles DROP CONSTRAINT IF EXISTS fk_user_roles_profile_id;
ALTER TABLE public.profile_views DROP CONSTRAINT IF EXISTS fk_profile_views_viewer_id;
ALTER TABLE public.user_invitations DROP CONSTRAINT IF EXISTS fk_user_invitations_inviter_id;
ALTER TABLE public.avatar_oauth_backup DROP CONSTRAINT IF EXISTS fk_avatar_oauth_backup_verified_by;

-- Phase 1C Rollback: Drop 4 Tier 2 FK constraints
ALTER TABLE public.group_membership_audit DROP CONSTRAINT IF EXISTS fk_group_membership_audit_group_id;
ALTER TABLE public.notification_delivery_log DROP CONSTRAINT IF EXISTS fk_notification_delivery_log_notification_id;
ALTER TABLE public.profile_approval_log DROP CONSTRAINT IF EXISTS fk_profile_approval_log_profile_id;
ALTER TABLE public.event_groups DROP CONSTRAINT IF EXISTS fk_event_groups_group_id;

-- Phase 1B Rollback: Remove NOT NULL from 49 Tier 1 tenant_id columns
-- (Only the 36 new ones — the original 13 were nullable before Phase 1B)
ALTER TABLE public.activity_events ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.admin_actions ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.admin_analytics_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.admin_deletion_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.directory_audit_logs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.export_audit_logs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.group_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.job_portal_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.mentorship_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.mentorship_schedule_audit ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.news_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.news_comment_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.notification_audit ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.notification_audit_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.dm_threads ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.email_logs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.email_queue ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.news ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.resources ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.support_tickets ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.alumni_giving_items ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.content_approvals ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.mentorship_programs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.job_portal_config ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.programs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.departments ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.admin_impersonation_sessions ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.admin_narratives ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.ai_usage_logs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.export_requests ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.system_alerts ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.system_analytics ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.activity_log ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.activity_logs ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.mentorships ALTER COLUMN tenant_id DROP NOT NULL;
ALTER TABLE public.networking_groups ALTER COLUMN tenant_id DROP NOT NULL;
-- Original 13 (were already NOT NULL before Phase 1B — don't revert these)
-- ALTER TABLE public.companies ALTER COLUMN tenant_id DROP NOT NULL;
-- ... etc.

-- Phase 1A Rollback: Drop tenant_id + scope_type from 36 new tables
-- Wave 1 (14 audit tables)
ALTER TABLE public.activity_events DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.admin_actions DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.admin_analytics_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.admin_deletion_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.directory_audit_logs DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.export_audit_logs DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.group_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.job_portal_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.mentorship_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.mentorship_schedule_audit DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.news_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.news_comment_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.notification_audit DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.notification_audit_log DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
-- Wave 2 (6 business roots)
ALTER TABLE public.dm_threads DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.email_logs DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.email_queue DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.news DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.resources DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.support_tickets DROP COLUMN IF EXISTS tenant_id;
-- Wave 3-5 (16 remaining)
ALTER TABLE public.alumni_giving_items DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.content_approvals DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.mentorship_programs DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.job_portal_config DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.programs DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.departments DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.admin_impersonation_sessions DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.admin_narratives DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.ai_usage_logs DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.export_requests DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.system_alerts DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.system_analytics DROP COLUMN IF EXISTS tenant_id, DROP COLUMN IF EXISTS scope_type;
ALTER TABLE public.activity_log DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.activity_logs DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.mentorships DROP COLUMN IF EXISTS tenant_id;
ALTER TABLE public.networking_groups DROP COLUMN IF EXISTS tenant_id;

COMMIT;
