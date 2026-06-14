-- ============================================================================
-- Alumni Giving Hub — Admin Queue RPC Security Patch
-- Date: 2026-06-14
-- Scope: Add explicit admin guard to get_alumni_giving_admin_queue RPC.
-- Reason: Defense-in-depth. Admin-only RPCs must reject non-admin callers
--         regardless of frontend route guards or RLS table policies.
-- Risk: None. The RPC is only called from admin-only UI (AdminAlumniGivingPage).
-- Rollback: Replace function with pre-patch definition (remove admin check).
-- ============================================================================

BEGIN;

CREATE OR REPLACE FUNCTION public.get_alumni_giving_admin_queue(
  p_status_filter text DEFAULT NULL::text
)
RETURNS TABLE (
  contribution_id uuid,
  giving_item_id uuid,
  item_title text,
  contributor_id uuid,
  contributor_name text,
  contributor_email text,
  amount numeric,
  currency text,
  status public.alumni_giving_contribution_status,
  proof_reference text,
  proof_upload_url text,
  is_anonymous boolean,
  contributor_note text,
  submitted_at timestamp with time zone,
  created_at timestamp with time zone
)
LANGUAGE plpgsql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  -- Defense-in-depth: reject non-admin callers explicitly
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  RETURN QUERY
  SELECT
    c.id AS contribution_id,
    c.giving_item_id,
    agi.title AS item_title,
    c.contributor_id,
    COALESCE(p.full_name, p.first_name || ' ' || p.last_name) AS contributor_name,
    p.email AS contributor_email,
    c.amount,
    c.currency,
    c.status,
    c.proof_reference,
    c.proof_upload_url,
    c.is_anonymous,
    c.contributor_note,
    c.submitted_at,
    c.created_at
  FROM public.alumni_giving_contributions c
  JOIN public.alumni_giving_items agi ON agi.id = c.giving_item_id
  LEFT JOIN public.profiles p ON p.id = c.contributor_id
  WHERE c.status = COALESCE(p_status_filter::public.alumni_giving_contribution_status, c.status)
    AND (
      p_status_filter IS NOT NULL
      OR c.status IN ('payment_submitted', 'admin_verified')
    )
  ORDER BY c.submitted_at DESC NULLS LAST;
END;
$$;

GRANT EXECUTE ON FUNCTION public.get_alumni_giving_admin_queue(text) TO authenticated;

COMMIT;
