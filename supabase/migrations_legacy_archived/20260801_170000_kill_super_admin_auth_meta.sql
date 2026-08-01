-- Kill super_admin from production DB
-- Step 1: Fix auth.users raw_user_meta_data for 2 users still carrying super_admin
UPDATE auth.users
SET raw_user_meta_data = jsonb_set(raw_user_meta_data, '{role}', '"platform_owner"'::jsonb),
    updated_at = now()
WHERE raw_user_meta_data->>'role' = 'super_admin';
