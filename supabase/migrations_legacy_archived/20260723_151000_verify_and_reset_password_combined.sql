-- Combined security-question verification + password reset
-- Eliminates the need to return a plaintext reset token to the client
-- Security audit chunk BO fix (2026-07-23)

CREATE OR REPLACE FUNCTION public.verify_and_reset_password_combined(
  p_email text,
  p_answer text,
  p_new_password text,
  p_ip_address text DEFAULT NULL
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_rate_check jsonb;
  v_profile_id uuid;
  v_stored_hash text;
  v_email_normalized text;
  v_answer_matches boolean;
  v_reset_token text;
  v_token_hash text;
  v_expires_at timestamptz;
  v_failed_count int;
  v_remaining int;
  v_bcrypt_hash text;
BEGIN
  v_email_normalized := lower(trim(p_email));

  IF v_email_normalized IS NULL OR v_email_normalized = '' THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_email', 'message', 'Email is required.');
  END IF;

  IF p_answer IS NULL OR length(trim(p_answer)) < 1 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_answer', 'message', 'Answer is required.');
  END IF;

  IF p_new_password IS NULL OR length(p_new_password) < 12 THEN
    RETURN jsonb_build_object('success', false, 'error', 'invalid_password', 'message', 'Password must be at least 12 characters.');
  END IF;

  -- Rate limit check
  v_rate_check := public._check_sq_rate_limit(v_email_normalized, p_ip_address, 'verify');
  IF NOT (v_rate_check->>'allowed')::boolean THEN
    RETURN jsonb_build_object('success', false, 'error', v_rate_check->>'reason', 'message', v_rate_check->>'message', 'lockout_until', v_rate_check->>'lockout_until');
  END IF;

  -- Look up profile + stored answer hash
  SELECT p.id, sq.answer_hash
  INTO v_profile_id, v_stored_hash
  FROM public.profiles p
  JOIN auth.users u ON u.id = p.id
  LEFT JOIN public.security_questions sq ON sq.profile_id = p.id
  WHERE u.email = v_email_normalized;

  IF v_profile_id IS NULL OR v_stored_hash IS NULL THEN
    PERFORM public._record_sq_attempt(v_email_normalized, p_ip_address, 'verify', false);
    PERFORM pg_sleep(0.2 + random() * 0.3);
    RETURN jsonb_build_object('success', false, 'error', 'verification_failed', 'message', 'Unable to verify. Please check your email and answer, or use email reset.');
  END IF;

  -- Verify answer
  v_answer_matches := v_stored_hash = crypt(lower(trim(p_answer)), v_stored_hash);
  PERFORM public._record_sq_attempt(v_email_normalized, p_ip_address, 'verify', v_answer_matches);

  IF NOT v_answer_matches THEN
    SELECT count(*) INTO v_failed_count
    FROM public.security_question_attempts
    WHERE email = v_email_normalized
      AND attempt_type = 'verify'
      AND success = false
      AND created_at > now() - interval '30 minutes';

    v_remaining := 3 - v_failed_count;
    IF v_remaining <= 0 THEN
      RETURN jsonb_build_object('success', false, 'error', 'account_locked', 'message', 'Too many failed attempts. Your account is temporarily locked. Please use email reset or try again in 30 minutes.');
    ELSE
      RETURN jsonb_build_object('success', false, 'error', 'wrong_answer', 'message', 'Incorrect answer. ' || v_remaining || ' attempt(s) remaining.', 'remaining_attempts', v_remaining);
    END IF;
  END IF;

  -- Answer verified — generate token (internal only, never returned)
  v_reset_token := encode(gen_random_bytes(32), 'hex');
  v_token_hash := encode(digest(v_reset_token, 'sha256'), 'hex');
  v_expires_at := now() + interval '15 minutes';

  UPDATE public.password_reset_tokens
  SET used_at = now()
  WHERE profile_id = v_profile_id AND used_at IS NULL;

  INSERT INTO public.password_reset_tokens (profile_id, token_hash, expires_at)
  VALUES (v_profile_id, v_token_hash, v_expires_at);

  -- Update password directly in auth.users (bcrypt hash)
  v_bcrypt_hash := crypt(p_new_password, gen_salt('bf', 10));
  UPDATE auth.users
  SET encrypted_password = v_bcrypt_hash,
      updated_at = now(),
      last_password_change = now()
  WHERE id = v_profile_id;

  -- Mark token as used immediately
  UPDATE public.password_reset_tokens
  SET used_at = now()
  WHERE token_hash = v_token_hash;

  -- Log events
  INSERT INTO public.activity_events (
    actor_id, category, action_code, action_label,
    entity_type, entity_id, metadata
  ) VALUES (
    v_profile_id, 'update', 'password_reset_completed', 'Password reset completed via security question (combined flow)',
    'profile', v_profile_id, jsonb_build_object('method', 'security_question_combined', 'ip', p_ip_address)
  );

  RETURN jsonb_build_object('success', true, 'message', 'Password reset successfully. You can now log in with your new password.');
END;
$function$;

-- Revoke anon access (security: only authenticated or service_role should call)
REVOKE EXECUTE ON FUNCTION public.verify_and_reset_password_combined(text, text, text, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION public.verify_and_reset_password_combined(text, text, text, text) TO authenticated, service_role;
