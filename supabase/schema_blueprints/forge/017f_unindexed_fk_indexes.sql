-- 017f_unindexed_fk_indexes.sql
-- Add covering indexes for foreign keys in the forge schema.

SET search_path = forge, public;

CREATE INDEX IF NOT EXISTS idx_admin_actions_actor_id ON forge.admin_actions(actor_id);
CREATE INDEX IF NOT EXISTS idx_admin_actions_tenant_id ON forge.admin_actions(tenant_id);
CREATE INDEX IF NOT EXISTS idx_admin_analytics_audit_log_tenant_id ON forge.admin_analytics_audit_log(tenant_id);
CREATE INDEX IF NOT EXISTS idx_ai_usage_logs_tenant_id ON forge.ai_usage_logs(tenant_id);
CREATE INDEX IF NOT EXISTS idx_content_approvals_creator_id ON forge.content_approvals(creator_id);
CREATE INDEX IF NOT EXISTS idx_content_approvals_reviewer_id ON forge.content_approvals(reviewer_id);
CREATE INDEX IF NOT EXISTS idx_content_moderation_tenant_id ON forge.content_moderation(tenant_id);
CREATE INDEX IF NOT EXISTS idx_feature_permission_requirements_feature_id ON forge.feature_permission_requirements(feature_id);
CREATE INDEX IF NOT EXISTS idx_group_members_group_id ON forge.group_members(group_id);
CREATE INDEX IF NOT EXISTS idx_invitations_tenant_id ON forge.invitations(tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentees_tenant_id ON forge.mentees(tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentors_tenant_id ON forge.mentors(tenant_id);
CREATE INDEX IF NOT EXISTS idx_news_group_id ON forge.news(group_id);
CREATE INDEX IF NOT EXISTS idx_news_categories_tenant_id ON forge.news_categories(tenant_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_parent_id ON forge.news_comments(parent_id);
CREATE INDEX IF NOT EXISTS idx_news_comments_user_id ON forge.news_comments(user_id);
CREATE INDEX IF NOT EXISTS idx_news_views_user_id ON forge.news_views(user_id);
CREATE INDEX IF NOT EXISTS idx_oauth_tokens_user_id ON forge.oauth_tokens(user_id);
CREATE INDEX IF NOT EXISTS idx_rate_limits_tenant_id ON forge.rate_limits(tenant_id);
CREATE INDEX IF NOT EXISTS idx_rate_limits_user_id ON forge.rate_limits(user_id);
CREATE INDEX IF NOT EXISTS idx_role_permissions_role_id ON forge.role_permissions(role_id);
CREATE INDEX IF NOT EXISTS idx_smtp_settings_created_by ON forge.smtp_settings(created_by);
CREATE INDEX IF NOT EXISTS idx_smtp_settings_tenant_id ON forge.smtp_settings(tenant_id);
CREATE INDEX IF NOT EXISTS idx_user_consents_tenant_id ON forge.user_consents(tenant_id);
CREATE INDEX IF NOT EXISTS idx_user_consents_user_id ON forge.user_consents(user_id);
