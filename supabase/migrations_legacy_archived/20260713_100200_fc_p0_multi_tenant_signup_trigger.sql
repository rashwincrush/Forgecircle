-- ============================================================================
-- Phase 0: Multi-Tenant Signup Trigger — Auto-assign default tenant membership
--
-- Problem:
--   When `multi_tenant_enabled` flips to `true`, `current_tenant_id()` resolves
--   the caller's tenant from `tenant_memberships`. Users without a membership row
--   get NULL → RLS denies all tenant-scoped access → they are locked out.
--   New signups created after the flip would also be locked out because nothing
--   assigns them to the default tenant.
--
-- Solution:
--   1. Add `is_active` column to `tenant_memberships` (schema enhancement for
--      multi-tenant roadmap — supports soft-deactivation of memberships).
--   2. Ensure the DEFAULT_TENANT row exists in `tenants` (FK safety).
--   3. Create `handle_new_user_tenant_membership()` — SECURITY DEFINER trigger
--      function that fires AFTER INSERT on `public.profiles` and inserts a
--      default-tenant membership row if one does not already exist.
--      Errors are caught so signup NEVER fails if tenant assignment fails.
--   4. Create trigger `trg_handle_new_user_tenant_membership`.
--   5. Backfill: insert default-tenant memberships for all existing profiles
--      that don't have one yet.
--
-- Safety:
--   - Function is SECURITY DEFINER to bypass RLS (tenant_memberships writes are
--     admin/service-only). This matches the existing `handle_new_user` pattern.
--   - Idempotent: checks for existing membership before inserting (UNIQUE
--     constraint on (tenant_id, user_id) is also respected via ON CONFLICT).
--   - Does not fail signup on error — wraps insert in EXCEPTION block.
--   - Single-tenant mode is unaffected: this only adds rows, it does not change
--     `current_tenant_id()` behavior while `multi_tenant_enabled = false`.
--
-- Default tenant:
--   '00000000-0000-0000-0000-000000000001' — the DEFAULT_TENANT referenced by
--   `current_tenant_id()` in single-tenant mode (Phase 0.5).
-- ============================================================================

-- ─── 1. Schema enhancement: is_active column on tenant_memberships ──────────
-- The baseline tenant_memberships table has no is_active column. Adding it
-- supports soft-deactivation of memberships in later multi-tenant phases.
-- Defaults to true so all existing + new memberships are active by default.
ALTER TABLE public.tenant_memberships
  ADD COLUMN IF NOT EXISTS is_active boolean DEFAULT true NOT NULL;

-- ─── 2. Ensure DEFAULT_TENANT row exists (FK safety) ────────────────────────
-- tenant_memberships.tenant_id has a FK to tenants(id). The default tenant row
-- must exist before any membership can be inserted. Insert idempotently.
INSERT INTO public.tenants (id, slug, name, plan, is_active, settings)
VALUES (
  '00000000-0000-0000-0000-000000000001'::uuid,
  'default',
  'Default Tenant',
  'starter',
  true,
  '{}'::jsonb
)
ON CONFLICT (id) DO NOTHING;

-- ─── 3. Trigger function: handle_new_user_tenant_membership() ───────────────
-- Fires AFTER INSERT on public.profiles (profiles are created after auth.users
-- by the existing handle_new_user trigger). Inserts a default-tenant membership
-- for the new user if one does not already exist.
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
  -- Resolve role: prefer NEW.role, fall back to 'student'
  v_role := COALESCE(NEW.role::text, 'student');

  -- Check if a membership already exists for this user + default tenant
  SELECT count(*) INTO v_existing_count
  FROM public.tenant_memberships tm
  WHERE tm.tenant_id = v_default_tenant
    AND tm.user_id = NEW.id;

  IF v_existing_count = 0 THEN
    BEGIN
      INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active)
      VALUES (v_default_tenant, NEW.id, v_role, true)
      ON CONFLICT (tenant_id, user_id) DO NOTHING;
    EXCEPTION WHEN OTHERS THEN
      -- Never fail signup if tenant assignment fails — log and continue
      RAISE NOTICE 'handle_new_user_tenant_membership failed for user_id=% error=% sqlstate=%',
        NEW.id, SQLERRM, SQLSTATE;
    END;
  END IF;

  RETURN NEW;
END;
$$;

COMMENT ON FUNCTION public.handle_new_user_tenant_membership() IS
  'AFTER INSERT on profiles. Auto-assigns new users to the DEFAULT_TENANT (00000000-0000-0000-0000-000000000001) so they are not locked out when multi_tenant_enabled flips to true. Errors are swallowed so signup never fails.';

-- ─── 4. Trigger: trg_handle_new_user_tenant_membership ──────────────────────
DROP TRIGGER IF EXISTS trg_handle_new_user_tenant_membership ON public.profiles;

CREATE TRIGGER trg_handle_new_user_tenant_membership
  AFTER INSERT ON public.profiles
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user_tenant_membership();

-- ─── 5. Backfill: existing profiles without a default-tenant membership ─────
-- Insert default-tenant memberships for all existing profiles that don't have
-- one yet. Uses ON CONFLICT for idempotency. Runs as a plain SQL statement
-- (applied by the migration runner with elevated privileges).
INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_active)
SELECT
  '00000000-0000-0000-0000-000000000001'::uuid,
  p.id,
  COALESCE(p.role::text, 'student'),
  true
FROM public.profiles p
WHERE NOT EXISTS (
  SELECT 1
  FROM public.tenant_memberships tm
  WHERE tm.tenant_id = '00000000-0000-0000-0000-000000000001'::uuid
    AND tm.user_id = p.id
)
ON CONFLICT (tenant_id, user_id) DO NOTHING;

-- ─── Verification notice ────────────────────────────────────────────────────
RAISE NOTICE 'Phase 0 multi-tenant signup trigger applied. Default tenant memberships created for new + existing users. Safe to flip multi_tenant_enabled=true after verifying membership counts.';
