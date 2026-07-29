-- Migration: Enable RLS on _phase_d_cutover_manifest and default-deny app roles.
-- This is a B2F traceability fix (2026-07-29).
-- Table is internal migration tooling; no frontend call sites reference it.

BEGIN;

DO $$
BEGIN
  IF EXISTS (
    SELECT 1
    FROM pg_class c
    JOIN pg_namespace n ON c.relnamespace = n.oid
    WHERE n.nspname = 'public'
      AND c.relname = '_phase_d_cutover_manifest'
      AND c.relkind = 'r'
  ) THEN
    -- Enable RLS
    EXECUTE 'ALTER TABLE public._phase_d_cutover_manifest ENABLE ROW LEVEL SECURITY';

    -- Force RLS for table owner as well, so even postgres direct app queries are gated.
    EXECUTE 'ALTER TABLE public._phase_d_cutover_manifest FORCE ROW LEVEL SECURITY';

    -- Drop any pre-existing app policies to avoid duplicates
    IF EXISTS (
      SELECT 1 FROM pg_policies
      WHERE schemaname = 'public'
        AND tablename = '_phase_d_cutover_manifest'
        AND policyname = 'phase_d_manifest_deny_app'
    ) THEN
      EXECUTE 'DROP POLICY phase_d_manifest_deny_app ON public._phase_d_cutover_manifest';
    END IF;

    -- Default-deny for authenticated and anon; service_role and postgres bypass by role attribute.
    EXECUTE format(
      'CREATE POLICY phase_d_manifest_deny_app ON public._phase_d_cutover_manifest '
      'FOR ALL TO authenticated, anon USING (false) WITH CHECK (false)'
    );
  END IF;
END;
$$;

COMMIT;
