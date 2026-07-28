-- ============================================================================
-- B2F Fix Mode — Layer 2a reconciliation
-- 2026-07-28
--
-- The Layer 2a functions from 2026-07-27 were written against the old
-- privacy_consents/consent_versions/connections tables and used events.owner_id.
-- The Phase-D cutover DB has:
--   - public.user_consents (instead of privacy_consents)
--   - public.events.organizer_id (instead of owner_id)
--   - no public.connections table
--
-- This migration makes the three Layer 2a functions runnable on the cutover DB.
-- ============================================================================

BEGIN;

-- ─── connections table (needed by request_connection_for_event) ─────────────

CREATE TABLE IF NOT EXISTS public.connections (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  requester_id  uuid,
  recipient_id  uuid,
  status        text DEFAULT 'pending' CHECK (status IN ('pending','accepted','declined','cancelled','removed','blocked')),
  created_at    timestamptz DEFAULT now(),
  updated_at    timestamptz DEFAULT now(),
  addressee_id  uuid,
  version       integer DEFAULT 1,
  e2e_run_id    text,
  CONSTRAINT connections_no_self CHECK (requester_id <> recipient_id)
);

CREATE UNIQUE INDEX IF NOT EXISTS ux_connections_requester_recipient
  ON public.connections (requester_id, recipient_id);

ALTER TABLE public.connections ENABLE ROW LEVEL SECURITY;

CREATE POLICY connections_select
  ON public.connections
  FOR SELECT TO authenticated
  USING (requester_id = auth.uid() OR recipient_id = auth.uid());

CREATE POLICY connections_insert
  ON public.connections
  FOR INSERT TO authenticated
  WITH CHECK (requester_id = auth.uid());

CREATE POLICY connections_update
  ON public.connections
  FOR UPDATE TO authenticated
  USING (requester_id = auth.uid() OR recipient_id = auth.uid())
  WITH CHECK (requester_id = auth.uid() OR recipient_id = auth.uid());


-- ─── request_connection_for_event ───────────────────────────────────────────

DROP FUNCTION IF EXISTS public.request_connection_for_event(uuid);

CREATE OR REPLACE FUNCTION public.request_connection_for_event(p_event_id uuid)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_organizer_id uuid;
  v_id uuid;
  v_status text;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT organizer_id INTO v_organizer_id
  FROM public.events
  WHERE id = p_event_id;

  IF v_organizer_id IS NULL OR v_organizer_id = v_user_id THEN
    RAISE EXCEPTION 'Invalid or self connection' USING ERRCODE = 'P0001';
  END IF;

  INSERT INTO public.connections (requester_id, recipient_id, status)
  VALUES (v_user_id, v_organizer_id, 'pending')
  ON CONFLICT (requester_id, recipient_id) DO NOTHING
  RETURNING id, status INTO v_id, v_status;

  IF v_id IS NULL THEN
    SELECT c.id, c.status
    INTO v_id, v_status
    FROM public.connections c
    WHERE c.requester_id = v_user_id
      AND c.recipient_id = v_organizer_id
    LIMIT 1;
  END IF;

  RETURN jsonb_build_object('id', v_id, 'status', v_status);
END;
$$;

ALTER FUNCTION public.request_connection_for_event(uuid) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.request_connection_for_event(uuid) TO "authenticated";


-- ─── get_my_consent_preferences ─────────────────────────────────────────────

DROP FUNCTION IF EXISTS public.get_my_consent_preferences();

CREATE OR REPLACE FUNCTION public.get_my_consent_preferences()
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  RETURN COALESCE(
    (SELECT jsonb_agg(jsonb_build_object(
      'consent_type', uc.consent_type,
      'granted',      uc.consent_given AND uc.revoked_at IS NULL,
      'consent_version', COALESCE(uc.consent_text_hash, '1.0'),
      'source',       'user_consents',
      'created_at',   uc.granted_at,
      'updated_at',   COALESCE(uc.revoked_at, uc.granted_at)
    ))
    FROM public.user_consents uc
    WHERE uc.user_id = v_user_id),
    '[]'::jsonb
  );
END;
$$;

ALTER FUNCTION public.get_my_consent_preferences() OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.get_my_consent_preferences() TO "authenticated";


-- ─── update_my_consent_preference ───────────────────────────────────────────

DROP FUNCTION IF EXISTS public.update_my_consent_preference(text, boolean);

CREATE OR REPLACE FUNCTION public.update_my_consent_preference(
  p_consent_type text,
  p_granted boolean
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_tenant_id uuid;
  v_version text := '1.0';
  r record;
BEGIN
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'unauthorized' USING ERRCODE = '42501';
  END IF;

  IF p_consent_type IS NULL THEN
    RAISE EXCEPTION 'consent_type is required' USING ERRCODE = '22023';
  END IF;

  v_tenant_id := public.current_tenant_id();
  IF v_tenant_id IS NULL THEN
    v_tenant_id := (SELECT default_tenant_id FROM public.profiles WHERE id = v_user_id);
  END IF;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := '00000000-0000-0000-0000-000000000001'::uuid;
  END IF;

  INSERT INTO public.user_consents (
    tenant_id,
    user_id,
    consent_type,
    consent_given,
    consent_text_hash,
    granted_at,
    revoked_at
  )
  VALUES (
    v_tenant_id,
    v_user_id,
    p_consent_type,
    p_granted,
    v_version,
    now(),
    CASE WHEN p_granted THEN NULL ELSE now() END
  )
  ON CONFLICT (tenant_id, user_id, consent_type)
  DO UPDATE SET
    consent_given     = p_granted,
    consent_text_hash = v_version,
    granted_at        = CASE WHEN p_granted THEN now() ELSE public.user_consents.granted_at END,
    revoked_at        = CASE WHEN p_granted THEN NULL ELSE now() END
  RETURNING
    consent_type,
    consent_given,
    consent_text_hash
  INTO r;

  RETURN jsonb_build_object(
    'success', true,
    'consent_type', r.consent_type,
    'granted', r.consent_given,
    'consent_version', r.consent_text_hash
  );
END;
$$;

ALTER FUNCTION public.update_my_consent_preference(text, boolean) OWNER TO "postgres";
GRANT EXECUTE ON FUNCTION public.update_my_consent_preference(text, boolean) TO "authenticated";


COMMIT;
