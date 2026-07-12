-- ============================================================================
-- Rollback: Phase 0 Multi-Tenant Signup Trigger
--
-- Reverses: 20260713_100200_fc_p0_multi_tenant_signup_trigger.sql
--
-- Actions:
--   1. Drop the trigger trg_handle_new_user_tenant_membership
--   2. Drop the function handle_new_user_tenant_membership()
--   3. Remove default-tenant membership rows created by the backfill/trigger
--      (only those for the DEFAULT_TENANT — leaves any other tenant memberships
--       untouched)
--   4. Drop the is_active column from tenant_memberships (added by this
--      migration). NOTE: only safe to drop if no downstream migration depends
--      on it. If later phases use is_active, comment out step 4.
--
-- Safety:
--   - Does NOT drop the DEFAULT_TENANT row from tenants (other data may
--     reference it). Remove manually if a full reset is required.
--   - Does NOT touch multi_tenant_enabled flag.
-- ============================================================================

-- ─── 1. Drop trigger ────────────────────────────────────────────────────────
DROP TRIGGER IF EXISTS trg_handle_new_user_tenant_membership ON public.profiles;

-- ─── 2. Drop function ───────────────────────────────────────────────────────
DROP FUNCTION IF EXISTS public.handle_new_user_tenant_membership();

-- ─── 3. Remove default-tenant membership rows ───────────────────────────────
-- Deletes all memberships pointing at the DEFAULT_TENANT. This reverses both
-- the backfill and any rows created by the trigger while it was active.
DELETE FROM public.tenant_memberships
WHERE tenant_id = '00000000-0000-0000-0000-000000000001'::uuid;

-- ─── 4. Drop is_active column (added by this migration) ─────────────────────
-- WARNING: Only drop if no later migration depends on is_active. If downstream
-- phases use this column, comment out the next line and keep the column.
ALTER TABLE public.tenant_memberships
  DROP COLUMN IF EXISTS is_active;

-- ─── Verification notice ────────────────────────────────────────────────────
RAISE NOTICE 'Rollback complete: signup trigger + default-tenant memberships removed. is_active column dropped. DEFAULT_TENANT row in tenants left intact.';
