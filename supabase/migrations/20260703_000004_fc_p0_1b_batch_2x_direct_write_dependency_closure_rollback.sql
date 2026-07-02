-- ============================================================================
-- FC-P0-1B Batch 2X rollback: restore pre-2X state
-- ============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- 1. Restore apply_job_ratelimited to Batch 2 guarded state
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.apply_job_ratelimited(
  p_job_id uuid,
  p_applicant_id uuid DEFAULT NULL::uuid,
  p_cover_letter text DEFAULT NULL::text,
  p_resume_path text DEFAULT NULL::text,
  p_full_name text DEFAULT NULL::text,
  p_email text DEFAULT NULL::text,
  p_phone text DEFAULT NULL::text,
  p_current_company text DEFAULT NULL::text,
  p_current_title text DEFAULT NULL::text,
  p_years_experience integer DEFAULT NULL::integer,
  p_skills text[] DEFAULT NULL::text[],
  p_portfolio_url text DEFAULT NULL::text,
  p_linkedin_url text DEFAULT NULL::text,
  p_expected_salary integer DEFAULT NULL::integer,
  p_notice_period_days integer DEFAULT NULL::integer,
  p_referral_source text DEFAULT NULL::text,
  p_custom_questions jsonb DEFAULT NULL::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id UUID := COALESCE(p_applicant_id, auth.uid());
  v_rate JSONB;
BEGIN
  -- FC-P0-1B: feature-flag gate
  PERFORM public.require_feature_flag('jobs_enabled');

  v_rate := public.check_rate_limit(v_user_id, 'apply_job', 20, 3600);
  IF NOT (v_rate->>'allowed')::BOOLEAN THEN
    RETURN jsonb_build_object('success', false, 'error', 'Rate limit exceeded. Max 20 applications per hour.');
  END IF;
  RETURN public.apply_job(p_job_id, p_applicant_id, p_cover_letter, p_resume_path, p_full_name, p_email, p_phone, p_current_company, p_current_title, p_years_experience, p_skills, p_portfolio_url, p_linkedin_url, p_expected_salary, p_notice_period_days, p_referral_source, p_custom_questions);
END;
$$;

GRANT EXECUTE ON FUNCTION public.apply_job_ratelimited(uuid, uuid, text, text, text, text, text, text, text, integer, text[], text, text, integer, integer, text, jsonb) TO authenticated;

-- ---------------------------------------------------------------------------
-- 2. Restore verify/confirm to pre-2X state (admin-only, no feature-flag guard)
-- ---------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public.verify_alumni_giving_contribution(
  p_contribution_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL::text
)
RETURNS alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
  v_new_status public.alumni_giving_contribution_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_verification_attempt_blocked', 'Self-verification attempt blocked',
      jsonb_build_object('reason', 'Verifier cannot verify their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  v_old_status := v_contribution.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_contribution.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify contributions with status payment_submitted. Current: %', v_contribution.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_contribution.status NOT IN ('payment_submitted', 'pending') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_contribution.status NOT IN ('pending', 'payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_contribution.status NOT IN ('admin_verified', 'confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_contribution.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE public.alumni_giving_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role,
    action_code, action_label, old_values, new_values, metadata, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_' || p_decision, 'Contribution ' || p_decision || ' by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', v_new_status::text, 'verified_by', auth.uid()),
    jsonb_build_object('notes', p_notes),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;

CREATE OR REPLACE FUNCTION public.confirm_alumni_giving_contribution(
  p_contribution_id uuid
)
RETURNS alumni_giving_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_contribution public.alumni_giving_contributions%ROWTYPE;
  v_old_status public.alumni_giving_contribution_status;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  SELECT * INTO v_contribution FROM public.alumni_giving_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  IF v_contribution.contributor_id = auth.uid() THEN
    INSERT INTO public.alumni_giving_audit_events (
      giving_item_id, contribution_id, actor_id, actor_role,
      action_code, action_label, metadata, source
    ) VALUES (
      v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
      'self_confirmation_attempt_blocked', 'Self-confirmation attempt blocked',
      jsonb_build_object('reason', 'Confirmer cannot confirm their own contribution'),
      'rpc'
    );
    RETURN NULL;
  END IF;

  IF v_contribution.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm contributions with status admin_verified. Current: %', v_contribution.status;
  END IF;

  v_old_status := v_contribution.status;

  UPDATE public.alumni_giving_contributions
  SET status = 'confirmed',
      verified_by = auth.uid(),
      verified_at = now(),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_contribution;

  INSERT INTO public.alumni_giving_audit_events (
    giving_item_id, contribution_id, actor_id, actor_role, action_code, action_label, old_values, new_values, source
  ) VALUES (
    v_contribution.giving_item_id, v_contribution.id, auth.uid(), public.get_user_role(auth.uid()),
    'contribution_confirmed', 'Contribution confirmed by admin',
    jsonb_build_object('status', v_old_status::text),
    jsonb_build_object('status', 'confirmed', 'verified_by', auth.uid()),
    'rpc'
  );

  RETURN v_contribution;
END;
$$;

GRANT EXECUTE ON FUNCTION public.verify_alumni_giving_contribution(uuid, text, text) TO authenticated;
GRANT EXECUTE ON FUNCTION public.confirm_alumni_giving_contribution(uuid) TO authenticated;

-- ---------------------------------------------------------------------------
-- 3. Drop feature-flag triggers added by Batch 2X
-- ---------------------------------------------------------------------------

DROP TRIGGER IF EXISTS trg_block_event_rsvp_when_disabled ON public.event_rsvps;
DROP FUNCTION IF EXISTS public.trg_block_event_rsvp_when_disabled();

DROP TRIGGER IF EXISTS trg_block_alumni_giving_contribution_when_disabled ON public.alumni_giving_contributions;
DROP FUNCTION IF EXISTS public.trg_block_alumni_giving_contribution_when_disabled();

COMMIT;
