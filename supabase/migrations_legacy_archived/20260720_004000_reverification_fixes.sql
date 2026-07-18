-- =============================================================================
-- 20260720_004000_reverification_fixes.sql
-- =============================================================================
-- Fixes from re-verification pass:
--   1. Register companies feature in feature_catalog / feature_dependencies / feature_role_permissions
--   2. Add missing feature_dependencies edges for admin_console, groups, privacy_center, support
--   3. Wrap raw auth.uid() in 4 RLS policies to avoid per-row init plans
--   4. Add covering indexes on two FK columns flagged by unindexed_fk check
-- =============================================================================

-- ---------------------------------------------------------------------------
-- 1. Register companies in the control plane
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_catalog (
  id,
  feature_key,
  module,
  display_name,
  description,
  routes,
  flag_key,
  backend_bindings,
  readiness_status,
  source_manifest_path,
  manifest_checksum
)
VALUES (
  gen_random_uuid(),
  'companies_enabled',
  'companies',
  'Companies',
  'Public company profiles, employer company management, and admin company CRM for placement.',
  jsonb_build_array('/companies/:id', '/company', '/company/edit', '/company/team'),
  'companies_enabled',
  jsonb_build_object(
    'tables', to_jsonb(ARRAY['companies']::text[]),
    'rpcs', to_jsonb(ARRAY['ensure_employer_company']::text[]),
    'rls_verified', true
  ),
  'ready',
  'src/features/companies/manifest.json',
  'synced_manual_001'
)
ON CONFLICT (feature_key) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 2. Add missing dependency edges
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes)
VALUES
  (gen_random_uuid(), 'companies_enabled', 'directory_enabled', 'recommends', 'Company pages link to alumni profiles for hiring team display.'),
  (gen_random_uuid(), 'companies_enabled', 'placements_enabled', 'recommends', 'Admin company CRM routes are owned by placement and gated by placements_enabled.')
ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes)
VALUES
  (gen_random_uuid(), 'admin_console_enabled', 'directory_enabled', 'recommends', 'User directory lookup and profile management.'),
  (gen_random_uuid(), 'admin_console_enabled', 'jobs_enabled', 'recommends', 'Job moderation and approval queue.'),
  (gen_random_uuid(), 'admin_console_enabled', 'messaging_enabled', 'recommends', 'Message moderation and abuse reporting.'),
  (gen_random_uuid(), 'admin_console_enabled', 'placements_enabled', 'recommends', 'Placement drive management and reports.'),
  (gen_random_uuid(), 'admin_console_enabled', 'outcome_evidence_center_enabled', 'recommends', 'Leadership summary and outcome analytics.'),
  (gen_random_uuid(), 'admin_console_enabled', 'support_assistant_enabled', 'recommends', 'Support queue routes are owned by support feature and gated by support_assistant_enabled.')
ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes)
VALUES
  (gen_random_uuid(), 'groups_enabled', 'admin_console_enabled', 'recommends', 'Group moderation admin route is owned by admin_console and gated by admin_console_enabled.')
ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes)
VALUES
  (gen_random_uuid(), 'privacy_center_enabled', 'admin_console_enabled', 'recommends', 'Breach workflow admin route is owned by admin_console and gated by admin_console_enabled.')
ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

INSERT INTO public.feature_dependencies (id, feature_key, depends_on_feature_key, dependency_type, notes)
VALUES
  (gen_random_uuid(), 'support_assistant_enabled', 'messaging_enabled', 'recommends', 'Support ticket communication is smoother with messaging enabled for follow-up conversations.'),
  (gen_random_uuid(), 'support_assistant_enabled', 'admin_console_enabled', 'recommends', 'Support queue routes use AdminGate wrapper but are independently gated by support_assistant_enabled.')
ON CONFLICT (feature_key, depends_on_feature_key, dependency_type) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 3. Register companies role permissions
-- ---------------------------------------------------------------------------
INSERT INTO public.feature_role_permissions (id, feature_key, role, permission_key)
VALUES
  (gen_random_uuid(), 'companies_enabled', 'employer', 'manage:company_profile'),
  (gen_random_uuid(), 'companies_enabled', 'admin', 'manage:company_crm'),
  (gen_random_uuid(), 'companies_enabled', 'super_admin', 'manage:company_crm'),
  (gen_random_uuid(), 'companies_enabled', 'placement_officer', 'manage:company_crm')
ON CONFLICT (feature_key, role, permission_key) DO NOTHING;

-- ---------------------------------------------------------------------------
-- 4. RLS auth.uid() wrapping -- prevents per-row init plans
-- ---------------------------------------------------------------------------
ALTER POLICY csv_import_history_insert ON public.csv_import_history
  WITH CHECK (
    ((user_id = (SELECT auth.uid())) OR is_admin((SELECT auth.uid())))
    AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id()))
  );

ALTER POLICY csv_import_history_select ON public.csv_import_history
  USING (
    ((user_id = (SELECT auth.uid())) OR is_admin((SELECT auth.uid())))
    AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id()))
  );

ALTER POLICY import_batches_admin_all ON public.import_batches
  USING (
    is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id())
  )
  WITH CHECK (
    is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id())
  );

ALTER POLICY import_batch_rows_admin_all ON public.import_batch_rows
  USING (
    is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id())
  )
  WITH CHECK (
    is_admin((SELECT auth.uid())) AND (tenant_id = current_tenant_id())
  );

-- ---------------------------------------------------------------------------
-- 5. Covering indexes for unindexed foreign keys
-- ---------------------------------------------------------------------------
CREATE INDEX IF NOT EXISTS idx_import_batches_csv_import_history_id
  ON public.import_batches (csv_import_history_id);

CREATE INDEX IF NOT EXISTS idx_import_batch_rows_batch_id
  ON public.import_batch_rows (batch_id);
