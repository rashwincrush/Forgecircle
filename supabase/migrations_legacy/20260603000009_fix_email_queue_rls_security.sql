-- ============================================================================
-- FIX EMAIL QUEUE RLS SECURITY VULNERABILITY
-- Restricts email_queue INSERT to service_role only to prevent queue spamming
-- ============================================================================

BEGIN;

-- Drop the overly permissive policy that allows any authenticated user to INSERT
DROP POLICY IF EXISTS "system_can_write_email_queue" ON public.email_queue;

-- Create a secure policy that only allows service_role to INSERT
CREATE POLICY "service_role_can_write_email_queue" ON public.email_queue
  FOR INSERT TO service_role
  WITH CHECK (true);

-- Verify the policy was created correctly
SELECT 
  schemaname,
  tablename,
  policyname,
  permissive,
  roles,
  cmd,
  qual,
  with_check
FROM pg_policies
WHERE tablename = 'email_queue' AND policyname = 'service_role_can_write_email_queue';

COMMIT;
