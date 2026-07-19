-- ---------------------------------------------------------------------------
-- ForgeCircle V2 — Foreign-Key Index Backfill
-- ---------------------------------------------------------------------------
-- Run after 000-011 module files in an isolated V2 environment.
-- Creates covering non-partial B-tree indexes for foreign-key columns that do
-- not already have a matching index (exact column order) so the V2 DB health
-- check `unindexed_fk` invariant passes.
-- ---------------------------------------------------------------------------

-- public.audit_events
CREATE INDEX IF NOT EXISTS idx_audit_events_actor_id ON public.audit_events(actor_id);
CREATE INDEX IF NOT EXISTS idx_audit_events_tenant_id ON public.audit_events(tenant_id);

-- public.csv_import_history
-- Existing idx_csv_import_history_user_id is (user_id, created_at DESC); the health
-- check requires an exact FK-covering index, so add a dedicated one.
CREATE INDEX IF NOT EXISTS idx_csv_import_history_user_id_fk ON public.csv_import_history(user_id);

-- public.events
CREATE INDEX IF NOT EXISTS idx_events_created_by ON public.events(created_by);

-- public.groups
CREATE INDEX IF NOT EXISTS idx_groups_created_by ON public.groups(created_by);

-- public.notification_digest_queue
CREATE INDEX IF NOT EXISTS idx_notification_digest_queue_tenant_id ON public.notification_digest_queue(tenant_id);

-- public.notification_events
CREATE INDEX IF NOT EXISTS idx_notification_events_triggered_by ON public.notification_events(triggered_by);

-- public.notification_provider_configs
CREATE INDEX IF NOT EXISTS idx_notification_provider_configs_created_by ON public.notification_provider_configs(created_by);

-- public.notifications
CREATE INDEX IF NOT EXISTS idx_notifications_user_id ON public.notifications(user_id);

-- public.platform_memberships
CREATE INDEX IF NOT EXISTS idx_platform_memberships_granted_by ON public.platform_memberships(granted_by);
CREATE INDEX IF NOT EXISTS idx_platform_memberships_revoked_by ON public.platform_memberships(revoked_by);
CREATE INDEX IF NOT EXISTS idx_platform_memberships_user_id ON public.platform_memberships(user_id);

-- public.profiles
CREATE INDEX IF NOT EXISTS idx_profiles_default_tenant_id ON public.profiles(default_tenant_id);

-- public.support_access_sessions
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_approved_by ON public.support_access_sessions(approved_by);
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_requested_by ON public.support_access_sessions(requested_by);
CREATE INDEX IF NOT EXISTS idx_support_access_sessions_tenant_id ON public.support_access_sessions(tenant_id);

-- public.template_approvals
CREATE INDEX IF NOT EXISTS idx_template_approvals_approved_by ON public.template_approvals(approved_by);
CREATE INDEX IF NOT EXISTS idx_template_approvals_requested_by ON public.template_approvals(requested_by);

-- public.tenant_customizations
CREATE INDEX IF NOT EXISTS idx_tenant_customizations_created_by ON public.tenant_customizations(created_by);

-- public.tenant_memberships
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_granted_by ON public.tenant_memberships(granted_by);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_revoked_by ON public.tenant_memberships(revoked_by);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_tenant_id ON public.tenant_memberships(tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_memberships_user_id ON public.tenant_memberships(user_id);

-- public.tenant_module_entitlements
CREATE INDEX IF NOT EXISTS idx_tenant_module_entitlements_configured_by ON public.tenant_module_entitlements(configured_by);
CREATE INDEX IF NOT EXISTS idx_tenant_module_entitlements_module_key ON public.tenant_module_entitlements(module_key);
