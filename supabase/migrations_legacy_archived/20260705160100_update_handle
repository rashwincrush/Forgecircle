-- ============================================================================
-- Update handle_new_user trigger to support invitation tokens
-- ============================================================================
-- ARCHIVED: Applied via MCP forgecircle_supabase_admin_write on 2026-07-05
-- When a user signs up with an invitation token in metadata,
-- the trigger uses the invited role instead of defaulting to 'alumni'
-- and marks the invitation as accepted.
-- ============================================================================

-- (Full function definition applied via MCP — see Supabase project for live version)
-- Key changes:
-- 1. Reads invitation_token from NEW.raw_user_meta_data
-- 2. Validates token against user_invitations table
-- 3. Uses invited role if valid token, else defaults to 'alumni'
-- 4. Auto-approves placement_officer, admin, super_admin roles
-- 5. Marks invitation as accepted
-- 6. Logs invitation_accepted activity event

DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;
CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW EXECUTE FUNCTION public.handle_new_user();
