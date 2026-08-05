-- ============================================================
-- Migration: Add Contribution Edit & Delete RPCs
-- Date: 2026-08-04
-- Scope: Allow contributors to edit (note/anonymity) or soft-delete
--        their own contributions while still in 'pending' status.
-- ============================================================

-- ── update_alumni_giving_contribution ──
-- Allows a contributor to update contributor_note and is_anonymous
-- on their own contribution, but ONLY if the status is 'pending'
-- (i.e. not yet verified by an admin).
CREATE OR REPLACE FUNCTION public.update_alumni_giving_contribution(
  p_contribution_id uuid,
  p_contributor_note text,
  p_is_anonymous boolean
) RETURNS public.alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_user_id uuid := auth.uid();
BEGIN
  -- 1. Authentication check
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  -- 2. Fetch the contribution with tenant isolation
  SELECT * INTO v_contribution
  FROM public.alumni_giving_contributions
  WHERE id = p_contribution_id
    AND tenant_id = public.current_tenant_id();

  -- 3. Verify the contribution exists
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found' USING ERRCODE = 'P0002';
  END IF;

  -- 4. Verify the caller is the contributor
  IF v_contribution.contributor_id != v_user_id THEN
    RAISE EXCEPTION 'You can only update your own contribution' USING ERRCODE = '42501';
  END IF;

  -- 5. Only allow updates while the contribution is still pending
  IF v_contribution.status != 'pending' THEN
    RAISE EXCEPTION 'Contributions can only be edited while pending. Current status: %', v_contribution.status
      USING ERRCODE = '55006';
  END IF;

  -- 6. Apply the update
  UPDATE public.alumni_giving_contributions
  SET contributor_note = p_contributor_note,
      is_anonymous = p_is_anonymous,
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  -- 7. Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, source, tenant_id
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, v_user_id, public.get_user_role(v_user_id),
    'contribution_updated', 'Contribution updated by contributor',
    NULL,
    jsonb_build_object('contributor_note', p_contributor_note, 'is_anonymous', p_is_anonymous),
    'rpc', public.current_tenant_id()
  );

  RETURN v_contribution;
END;
$$;

-- ── delete_alumni_giving_contribution ──
-- Allows a contributor to soft-delete (cancel) their own contribution,
-- but ONLY if the status is 'pending' (i.e. not yet verified by an admin).
-- The row is not physically removed; status is set to 'cancelled'.
CREATE OR REPLACE FUNCTION public.delete_alumni_giving_contribution(
  p_contribution_id uuid
) RETURNS public.alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO public, pg_temp
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_user_id uuid := auth.uid();
BEGIN
  -- 1. Authentication check
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '42501';
  END IF;

  -- 2. Fetch the contribution with tenant isolation
  SELECT * INTO v_contribution
  FROM public.alumni_giving_contributions
  WHERE id = p_contribution_id
    AND tenant_id = public.current_tenant_id();

  -- 3. Verify the contribution exists
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found' USING ERRCODE = 'P0002';
  END IF;

  -- 4. Verify the caller is the contributor
  IF v_contribution.contributor_id != v_user_id THEN
    RAISE EXCEPTION 'You can only delete your own contribution' USING ERRCODE = '42501';
  END IF;

  -- 5. Only allow deletion while the contribution is still pending
  IF v_contribution.status != 'pending' THEN
    RAISE EXCEPTION 'Contributions can only be deleted while pending. Current status: %', v_contribution.status
      USING ERRCODE = '55006';
  END IF;

  -- 6. Soft delete — set status to 'cancelled'
  UPDATE public.alumni_giving_contributions
  SET status = 'cancelled',
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  -- 7. Audit log
  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, source, tenant_id
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, v_user_id, public.get_user_role(v_user_id),
    'contribution_deleted', 'Contribution soft-deleted (cancelled) by contributor',
    jsonb_build_object('status', 'pending'),
    jsonb_build_object('status', 'cancelled'),
    'rpc', public.current_tenant_id()
  );

  RETURN v_contribution;
END;
$$;

-- Grant anon EXECUTE so PostgREST includes these functions in its schema cache.
-- Authorization is enforced inside the function body via auth.uid() checks.
GRANT EXECUTE ON FUNCTION public.update_alumni_giving_contribution(uuid, text, boolean) TO anon, authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.delete_alumni_giving_contribution(uuid) TO anon, authenticated, service_role;
