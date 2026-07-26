-- 023_domain_tables_missing.sql
-- Auto-generated target-schema tables for public tables missing in forge.
SET search_path = forge, pg_temp;

-- Table: security_question_attempts (source public.security_question_attempts)
DROP TABLE IF EXISTS forge.security_question_attempts;
CREATE TABLE forge.security_question_attempts (LIKE public.security_question_attempts INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.security_question_attempts ADD COLUMN tenant_id uuid;
ALTER TABLE forge.security_question_attempts ADD PRIMARY KEY (id);
ALTER TABLE forge.security_question_attempts ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS security_question_attempts_select ON forge.security_question_attempts;
DROP POLICY IF EXISTS security_question_attempts_write ON forge.security_question_attempts;
CREATE POLICY security_question_attempts_select ON forge.security_question_attempts FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY security_question_attempts_write ON forge.security_question_attempts FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.security_question_attempts ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.security_question_attempts TO authenticated, service_role;

-- Table: security_questions (source public.security_questions)
DROP TABLE IF EXISTS forge.security_questions;
CREATE TABLE forge.security_questions (LIKE public.security_questions INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.security_questions ADD PRIMARY KEY (id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_security_questions_profile_id ON forge.security_questions (profile_id);
ALTER TABLE forge.security_questions ADD CONSTRAINT security_questions_profile_id_fkey FOREIGN KEY (profile_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.security_questions ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS security_questions_select ON forge.security_questions;
DROP POLICY IF EXISTS security_questions_write ON forge.security_questions;
CREATE POLICY security_questions_select ON forge.security_questions FOR SELECT TO authenticated USING (profile_id = (SELECT auth.uid() AS uid));
CREATE POLICY security_questions_write ON forge.security_questions FOR ALL TO authenticated USING (profile_id = (SELECT auth.uid() AS uid)) WITH CHECK (profile_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.security_questions TO authenticated, service_role;

-- Table: sso_provider_configs (source public.sso_provider_configs)
DROP TABLE IF EXISTS forge.sso_provider_configs;
CREATE TABLE forge.sso_provider_configs (LIKE public.sso_provider_configs INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.sso_provider_configs ADD COLUMN tenant_id uuid;
ALTER TABLE forge.sso_provider_configs ADD PRIMARY KEY (id);
ALTER TABLE forge.sso_provider_configs ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS sso_provider_configs_select ON forge.sso_provider_configs;
DROP POLICY IF EXISTS sso_provider_configs_write ON forge.sso_provider_configs;
CREATE POLICY sso_provider_configs_select ON forge.sso_provider_configs FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY sso_provider_configs_write ON forge.sso_provider_configs FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.sso_provider_configs ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.sso_provider_configs TO authenticated, service_role;

-- Table: support_article_feedback (source public.support_article_feedback)
DROP TABLE IF EXISTS forge.support_article_feedback;
CREATE TABLE forge.support_article_feedback (LIKE public.support_article_feedback INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.support_article_feedback ADD PRIMARY KEY (id);
ALTER TABLE forge.support_article_feedback ADD CONSTRAINT support_article_feedback_user_id_fkey FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.support_article_feedback ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS support_article_feedback_select ON forge.support_article_feedback;
DROP POLICY IF EXISTS support_article_feedback_write ON forge.support_article_feedback;
CREATE POLICY support_article_feedback_select ON forge.support_article_feedback FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid() AS uid));
CREATE POLICY support_article_feedback_write ON forge.support_article_feedback FOR ALL TO authenticated USING (user_id = (SELECT auth.uid() AS uid)) WITH CHECK (user_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.support_article_feedback TO authenticated, service_role;

-- Table: support_articles (source public.support_articles)
DROP TABLE IF EXISTS forge.support_articles;
CREATE TABLE forge.support_articles (LIKE public.support_articles INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.support_articles ADD COLUMN tenant_id uuid;
ALTER TABLE forge.support_articles ADD PRIMARY KEY (id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_support_articles_slug ON forge.support_articles (slug);
ALTER TABLE forge.support_articles ADD CONSTRAINT support_articles_created_by_fkey FOREIGN KEY (created_by) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.support_articles ADD CONSTRAINT support_articles_updated_by_fkey FOREIGN KEY (updated_by) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.support_articles ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS support_articles_select ON forge.support_articles;
DROP POLICY IF EXISTS support_articles_write ON forge.support_articles;
CREATE POLICY support_articles_select ON forge.support_articles FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY support_articles_write ON forge.support_articles FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.support_articles ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.support_articles TO authenticated, service_role;

-- Table: support_ticket_status_history (source public.support_ticket_status_history)
DROP TABLE IF EXISTS forge.support_ticket_status_history;
CREATE TABLE forge.support_ticket_status_history (LIKE public.support_ticket_status_history INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.support_ticket_status_history ADD COLUMN tenant_id uuid;
ALTER TABLE forge.support_ticket_status_history ADD PRIMARY KEY (id);
ALTER TABLE forge.support_ticket_status_history ADD CONSTRAINT support_ticket_status_history_changed_by_fkey FOREIGN KEY (changed_by) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.support_ticket_status_history ADD CONSTRAINT support_ticket_status_history_ticket_id_fkey FOREIGN KEY (ticket_id) REFERENCES forge.support_tickets(id) ON DELETE CASCADE;
ALTER TABLE forge.support_ticket_status_history ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS support_ticket_status_history_select ON forge.support_ticket_status_history;
DROP POLICY IF EXISTS support_ticket_status_history_write ON forge.support_ticket_status_history;
CREATE POLICY support_ticket_status_history_select ON forge.support_ticket_status_history FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY support_ticket_status_history_write ON forge.support_ticket_status_history FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.support_ticket_status_history ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.support_ticket_status_history TO authenticated, service_role;

-- Table: telegram_verification_tokens (source public.telegram_verification_tokens)
DROP TABLE IF EXISTS forge.telegram_verification_tokens;
CREATE TABLE forge.telegram_verification_tokens (LIKE public.telegram_verification_tokens INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.telegram_verification_tokens ADD PRIMARY KEY (token);
ALTER TABLE forge.telegram_verification_tokens ADD CONSTRAINT telegram_verification_tokens_user_id_fkey FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.telegram_verification_tokens ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS telegram_verification_tokens_select ON forge.telegram_verification_tokens;
DROP POLICY IF EXISTS telegram_verification_tokens_write ON forge.telegram_verification_tokens;
CREATE POLICY telegram_verification_tokens_select ON forge.telegram_verification_tokens FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid() AS uid));
CREATE POLICY telegram_verification_tokens_write ON forge.telegram_verification_tokens FOR ALL TO authenticated USING (user_id = (SELECT auth.uid() AS uid)) WITH CHECK (user_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.telegram_verification_tokens TO authenticated, service_role;

-- Table: tenant_feature_flags (source public.tenant_feature_flags)
DROP TABLE IF EXISTS forge.tenant_feature_flags;
CREATE TABLE forge.tenant_feature_flags (LIKE public.tenant_feature_flags INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.tenant_feature_flags ADD PRIMARY KEY (id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_tenant_feature_flags_tenant_id_flag_key ON forge.tenant_feature_flags (tenant_id, flag_key);
ALTER TABLE forge.tenant_feature_flags ADD CONSTRAINT tenant_feature_flags_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES forge.tenants(id) ON DELETE CASCADE;
ALTER TABLE forge.tenant_feature_flags ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS tenant_feature_flags_select ON forge.tenant_feature_flags;
DROP POLICY IF EXISTS tenant_feature_flags_write ON forge.tenant_feature_flags;
CREATE POLICY tenant_feature_flags_select ON forge.tenant_feature_flags FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY tenant_feature_flags_write ON forge.tenant_feature_flags FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.tenant_feature_flags ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.tenant_feature_flags TO authenticated, service_role;

-- Table: tenant_invitations (source public.tenant_invitations)
DROP TABLE IF EXISTS forge.tenant_invitations;
CREATE TABLE forge.tenant_invitations (LIKE public.tenant_invitations INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.tenant_invitations ADD PRIMARY KEY (id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_tenant_invitations_tenant_id_email_status ON forge.tenant_invitations (tenant_id, email, status);
CREATE UNIQUE INDEX IF NOT EXISTS ux_tenant_invitations_token ON forge.tenant_invitations (token);
ALTER TABLE forge.tenant_invitations ADD CONSTRAINT tenant_invitations_invited_by_fkey FOREIGN KEY (invited_by) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.tenant_invitations ADD CONSTRAINT tenant_invitations_tenant_id_fkey FOREIGN KEY (tenant_id) REFERENCES forge.tenants(id) ON DELETE CASCADE;
ALTER TABLE forge.tenant_invitations ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS tenant_invitations_select ON forge.tenant_invitations;
DROP POLICY IF EXISTS tenant_invitations_write ON forge.tenant_invitations;
CREATE POLICY tenant_invitations_select ON forge.tenant_invitations FOR SELECT TO authenticated USING ((tenant_id IS NOT NULL AND forge.fc_tenant_visible(tenant_id)) OR forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
CREATE POLICY tenant_invitations_write ON forge.tenant_invitations FOR ALL TO authenticated USING (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage')) WITH CHECK (forge.has_tenant_permission(tenant_id, 'tenant.members.manage') OR forge.has_platform_permission('platform.tenants.manage'));
ALTER TABLE forge.tenant_invitations ALTER COLUMN tenant_id SET NOT NULL;
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.tenant_invitations TO authenticated, service_role;

-- Table: user_2fa_settings (source public.user_2fa_settings)
DROP TABLE IF EXISTS forge.user_2fa_settings;
CREATE TABLE forge.user_2fa_settings (LIKE public.user_2fa_settings INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.user_2fa_settings ADD PRIMARY KEY (id);
CREATE UNIQUE INDEX IF NOT EXISTS ux_user_2fa_settings_user_id ON forge.user_2fa_settings (user_id);
ALTER TABLE forge.user_2fa_settings ADD CONSTRAINT user_2fa_settings_user_id_fkey FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.user_2fa_settings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_2fa_settings_select ON forge.user_2fa_settings;
DROP POLICY IF EXISTS user_2fa_settings_write ON forge.user_2fa_settings;
CREATE POLICY user_2fa_settings_select ON forge.user_2fa_settings FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid() AS uid));
CREATE POLICY user_2fa_settings_write ON forge.user_2fa_settings FOR ALL TO authenticated USING (user_id = (SELECT auth.uid() AS uid)) WITH CHECK (user_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.user_2fa_settings TO authenticated, service_role;

-- Table: user_data_exports (source public.user_data_exports)
DROP TABLE IF EXISTS forge.user_data_exports;
CREATE TABLE forge.user_data_exports (LIKE public.user_data_exports INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.user_data_exports ADD PRIMARY KEY (id);
ALTER TABLE forge.user_data_exports ADD CONSTRAINT user_data_exports_user_id_fkey FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.user_data_exports ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_data_exports_select ON forge.user_data_exports;
DROP POLICY IF EXISTS user_data_exports_write ON forge.user_data_exports;
CREATE POLICY user_data_exports_select ON forge.user_data_exports FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid() AS uid));
CREATE POLICY user_data_exports_write ON forge.user_data_exports FOR ALL TO authenticated USING (user_id = (SELECT auth.uid() AS uid)) WITH CHECK (user_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.user_data_exports TO authenticated, service_role;

-- Table: user_warnings (source public.user_warnings)
DROP TABLE IF EXISTS forge.user_warnings;
CREATE TABLE forge.user_warnings (LIKE public.user_warnings INCLUDING ALL EXCLUDING CONSTRAINTS EXCLUDING INDEXES EXCLUDING IDENTITY);
ALTER TABLE forge.user_warnings ADD PRIMARY KEY (id);
ALTER TABLE forge.user_warnings ADD CONSTRAINT user_warnings_user_id_fkey FOREIGN KEY (user_id) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.user_warnings ADD CONSTRAINT user_warnings_warned_by_fkey FOREIGN KEY (warned_by) REFERENCES forge.profiles(id) ON DELETE CASCADE;
ALTER TABLE forge.user_warnings ENABLE ROW LEVEL SECURITY;
DROP POLICY IF EXISTS user_warnings_select ON forge.user_warnings;
DROP POLICY IF EXISTS user_warnings_write ON forge.user_warnings;
CREATE POLICY user_warnings_select ON forge.user_warnings FOR SELECT TO authenticated USING (user_id = (SELECT auth.uid() AS uid));
CREATE POLICY user_warnings_write ON forge.user_warnings FOR ALL TO authenticated USING (user_id = (SELECT auth.uid() AS uid)) WITH CHECK (user_id = (SELECT auth.uid() AS uid));
GRANT SELECT, INSERT, UPDATE, DELETE ON forge.user_warnings TO authenticated, service_role;

