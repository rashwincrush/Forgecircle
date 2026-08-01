-- Kill super_admin from production DB
-- Step 2: Rename enum values super_admin → _deprecated_super_admin in all 3 enum types
ALTER TYPE public.app_role_enum RENAME VALUE 'super_admin' TO '_deprecated_super_admin';
ALTER TYPE public_legacy.app_role_enum RENAME VALUE 'super_admin' TO '_deprecated_super_admin';
ALTER TYPE public_legacy.tenant_role_enum RENAME VALUE 'super_admin' TO '_deprecated_super_admin';
