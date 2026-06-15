-- Approve employer account forgeash83@gmail.com so it can post jobs via UI
-- This is required for the E2E seed-jobs-ui-standalone.js script

UPDATE public.profiles
SET
  approval_status = 'approved',
  is_approved = true,
  company_name = COALESCE(company_name, 'E2E Test Company'),
  updated_at = NOW()
WHERE email = 'forgeash83@gmail.com'
  AND role = 'employer';

-- Also ensure the auth user metadata reflects approval if needed
UPDATE auth.users
SET raw_user_meta_data = COALESCE(raw_user_meta_data, '{}'::jsonb) || '{"approval_status":"approved"}'::jsonb
WHERE email = 'forgeash83@gmail.com';

-- Log result
DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM public.profiles WHERE email = 'forgeash83@gmail.com' AND approval_status = 'approved') THEN
    RAISE NOTICE 'Employer forgeash83@gmail.com is now approved for job posting.';
  ELSE
    RAISE NOTICE 'WARNING: Could not find employer forgeash83@gmail.com to approve.';
  END IF;
END $$;
