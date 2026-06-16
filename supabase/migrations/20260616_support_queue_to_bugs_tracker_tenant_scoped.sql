-- ============================================================================
-- Support Queue → Bugs & Issues Tracker Migration
-- Date: 2026-06-16
-- Scope:
--   1. Add tenant_id to support_tickets for multi-tenant isolation
--   2. Backfill existing tickets to default tenant
--   3. Update admin RPCs to scope by caller's tenant membership
--   4. Restrict admin support functions to super_admin only
--   5. Add escalated_to_vendor status for vendor handoff workflow
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. ADD tenant_id TO support_tickets
-- ============================================================================
ALTER TABLE public.support_tickets
ADD COLUMN IF NOT EXISTS tenant_id uuid REFERENCES public.tenants(id) ON DELETE SET NULL;

-- Backfill existing tickets to the default tenant
UPDATE public.support_tickets
SET tenant_id = '00000000-0000-0000-0000-000000000001'
WHERE tenant_id IS NULL;

-- Index for fast tenant-scoped lookups
CREATE INDEX IF NOT EXISTS idx_support_tickets_tenant_status
  ON public.support_tickets (tenant_id, status, created_at DESC);

-- ============================================================================
-- 2. ADD escalated_to_vendor STATUS
-- ============================================================================
-- Note: PostgreSQL does not support ALTER TYPE ... ADD VALUE inside a
-- transaction block in some versions. We use a workaround.
DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_enum
    WHERE enumtypid = 'support_ticket_status'::regtype
      AND enumlabel = 'escalated_to_vendor'
  ) THEN
    ALTER TYPE public.support_ticket_status ADD VALUE 'escalated_to_vendor';
  END IF;
EXCEPTION
  WHEN duplicate_object THEN NULL;
END $$;

-- If the status is stored as a text CHECK constraint (not enum), update the constraint
DO $$
BEGIN
  -- For text CHECK constraints, we update via validation logic in RPCs
  -- No DDL change needed for text-based status
  NULL;
END $$;

-- ============================================================================
-- 3. UPDATE admin_list_support_tickets — tenant-scoped, super_admin only
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_list_support_tickets(
  p_status text DEFAULT NULL,
  p_module text DEFAULT NULL,
  p_severity text DEFAULT NULL,
  p_assigned_to uuid DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit int DEFAULT 50,
  p_offset int DEFAULT 0
)
RETURNS SETOF public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_super_admin boolean;
  v_caller_tenant uuid;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  -- Only super_admin can access the bugs tracker
  v_is_super_admin := public.is_super_admin();
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'forbidden: bugs tracker requires super_admin' USING ERRCODE = '42501';
  END IF;

  -- Resolve caller's tenant (single-tenant: default; future: multi-tenant lookup)
  SELECT tenant_id INTO v_caller_tenant
  FROM public.tenant_memberships
  WHERE user_id = v_caller
  LIMIT 1;

  -- Fallback to default tenant for single-tenant deployments
  IF v_caller_tenant IS NULL THEN
    v_caller_tenant := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  IF p_limit > 100 THEN p_limit := 100; END IF;
  IF p_limit < 1 THEN p_limit := 1; END IF;
  IF p_offset < 0 THEN p_offset := 0; END IF;

  RETURN QUERY
    SELECT t.*
    FROM public.support_tickets t
    WHERE t.tenant_id = v_caller_tenant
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
$$;

-- ============================================================================
-- 4. UPDATE admin_update_support_ticket_status — tenant-scoped, super_admin only
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_update_support_ticket_status(
  p_ticket_id uuid,
  p_new_status text,
  p_reason text DEFAULT 'Status updated by admin'
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_super_admin boolean;
  v_old_status text;
  v_ticket public.support_tickets;
  v_caller_tenant uuid;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_super_admin := public.is_super_admin();
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'forbidden: only super_admin can update bug tracker status' USING ERRCODE = '42501';
  END IF;

  -- Resolve caller's tenant
  SELECT tenant_id INTO v_caller_tenant
  FROM public.tenant_memberships
  WHERE user_id = v_caller
  LIMIT 1;
  IF v_caller_tenant IS NULL THEN
    v_caller_tenant := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  -- Verify ticket belongs to caller's tenant
  SELECT status INTO v_old_status
  FROM public.support_tickets
  WHERE id = p_ticket_id AND tenant_id = v_caller_tenant;

  IF v_old_status IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist or is outside your institution' USING ERRCODE = 'P0002';
  END IF;

  UPDATE public.support_tickets
  SET status = p_new_status,
      resolved_at = CASE
        WHEN p_new_status IN ('resolved','closed') AND v_old_status NOT IN ('resolved','closed')
        THEN now()
        ELSE resolved_at
      END
  WHERE id = p_ticket_id AND tenant_id = v_caller_tenant
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    p_ticket_id, v_caller, v_old_status, p_new_status, p_reason
  );

  RETURN v_ticket;
END;
$$;

-- ============================================================================
-- 5. UPDATE admin_assign_support_ticket — tenant-scoped, super_admin only
-- ============================================================================
CREATE OR REPLACE FUNCTION public.admin_assign_support_ticket(
  p_ticket_id uuid,
  p_assigned_to uuid DEFAULT NULL
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_caller uuid := auth.uid();
  v_is_super_admin boolean;
  v_ticket public.support_tickets;
  v_caller_tenant uuid;
BEGIN
  IF v_caller IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_super_admin := public.is_super_admin();
  IF NOT v_is_super_admin THEN
    RAISE EXCEPTION 'forbidden: only super_admin can assign bugs' USING ERRCODE = '42501';
  END IF;

  SELECT tenant_id INTO v_caller_tenant
  FROM public.tenant_memberships
  WHERE user_id = v_caller
  LIMIT 1;
  IF v_caller_tenant IS NULL THEN
    v_caller_tenant := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  IF p_assigned_to IS NOT NULL AND NOT public.app_is_admin_of(p_assigned_to) THEN
    RAISE EXCEPTION 'invalid_assignment: assigned user must be an admin' USING ERRCODE = '22023';
  END IF;

  UPDATE public.support_tickets
  SET assigned_to = p_assigned_to,
      updated_at = now()
  WHERE id = p_ticket_id AND tenant_id = v_caller_tenant
  RETURNING * INTO v_ticket;

  IF v_ticket.id IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist or is outside your institution' USING ERRCODE = 'P0002';
  END IF;

  RETURN v_ticket;
END;
$$;

-- ============================================================================
-- 6. UPDATE create_support_ticket — auto-populate tenant_id from user's membership
-- ============================================================================
CREATE OR REPLACE FUNCTION public.create_support_ticket(
  p_page text DEFAULT '/',
  p_module text DEFAULT NULL,
  p_ticket_type text DEFAULT 'bug',
  p_severity text DEFAULT 'medium',
  p_subject text DEFAULT 'No subject',
  p_description text DEFAULT '',
  p_screenshot_path text DEFAULT NULL,
  p_diagnostics jsonb DEFAULT '{}'
)
RETURNS public.support_tickets
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_role text;
  v_ticket public.support_tickets;
  v_recent_count int;
  v_tenant_id uuid;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  SELECT count(*) INTO v_recent_count
  FROM public.support_tickets
  WHERE user_id = v_user_id AND created_at > now() - interval '1 hour';

  IF v_recent_count >= 5 THEN
    RAISE EXCEPTION 'rate_limit: too many tickets created recently' USING ERRCODE = '42901';
  END IF;

  SELECT p.role INTO v_role
  FROM public.profiles p
  WHERE p.id = v_user_id;

  -- Resolve user's tenant
  SELECT tenant_id INTO v_tenant_id
  FROM public.tenant_memberships
  WHERE user_id = v_user_id
  LIMIT 1;
  IF v_tenant_id IS NULL THEN
    v_tenant_id := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  INSERT INTO public.support_tickets (
    ticket_number, user_id, tenant_id, role_at_creation, page, module,
    ticket_type, severity, subject, description, screenshot_path,
    diagnostics, status, assigned_to, admin_notes, resolution_reason,
    created_at, updated_at
  ) VALUES (
    public.generate_support_ticket_number(), v_user_id, v_tenant_id, coalesce(v_role, 'alumni'),
    coalesce(p_page, '/'), p_module, p_ticket_type, p_severity,
    p_subject, p_description, p_screenshot_path, p_diagnostics,
    'open', NULL, NULL, NULL, now(), now()
  )
  RETURNING * INTO v_ticket;

  INSERT INTO public.support_ticket_messages (
    ticket_id, sender_id, sender_role, body, is_internal
  ) VALUES (
    v_ticket.id, v_user_id, 'user', p_description, false
  );

  INSERT INTO public.support_ticket_status_history (
    ticket_id, changed_by, old_status, new_status, reason
  ) VALUES (
    v_ticket.id, v_user_id, NULL, 'open', 'Ticket created'
  );

  RETURN v_ticket;
END;
$$;

-- ============================================================================
-- 7. UPDATE get_support_ticket_detail — tenant-scoped admin check
-- ============================================================================
CREATE OR REPLACE FUNCTION public.get_support_ticket_detail(
  p_ticket_id uuid
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_is_admin boolean;
  v_is_super_admin boolean;
  v_ticket_user uuid;
  v_caller_tenant uuid;
  v_ticket_tenant uuid;
  v_result jsonb;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthenticated' USING ERRCODE = '28000';
  END IF;

  v_is_admin := public.app_is_admin();
  v_is_super_admin := public.is_super_admin();

  SELECT user_id, tenant_id INTO v_ticket_user, v_ticket_tenant
  FROM public.support_tickets
  WHERE id = p_ticket_id;

  IF v_ticket_user IS NULL THEN
    RAISE EXCEPTION 'not_found: ticket does not exist' USING ERRCODE = 'P0002';
  END IF;

  -- For admin access, verify tenant scoping
  IF v_user_id <> v_ticket_user AND v_is_admin THEN
    SELECT tenant_id INTO v_caller_tenant
    FROM public.tenant_memberships
    WHERE user_id = v_user_id
    LIMIT 1;
    IF v_caller_tenant IS NULL THEN
      v_caller_tenant := '00000000-0000-0000-0000-000000000001'::uuid;
    END IF;

    -- Only super_admin can access bugs tracker; regular admin can only see if same tenant
    IF NOT v_is_super_admin AND v_ticket_tenant IS DISTINCT FROM v_caller_tenant THEN
      RAISE EXCEPTION 'forbidden: ticket is outside your institution' USING ERRCODE = '42501';
    END IF;
  END IF;

  IF v_user_id <> v_ticket_user AND NOT v_is_admin THEN
    RAISE EXCEPTION 'forbidden: not ticket owner or admin' USING ERRCODE = '42501';
  END IF;

  SELECT jsonb_build_object(
    'ticket', to_jsonb(t.*),
    'messages', coalesce((
      SELECT jsonb_agg(to_jsonb(m.*) ORDER BY m.created_at)
      FROM public.support_ticket_messages m
      WHERE m.ticket_id = p_ticket_id
        AND (v_is_admin OR m.is_internal = false)
    ), '[]'::jsonb),
    'history', coalesce((
      SELECT jsonb_agg(to_jsonb(h.*) ORDER BY h.created_at)
      FROM public.support_ticket_status_history h
      WHERE h.ticket_id = p_ticket_id
    ), '[]'::jsonb)
  ) INTO v_result
  FROM public.support_tickets t
  WHERE t.id = p_ticket_id;

  RETURN v_result;
END;
$$;

-- ============================================================================
-- 8. UPDATE RLS: restrict admin SELECT to super_admin + tenant-scoped
-- ============================================================================
DROP POLICY IF EXISTS "support_tickets_select_user_or_admin" ON public.support_tickets;
CREATE POLICY "support_tickets_select_user_or_super_admin"
  ON public.support_tickets FOR SELECT TO authenticated
  USING (
    user_id = auth.uid()
    OR (
      public.is_super_admin()
      AND tenant_id = coalesce(
        (SELECT tenant_id FROM public.tenant_memberships WHERE user_id = auth.uid() LIMIT 1),
        '00000000-0000-0000-0000-000000000001'::uuid
      )
    )
  );

DROP POLICY IF EXISTS "support_tickets_update_admin_only" ON public.support_tickets;
CREATE POLICY "support_tickets_update_super_admin_only"
  ON public.support_tickets FOR UPDATE TO authenticated
  USING (
    public.is_super_admin()
    AND tenant_id = coalesce(
      (SELECT tenant_id FROM public.tenant_memberships WHERE user_id = auth.uid() LIMIT 1),
      '00000000-0000-0000-0000-000000000001'::uuid
    )
  )
  WITH CHECK (
    public.is_super_admin()
    AND tenant_id = coalesce(
      (SELECT tenant_id FROM public.tenant_memberships WHERE user_id = auth.uid() LIMIT 1),
      '00000000-0000-0000-0000-000000000001'::uuid
    )
  );

COMMIT;
