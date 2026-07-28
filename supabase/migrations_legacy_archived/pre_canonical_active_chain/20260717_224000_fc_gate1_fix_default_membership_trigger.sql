-- ============================================================================
-- Gate 1 follow-up: make handle_new_user_tenant_membership multi-tenant aware.
-- ============================================================================
-- The existing trigger inserted a default-tenant membership for EVERY new
-- profile, even when the profile was being created for a non-default tenant.
-- It also left is_default=false, which broke current_tenant_id() once
-- multi_tenant_enabled is true.
--
-- Fix:
--   - Only insert a default-tenant membership if the user has NONE at all.
--   - When it does insert, mark it as is_default=true.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_role text;
  v_existing_count integer;
BEGIN
  v_role := COALESCE(NEW.role::text, 'student');

  -- Only create a default-tenant membership if the user has none at all.
  -- Self-serve institution setup will create the real tenant membership explicitly.
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active, is_default)
      VALUES (v_default_tenant, NEW.id, v_role, true, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.handle_new_user_tenant_membership() IS
  'Creates a default-tenant membership only for brand-new users. In self-serve flows the tenant membership is created by the setup wizard.';
