-- =============================================================================
-- 20260720_004000_reverification_fixes_rollback.sql
-- Reverses the changes in 20260720_004000_reverification_fixes.sql
-- =============================================================================

-- Remove companies control-plane registration
DELETE FROM public.feature_role_permissions WHERE feature_key = 'companies_enabled';
DELETE FROM public.feature_dependencies WHERE feature_key = 'companies_enabled';
DELETE FROM public.feature_catalog WHERE feature_key = 'companies_enabled';

-- Remove the dependency edges added in this fix
DELETE FROM public.feature_dependencies
WHERE (feature_key = 'admin_console_enabled' AND depends_on_feature_key IN (
  'directory_enabled','jobs_enabled','messaging_enabled','placements_enabled','outcome_evidence_center_enabled','support_assistant_enabled'
))
   OR (feature_key = 'groups_enabled' AND depends_on_feature_key = 'admin_console_enabled')
   OR (feature_key = 'privacy_center_enabled' AND depends_on_feature_key = 'admin_console_enabled')
   OR (feature_key = 'support_assistant_enabled' AND depends_on_feature_key IN ('messaging_enabled','admin_console_enabled'));

-- Restore original RLS policies (raw auth.uid() calls)
ALTER POLICY csv_import_history_insert ON public.csv_import_history
  WITH CHECK (
    ((user_id = auth.uid()) OR is_admin(auth.uid()))
    AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id()))
  );

ALTER POLICY csv_import_history_select ON public.csv_import_history
  USING (
    ((user_id = auth.uid()) OR is_admin(auth.uid()))
    AND ((tenant_id IS NULL) OR (tenant_id = current_tenant_id()))
  );

ALTER POLICY import_batches_admin_all ON public.import_batches
  USING (
    is_admin(auth.uid()) AND (tenant_id = current_tenant_id())
  )
  WITH CHECK (
    is_admin(auth.uid()) AND (tenant_id = current_tenant_id())
  );

ALTER POLICY import_batch_rows_admin_all ON public.import_batch_rows
  USING (
    is_admin(auth.uid()) AND (tenant_id = current_tenant_id())
  )
  WITH CHECK (
    is_admin(auth.uid()) AND (tenant_id = current_tenant_id())
  );

-- Drop the indexes added in this fix
DROP INDEX IF EXISTS public.idx_import_batches_csv_import_history_id;
DROP INDEX IF EXISTS public.idx_import_batch_rows_batch_id;
