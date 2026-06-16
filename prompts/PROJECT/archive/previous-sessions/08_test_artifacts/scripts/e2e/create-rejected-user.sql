-- FORGECIRCLE CREATE REJECTED USER SQL
-- This script updates e2e.rejected@forgecircle.test to be truly rejected
-- Usage: supabase db execute --file scripts/e2e/create-rejected-user.sql

DO $$
DECLARE
  rejected_email TEXT := 'e2e.rejected@forgecircle.test';
  rejected_display_name TEXT := 'E2E Rejected User';
  rejection_reason TEXT := 'E2E rejected user test - Stage 1 Runtime Certification';
BEGIN
  -- Update the rejected user to have proper rejected status
  UPDATE profiles
  SET 
    approval_status = 'rejected',
    is_approved = false,
    rejection_reason = rejection_reason,
    updated_at = NOW()
  WHERE email = rejected_email;
  
  -- Log the update
  RAISE NOTICE 'Updated user % to rejected status', rejected_email;
  
  -- Verify the update
  IF NOT FOUND THEN
    RAISE NOTICE 'User % not found in profiles table', rejected_email;
  END IF;
END $$;

-- Verify the rejected user status
SELECT 
  email,
  role,
  approval_status,
  is_approved,
  rejection_reason,
  updated_at
FROM profiles
WHERE email = 'e2e.rejected@forgecircle.test';
