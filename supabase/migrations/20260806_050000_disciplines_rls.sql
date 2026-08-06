-- Migration: disciplines_rls
-- Date: 2026-08-06
-- Purpose: Enable RLS on disciplines table (T2-F005 forensic fix)
--   The disciplines table had NO RLS policies, allowing any authenticated
--   user to delete disciplines via direct Supabase client calls.
--   This migration enables RLS with platform-admin-only write access.
-- Applied: PENDING — apply via Supabase MCP when available
-- Verification: Run db_health_check.sql after applying

-- Enable RLS
ALTER TABLE public.disciplines ENABLE ROW LEVEL SECURITY;

-- SELECT: all authenticated users can read disciplines (needed for sandbox, registration)
CREATE POLICY disciplines_select_authenticated ON public.disciplines
  FOR SELECT TO authenticated
  USING (true);

-- INSERT/UPDATE/DELETE: platform_owner and platform_admin only
-- Uses canonical permission check (platform.tenants.manage)
CREATE POLICY disciplines_write_platform ON public.disciplines
  FOR ALL TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.get_my_permissions()
      WHERE permission = 'platform.tenants.manage'
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.get_my_permissions()
      WHERE permission = 'platform.tenants.manage'
    )
  );
