-- =============================================================================
-- ForgeCircle forge Schema — Module 012: Forge Indexes
-- =============================================================================
-- Date: 2026-07-26
-- Project: PROJ-FORGECIRCLE
-- Mode: Target schema contract (DDL program). Apply only in isolated env.
-- Depends: 000_bootstrap_core.sql,
--          000_rls_baseline.sql,
--          001_module_identity_admin.sql,
--          002_module_alumni_directory.sql,
--          003_module_groups_community.sql,
--          004_module_events.sql,
--          005_module_jobs_placements.sql,
--          006_module_mentorship.sql,
--          007_module_messaging.sql,
--          008_module_notifications.sql,
--          009_module_imports.sql,
--          010_module_global_catalogs.sql,
--          011_module_audit_support.sql
--
-- Corrections from V2:
--   1. All forge. -> forge.
--   2. Re-qualify index targets from forge. to forge.
--   3. Idempotent IF NOT EXISTS creation for isolated fresh builds
-- =============================================================================


-- forge.audit_events
CREATE INDEX IF NOT EXISTS idx_audit_events_actor_id ON forge.audit_events(actor_id);
CREATE INDEX IF NOT EXISTS idx_audit_events_tenant_id ON forge.audit_events(tenant_id);

-- forge.csv_import_history
-- Existing idx_csv_import_history_user_id is (user_id, created_at DESC); the health
-- check requires an exact FK-covering index, so add a dedicated one.
CREATE INDEX IF NOT EXISTS idx_csv_import_history_user_id_fk ON forge.csv_import_history(user_id);

-- forge.events
CREATE INDEX IF NOT EXISTS idx_events_created_by ON forge.events(created_by);

-- forge.groups
CREATE INDEX IF NOT EXISTS idx_groups_created_by ON forge.groups(created_by);

-- forge.notification_digest_queue
CREATE INDEX IF NOT EXISTS idx_notification_digest_queue_tenant_id ON forge.notification_digest_queue(tenant_id);

-- forge.notification_events
CREATE INDEX IF NOT EXISTS idx_notification_events_triggered_by ON forge.notification_events(triggered_by);

-- forge.notification_provider_configs
CREATE INDEX IF NOT EXISTS idx_notification_provider_configs_created_by ON forge.notification_provider_configs(created_by);

-- forge.notifications
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON forge.notifications(user_id);

-- forge.platform_memberships
CREATE INDEX IF NOT EXISTS idx_platform_memberships_granted_by ON forge.platform_memberships(granted_by);
CREATE INDEX IF NOT EXISTS idx_platform_memberships_revoked_by ON forge.platform_memberships(revoked_by);
CREATE INDEX IF NOT EXISTS idx_platform_memberships_user_id ON forge.platform_memberships(user_id);

-- forge.profiles
CREATE INDEX IF NOT EXISTS idx_profiles_default_tenant_id ON forge.profiles(default_tenant_id);

-- forge.support_access_sessions
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_approved_by ON forge.support_access_sessions(approved_by);
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_requested_by ON forge.support_access_sessions(requested_by);
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_tenant_id ON forge.support_access_sessions(tenant_id);

-- forge.template_approvals
CREATE INDEX IF NOT EXISTS idx_template_approvals_approved_by ON forge.template_approvals(approved_by);
CREATE INDEX IF NOT EXISTS idx_template_approvals_requested_by ON forge.template_approvals(requested_by);

-- forge.tenant_customizations
CREATE INDEX IF NOT EXISTS idx_tenant_customizations_created_by ON forge.tenant_customizations(created_by);

-- forge.tenant_memberships
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_granted_by ON forge.tenant_memberships(granted_by);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_revoked_by ON forge.tenant_memberships(revoked_by);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_tenant_id ON forge.tenant_memberships(tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_user_id ON forge.tenant_memberships(user_id);

-- forge.tenant_module_entitlements
CREATE INDEX IF NOT EXISTS idx_tenant_module_entitlements_configured_by ON forge.tenant_module_entitlements(configured_by);
CREATE INDEX IF NOT EXISTS idx_tenant_module_entitlements_module_key ON forge.tenant_module_entitlements(module_key);

-- -----------------------------------------------------------------------------
-- Phase 1 verification: missing FK-covering indexes
-- -----------------------------------------------------------------------------

-- forge.content_moderation
CREATE INDEX IF NOT EXISTS idx_content_moderation_reported_by ON forge.content_moderation(reported_by);
CREATE INDEX IF NOT EXISTS idx_content_moderation_reviewed_by ON forge.content_moderation(reviewed_by);

-- forge.events
CREATE INDEX IF NOT EXISTS idx_events_organizer_id ON forge.events(organizer_id);
CREATE INDEX IF NOT EXISTS idx_events_reviewed_by ON forge.events(reviewed_by);
CREATE INDEX IF NOT EXISTS idx_events_updated_by ON forge.events(updated_by);

-- forge.feature_permission_requirements
CREATE INDEX IF NOT EXISTS idx_feature_permission_requirements_permission_id ON forge.feature_permission_requirements(permission_id);

-- forge.invitations
CREATE INDEX IF NOT EXISTS idx_invitations_accepted_by ON forge.invitations(accepted_by);
CREATE INDEX IF NOT EXISTS idx_invitations_invited_by ON forge.invitations(invited_by);
CREATE INDEX IF NOT EXISTS idx_invitations_revoked_by ON forge.invitations(revoked_by);

-- forge.jobs
CREATE INDEX IF NOT EXISTS idx_jobs_archived_by ON forge.jobs(archived_by);
CREATE INDEX IF NOT EXISTS idx_jobs_co_owner_id ON forge.jobs(co_owner_id);
CREATE INDEX IF NOT EXISTS idx_jobs_employer_owner_id ON forge.jobs(employer_owner_id);
CREATE INDEX IF NOT EXISTS idx_jobs_reviewed_by ON forge.jobs(reviewed_by);
CREATE INDEX IF NOT EXISTS idx_jobs_updated_by ON forge.jobs(updated_by);

-- forge.role_permissions
CREATE INDEX IF NOT EXISTS idx_role_permissions_permission_id ON forge.role_permissions(permission_id);

-- forge.tenant_entitlements
CREATE INDEX IF NOT EXISTS idx_tenant_entitlements_configured_by ON forge.tenant_entitlements(configured_by);
CREATE INDEX IF NOT EXISTS idx_tenant_entitlements_package_id ON forge.tenant_entitlements(package_id);
