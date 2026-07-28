-- ============================================================================
-- Gate 1 follow-up: align handle_new_user_tenant_membership with profiles.tenant_id.
-- ============================================================================
-- The existing trigger always inserted a membership for the hard-coded default
-- tenant ('00000000-0000-0000-0000-000000000001'), ignoring the profile's
-- own tenant_id. With the new profiles_set_tenant_id trigger, NEW.tenant_id
-- is always set (to current_tenant_id() when the client omits it), so the
-- membership should mirror that tenant.
--
-- The ensure_default_membership trigger on tenant_memberships will mark this
-- first membership as is_default=true, so current_tenant_id() works correctly
-- once multi_tenant_enabled is true.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.handle_new_user_tenant_membership()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_default_tenant uuid := '00000000-0000-0000-0000-000000000001'::uuid;
  v_tenant_id uuid;
  v_role text;
  v_existing_count integer;
BEGIN
  v_role := COALESCE(NEW.role::text, 'student');
  v_tenant_id := COALESCE(NEW.tenant_id, v_default_tenant);

  -- Only create a membership if one does not already exist for this tenant/user.
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.tenant_id = v_tenant_id
    AND tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active)
      VALUES (v_tenant_id, NEW.id, v_role, true)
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
  'Mirrors a new profile into tenant_memberships using the profile tenant_id. The default tenant is used only as a fallback.';
