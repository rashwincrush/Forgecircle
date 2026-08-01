-- Fix 0.6: Remove platform.support.access from implementation_officer and customer_success_manager
-- These roles are NOT support agents. They had this permission due to a leaked grant.
-- The UI fix (isPlatformSupportUser checks role identity) already prevents sidebar leakage.
-- This DB fix is defense-in-depth: ensures RLS policies and RPC checks also don't treat
-- IO/CSM as support agents.
-- FSRD Batch 0 Fix 0.6 (2026-08-01)

DELETE FROM public.role_permissions
WHERE role_id = (SELECT id FROM public.role_catalog WHERE name = 'implementation_officer')
  AND permission_id = (SELECT id FROM public.permission_catalog WHERE name = 'platform.support.access');

DELETE FROM public.role_permissions
WHERE role_id = (SELECT id FROM public.role_catalog WHERE name = 'customer_success_manager')
  AND permission_id = (SELECT id FROM public.permission_catalog WHERE name = 'platform.support.access');
