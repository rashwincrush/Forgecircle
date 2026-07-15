-- ============================================================================
-- FC-018 P2/P3: Ownership hardening + PII redaction + offer letter audit
-- ============================================================================
-- FIXES:
--   P2-3: set_application_status now uses app_can_manage_job_applications
--         (instead of posted_by-only check) for stronger ownership enforcement
--   P3-1: get_applications_for_job_v2 now redacts applicant_email and resume_url
--         for rejected candidates (employer module only, DPDP compliance)
--   P3-2: send_offer_letter now writes to job_application_audit table
--
-- APPROVED BY: Ashwin (Employer-only redaction, FounderCEO+CTO+PM council)
-- NOTE: Seed file uses degree_program codes from degree_programs lookup table (BTECH, MBA, etc.)
-- ============================================================================

-- ─── P2-3: Strengthen set_application_status ownership check ───────────────

CREATE OR REPLACE FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text" DEFAULT NULL::"text",
    "p_rejection_reason" "text" DEFAULT NULL::"text",
    "p_internal_notes" "text" DEFAULT NULL::"text"
) RETURNS "void"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
AS $$
DECLARE
    v_user_id UUID := auth.uid();
    v_applicant_id UUID;
    v_job_id UUID;
    v_old_status TEXT;
    v_job_title TEXT;
BEGIN
    IF v_user_id IS NULL THEN
        RAISE EXCEPTION 'Not authenticated';
    END IF;

    SELECT ja.applicant_id, j.id, ja.status, j.title
    INTO v_applicant_id, v_job_id, v_old_status, v_job_title
    FROM public.job_applications ja
    JOIN public.jobs j ON ja.job_id = j.id
    WHERE ja.id = p_application_id;

    IF v_job_id IS NULL THEN
        RAISE EXCEPTION 'Application not found';
    END IF;

    -- P2-3: Use app_can_manage_job_applications for stronger ownership check
    -- This checks posted_by, created_by, user_id, company owner, role, approval, active
    -- Falls back to is_site_admin for admins
    IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id)
       AND NOT public.is_site_admin() THEN
        RAISE EXCEPTION 'Not authorized';
    END IF;

    -- FC-017 P2-1: Enforce state-transition matrix
    IF NOT public.is_valid_status_transition(v_old_status, p_status) THEN
        RAISE EXCEPTION 'Invalid status transition from % to %', v_old_status, p_status
        USING ERRCODE = 'P0001';
    END IF;

    -- Skip audit + notification if status is unchanged (no-op)
    IF p_status = v_old_status THEN
        RETURN;
    END IF;

    UPDATE public.job_applications
    SET
        status = p_status,
        rejection_reason = CASE WHEN p_status = 'rejected' THEN p_rejection_reason ELSE rejection_reason END,
        internal_notes = COALESCE(p_internal_notes, internal_notes),
        last_status_changed_at = NOW(),
        status_changed_by = v_user_id,
        updated_at = NOW()
    WHERE id = p_application_id;

    -- Send notification to applicant
    IF p_status NOT IN ('submitted', 'applied') AND v_applicant_id IS NOT NULL THEN
        INSERT INTO public.notifications (
            recipient_id, type, title, message, link, metadata, created_at
        ) VALUES (
            v_applicant_id,
            'job_application_status_change',
            'Application Status Updated',
            format('Status: %s', p_status),
            '/my-applications',
            jsonb_build_object(
                'application_id', p_application_id,
                'new_status', p_status,
                'has_rejection_reason', p_rejection_reason IS NOT NULL
            ),
            NOW()
        );
    END IF;

    -- Write activity log
    INSERT INTO public.activity_logs (
        profile_id, action, entity_type, entity_id, details, created_at
    ) VALUES (
        v_user_id,
        'update_application_status',
        'job_application',
        p_application_id::text,
        jsonb_build_object('old_status', v_old_status, 'new_status', p_status),
        NOW()
    );

    -- FC-018 P2-1: Write to dedicated audit table
    INSERT INTO public.job_application_audit (
        application_id, job_id, applicant_id, actor_id, actor_role, source,
        old_status, new_status, reason, metadata
    ) VALUES (
        p_application_id,
        v_job_id,
        v_applicant_id,
        v_user_id,
        COALESCE(public.get_user_role(v_user_id), 'employer'),
        'employer_single',
        v_old_status,
        p_status,
        COALESCE(p_rejection_reason, p_notes),
        jsonb_build_object(
            'job_title', v_job_title,
            'has_rejection_reason', p_rejection_reason IS NOT NULL,
            'has_internal_notes', p_internal_notes IS NOT NULL
        )
    );
END;
$$;

ALTER FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text",
    "p_rejection_reason" "text",
    "p_internal_notes" "text"
) OWNER TO "postgres";

-- ─── P3-1: Redact PII for rejected candidates in employer view ─────────────

CREATE OR REPLACE FUNCTION "public"."get_applications_for_job_v2"(
    "p_job_id" "uuid",
    "p_limit" "integer" DEFAULT 50,
    "p_offset" "integer" DEFAULT 0
) RETURNS TABLE(
    "id" "uuid",
    "applicant_id" "uuid",
    "job_id" "uuid",
    "status" "text",
    "created_at" "timestamp with time zone",
    "applicant_name" "text",
    "applicant_email" "text",
    "resume_url" "text",
    "rejection_reason" "text",
    "employer_internal_notes" "text",
    "total_count" "bigint",
    "placement_status" "text",
    "placement_drive_id" "uuid"
)
    LANGUAGE "sql" STABLE SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
AS $function$
  with role_name as (
    select coalesce(
      nullif(current_setting('request.jwt.claims', true), '')::jsonb -> 'app_metadata' ->> 'role',
      nullif(current_setting('request.jwt.claims', true), '')::jsonb ->> 'role',
      'alumni'
    ) as r
  ),
  owner_ok as (
    select 1
    from public.jobs j, role_name rn
    where j.id = p_job_id
      and (
        rn.r in ('admin','super_admin','placement_officer')
        or j.created_by = auth.uid()
        or j.posted_by  = auth.uid()
        or j.user_id    = auth.uid()
      )
  ),
  base as (
    select
      a.id, a.applicant_id, a.job_id, a.status, a.created_at, a.resume_url,
      a.rejection_reason,
      a.employer_internal_notes,
      a.placement_status,
      a.placement_drive_id,
      coalesce(p.full_name, concat_ws(' ', p.first_name, p.last_name)) as applicant_name,
      p.email as applicant_email_raw
    from public.job_applications a
    join owner_ok ok on true
    join public.profiles p on p.id = a.applicant_id
    where a.job_id = p_job_id
  ),
  total as (
    select count(*) as cnt from base
  )
  select
    b.id,
    b.applicant_id,
    b.job_id,
    b.status,
    b.created_at,
    b.applicant_name,
    -- P3-1: Redact email for rejected candidates (DPDP compliance)
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.applicant_email_raw END as applicant_email,
    -- P3-1: Redact resume_url for rejected candidates
    CASE WHEN b.status = 'rejected' THEN NULL ELSE b.resume_url END as resume_url,
    b.rejection_reason,
    b.employer_internal_notes,
    t.cnt as total_count,
    b.placement_status,
    b.placement_drive_id
  from base b
  cross join total t
  order by b.created_at desc
  limit p_limit
  offset p_offset;
$function$;

ALTER FUNCTION "public"."get_applications_for_job_v2"(
    "p_job_id" "uuid",
    "p_limit" "integer",
    "p_offset" "integer"
) OWNER TO "postgres";

-- ─── P3-2: Add audit table write to send_offer_letter ──────────────────────

CREATE OR REPLACE FUNCTION "public"."send_offer_letter"(
    "p_application_id" "uuid",
    "p_file_path" "text",
    "p_file_name" "text",
    "p_notes" "text" DEFAULT NULL::"text",
    "p_expires_at" "timestamp with time zone" DEFAULT NULL::"timestamp with time zone"
) RETURNS "jsonb"
    LANGUAGE "plpgsql" SECURITY DEFINER
    SET "search_path" TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_user_id uuid := auth.uid();
  v_applicant_id uuid;
  v_job_id uuid;
  v_offer_id uuid;
  v_old_status TEXT;
  v_job_title TEXT;
BEGIN
  IF v_user_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Not authenticated'); END IF;
  SELECT ja.applicant_id, ja.job_id, ja.status, j.title
  INTO v_applicant_id, v_job_id, v_old_status, v_job_title
  FROM public.job_applications ja
  JOIN public.jobs j ON j.id = ja.job_id
  WHERE ja.id = p_application_id;
  IF v_job_id IS NULL THEN RETURN jsonb_build_object('success', false, 'error', 'Application not found'); END IF;
  IF NOT public.app_can_manage_job_applications(v_job_id, v_user_id) THEN RETURN jsonb_build_object('success', false, 'error', 'Not authorized'); END IF;
  IF p_expires_at IS NOT NULL AND p_expires_at <= now() THEN RETURN jsonb_build_object('success', false, 'error', 'Expiration time must be in the future'); END IF;

  UPDATE public.job_applications
  SET offer_letter_url = p_file_path, status = 'offered', internal_notes = COALESCE(p_notes, internal_notes),
      last_status_changed_at = now(), status_changed_by = v_user_id, updated_at = now()
  WHERE id = p_application_id;

  INSERT INTO public.offer_letters (application_id, job_id, employer_id, applicant_id, file_path, file_name, notes, status, sent_at, expires_at)
  VALUES (p_application_id, v_job_id, v_user_id, v_applicant_id, p_file_path, p_file_name, p_notes, 'sent', now(), p_expires_at)
  RETURNING id INTO v_offer_id;

  INSERT INTO public.notifications (recipient_id, type, title, message, link, metadata, created_at)
  VALUES (v_applicant_id, 'offer_letter_received', 'Offer Letter Available!', 'An employer has sent you an offer letter.', '/my-applications',
          jsonb_build_object('application_id', p_application_id, 'job_id', v_job_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  INSERT INTO public.activity_logs (profile_id, action, entity_type, entity_id, details, created_at)
  VALUES (v_user_id, 'send_offer_letter', 'job_application', p_application_id::text,
          jsonb_build_object('job_id', v_job_id, 'applicant_id', v_applicant_id, 'file_name', p_file_name, 'offer_id', v_offer_id, 'expires_at', p_expires_at), now());

  -- P3-2: Write to dedicated audit table
  INSERT INTO public.job_application_audit (
    application_id, job_id, applicant_id, actor_id, actor_role, source,
    old_status, new_status, reason, metadata
  ) VALUES (
    p_application_id,
    v_job_id,
    v_applicant_id,
    v_user_id,
    COALESCE(public.get_user_role(v_user_id), 'employer'),
    'employer_offer',
    v_old_status,
    'offered',
    p_notes,
    jsonb_build_object(
      'job_title', v_job_title,
      'file_name', p_file_name,
      'offer_id', v_offer_id,
      'expires_at', p_expires_at
    )
  );

  RETURN jsonb_build_object('success', true, 'message', 'Offer letter sent successfully', 'application_id', p_application_id, 'offer_id', v_offer_id);
EXCEPTION WHEN OTHERS THEN
  RETURN jsonb_build_object('success', false, 'error', SQLERRM);
END;
$function$;

ALTER FUNCTION "public"."send_offer_letter"(
    "p_application_id" "uuid",
    "p_file_path" "text",
    "p_file_name" "text",
    "p_notes" "text",
    "p_expires_at" "timestamp with time zone"
) OWNER TO "postgres";

COMMENT ON FUNCTION "public"."set_application_status"(
    "p_application_id" "uuid",
    "p_status" "text",
    "p_notes" "text",
    "p_rejection_reason" "text",
    "p_internal_notes" "text"
) IS 'Updates application status. Uses app_can_manage_job_applications for ownership (P2-3). Writes to job_application_audit (P2-1). Enforces is_valid_status_transition (FC-017 P2-1). Redacts nothing — redaction is in get_applications_for_job_v2 (P3-1).';
