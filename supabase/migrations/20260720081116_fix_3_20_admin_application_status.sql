-- FC-018 P2: Admin placement job application status update
-- Provides a recursion-safe, RLS-bypass path for placement officers to read and
-- update a single job_application. The existing client-side SELECT on
-- job_applications triggers infinite recursion in company_team_members RLS, so
-- this RPC is used by the new /admin/jobs/applications/:id page.

CREATE OR REPLACE FUNCTION public.get_admin_job_application(p_application_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_app jsonb;
BEGIN
  SELECT to_jsonb(t) INTO v_app
  FROM (
    SELECT
      ja.id,
      ja.job_id,
      ja.user_id,
      ja.status,
      ja.cover_letter,
      ja.applied_at,
      ja.created_at,
      ja.updated_at,
      j.title AS job_title,
      j.tenant_id,
      c.name AS company_name,
      p.full_name AS applicant_name,
      p.email AS applicant_email
    FROM public.job_applications ja
    JOIN public.jobs j ON j.id = ja.job_id
    LEFT JOIN public.companies c ON c.id = j.company_id
    LEFT JOIN public.profiles p ON p.id = ja.user_id
    WHERE ja.id = p_application_id
  ) t;

  RETURN v_app;
END;
$$;

ALTER FUNCTION public.get_admin_job_application(p_application_id uuid) OWNER TO postgres;

CREATE OR REPLACE FUNCTION public.set_admin_job_application_status(
  p_application_id uuid,
  p_status text,
  p_notes text DEFAULT NULL
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_app public.job_applications%ROWTYPE;
  v_tenant_id uuid;
  v_old_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authenticated');
  END IF;

  SELECT * INTO v_app FROM public.job_applications WHERE id = p_application_id;
  IF v_app.id IS NULL THEN
    RETURN jsonb_build_object('success', false, 'error', 'Application not found');
  END IF;

  SELECT j.tenant_id INTO v_tenant_id FROM public.jobs j WHERE j.id = v_app.job_id;

  -- Only placement staff for the job's tenant may update application status.
  IF NOT public.fc_is_placement_staff(v_tenant_id) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Not authorized');
  END IF;

  IF p_status NOT IN (
    'new', 'submitted', 'under_review', 'shortlisted', 'interviewing',
    'offered', 'hired', 'rejected', 'withdrawn'
  ) THEN
    RETURN jsonb_build_object('success', false, 'error', 'Invalid status value');
  END IF;

  v_old_status := v_app.status;

  UPDATE public.job_applications
  SET
    status = p_status,
    updated_at = now()
  WHERE id = p_application_id;

  -- Audit event expected by the V2 pilot E2E test matrix.
  INSERT INTO public.audit_events (
    scope_type, tenant_id, actor_id, actor_tenant_role, action_code,
    entity_type, entity_id, before_data, after_data, metadata, created_at
  ) VALUES (
    'tenant',
    v_tenant_id,
    v_user_id,
    public.get_user_role(v_user_id)::public.tenant_role_enum,
    'job_application.status_updated',
    'job_application',
    p_application_id,
    jsonb_build_object('status', v_old_status),
    jsonb_build_object('status', p_status),
    jsonb_build_object('notes', p_notes),
    now()
  );

  RETURN jsonb_build_object(
    'success', true,
    'application_id', p_application_id,
    'status', p_status
  );
END;
$$;

ALTER FUNCTION public.set_admin_job_application_status(uuid, text, text) OWNER TO postgres;

-- Lock down execution: authenticated only, never anon.
REVOKE EXECUTE ON FUNCTION public.get_admin_job_application(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.get_admin_job_application(uuid) TO authenticated, service_role;

REVOKE EXECUTE ON FUNCTION public.set_admin_job_application_status(uuid, text, text) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION public.set_admin_job_application_status(uuid, text, text) TO authenticated, service_role;
