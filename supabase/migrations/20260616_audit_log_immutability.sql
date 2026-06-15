-- ============================================================================
-- Audit Log Immutability
-- Prevents deletion or modification of audit records
-- Satisfies SOC 2 CC7.2, ISO 27001 A.16.1.7
-- ============================================================================

BEGIN;

-- Find all audit-related tables and add immutability triggers
-- Common audit tables in this project: activity_logs, admin_audit_logs, etc.
-- Check which ones exist and apply to all of them

DO $$
DECLARE
  tbl text;
BEGIN
  FOR tbl IN 
    SELECT table_name FROM information_schema.tables 
    WHERE table_schema = 'public' 
    AND table_name IN ('activity_logs', 'admin_audit_logs', 'audit_log', 'audit_logs', 'dm_audit_log')
    AND table_type = 'BASE TABLE'
  LOOP
    EXECUTE format('
      CREATE OR REPLACE FUNCTION prevent_%s_mutation()
      RETURNS TRIGGER LANGUAGE plpgsql SECURITY DEFINER AS $fn$
      BEGIN
        IF TG_OP = ''DELETE'' THEN
          RAISE EXCEPTION ''Audit log records cannot be deleted (immutability policy)'';
        END IF;
        IF TG_OP = ''UPDATE'' THEN
          RAISE EXCEPTION ''Audit log records cannot be modified (immutability policy)'';
        END IF;
        RETURN NEW;
      END;
      $fn$;
    ', tbl);
    
    EXECUTE format('
      DROP TRIGGER IF EXISTS trg_%s_immutable ON public.%s;
      CREATE TRIGGER trg_%s_immutable
        BEFORE UPDATE OR DELETE ON public.%s
        FOR EACH ROW EXECUTE FUNCTION prevent_%s_mutation();
    ', tbl, tbl, tbl, tbl, tbl);
  END LOOP;
END;
$$;

-- Create a secure audit export view for SIEM integration
-- This view is safe to expose to reporting tools
CREATE OR REPLACE VIEW public.v_audit_export AS
SELECT
  'activity_logs' as source_table,
  id::text as event_id,
  created_at as event_time,
  user_id::text,
  action as event_type,
  entity_type as resource_type,
  entity_id::text as resource_id,
  null::jsonb as metadata
FROM public.activity_logs
WHERE EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'activity_logs' AND table_schema = 'public')
UNION ALL
SELECT
  'admin_audit_logs' as source_table,
  id::text,
  created_at,
  performed_by::text,
  action,
  target_type,
  target_id::text,
  null::jsonb
FROM public.admin_audit_logs
WHERE EXISTS (SELECT 1 FROM information_schema.tables WHERE table_name = 'admin_audit_logs' AND table_schema = 'public');

-- Only admins can query the export view
REVOKE ALL ON public.v_audit_export FROM anon, authenticated;

COMMIT;
