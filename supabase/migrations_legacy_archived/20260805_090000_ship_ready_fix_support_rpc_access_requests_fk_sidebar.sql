-- ============================================================================
-- Ship-Ready Fix Batch: PS RPC access, Access Requests route, FK constraints,
-- and PO sidebar data fix.
-- ============================================================================
-- Issues found during Live Production UI/UX Inspection (Phase 6):
--   P0-1: admin_list_support_tickets RPC returns 403 for platform_support
--   P0-2: /admin/access-requests blocked for platform_support (route gate)
--         (frontend code fix — no SQL needed here)
--   P1-3: platform_owner_role_changes has no FK constraints → PostgREST 400
--   P0-4: PO test account has tenant_role='admin' → sees tenant-scoped sidebar
-- ============================================================================

-- ─── P0-1: Allow platform_support to call admin_list_support_tickets ───
-- The RPC currently checks app_is_admin() which maps to is_admin_like().
-- Platform Support is NOT admin-like but needs to list support tickets.
-- Fix: also allow users with 'platform.support.access' platform permission.

CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL,
  p_module text DEFAULT NULL,
  p_severity text DEFAULT NULL,
  p_assigned_to uuid DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS SETOF support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
DECLARE
  v_is_admin boolean;
  v_is_platform_support boolean;
BEGIN
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := app_is_admin();
  v_is_platform_support := has_platform_permission('platform.support.access');

  IF NOT v_is_admin AND NOT v_is_platform_support THEN
    RAISE EXCEPTION 'forbidden: admin or platform support only' USING ERRCODE = '42501';
  END IF;

  PERFORM require_feature_flag('admin_console_enabled');

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM support_tickets t
    WHERE (t.tenant_id = current_tenant_id() OR is_platform_admin())
      AND (p_status IS NULL OR t.status = p_status)
      AND (p_module IS NULL OR t.module = p_module)
      AND (p_severity IS NULL OR t.severity = p_severity)
      AND (p_assigned_to IS NULL OR t.assigned_to = p_assigned_to)
      AND (p_search IS NULL OR
           t.ticket_number ILIKE '%' || p_search || '%' OR
           t.subject ILIKE '%' || p_search || '%' OR
           t.description ILIKE '%' || p_search || '%' OR
           t.page ILIKE '%' || p_search || '%' OR
           t.module ILIKE '%' || p_search || '%')
    ORDER BY t.created_at DESC
    LIMIT p_limit OFFSET p_offset;
END;
$function$;

-- ─── P1-3: Add FK constraints on platform_owner_role_changes ───
-- The frontend uses PostgREST resource embedding (joins) like:
--   target:target_user_id ( id, first_name, last_name, email )
--   requester:requested_by ( id, first_name, last_name, email )
-- PostgREST requires FK constraints to resolve these joins.
-- Without them, the API returns 400 "Searched for a foreign key relationship
-- ... but no matches were found in the schema 'public'".

-- Add FK from target_user_id → profiles.id
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_porc_target_user'
      AND conrelid = 'public.platform_owner_role_changes'::regclass
  ) THEN
    ALTER TABLE public.platform_owner_role_changes
      ADD CONSTRAINT fk_porc_target_user
      FOREIGN KEY (target_user_id) REFERENCES public.profiles(id) ON DELETE CASCADE;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_porc_requested_by'
      AND conrelid = 'public.platform_owner_role_changes'::regclass
  ) THEN
    ALTER TABLE public.platform_owner_role_changes
      ADD CONSTRAINT fk_porc_requested_by
      FOREIGN KEY (requested_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;

  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'fk_porc_resolved_by'
      AND conrelid = 'public.platform_owner_role_changes'::regclass
  ) THEN
    ALTER TABLE public.platform_owner_role_changes
      ADD CONSTRAINT fk_porc_resolved_by
      FOREIGN KEY (resolved_by) REFERENCES public.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

-- ─── P0-4: Remove tenant membership from PO test account ───
-- The platform_owner test account has tenant_role='admin' which makes
-- hasTenantRole=true in the frontend, causing tenant-scoped sidebar items
-- (Alumni Directory, Companies, Opportunities, etc.) to appear.
-- A pure platform owner should NOT have a tenant membership.

DELETE FROM public.tenant_memberships
WHERE user_id = '9512d357-6231-468a-b418-8ccd4916be8b'
  AND tenant_role = 'admin';

-- Verify removal
DO $$
DECLARE
  v_count integer;
BEGIN
  SELECT count(*) INTO v_count
  FROM public.tenant_memberships
  WHERE user_id = '9512d357-6231-468a-b418-8ccd4916be8b';
  RAISE NOTICE 'PO tenant_memberships remaining: %', v_count;
END $$;
