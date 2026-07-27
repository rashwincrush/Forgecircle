-- Fix notify_admin() so it can compare public.profiles.role (app_role_enum) with a text[] array.
-- The trigger notify_admin_new_mentor_request calls this function on every mentor INSERT/UPDATE
-- with status='pending'. Without this cast, pending mentor inserts fail with:
--   operator does not exist: app_role_enum = text
-- and no mentor profile is created for pending test accounts.

CREATE OR REPLACE FUNCTION public.notify_admin(
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL::text,
  p_severity text DEFAULT 'info'::text,
  p_entity_type text DEFAULT NULL::text,
  p_entity_id uuid DEFAULT NULL::uuid,
  p_action_required boolean DEFAULT false,
  p_extra_metadata jsonb DEFAULT '{}'::jsonb,
  p_include_placement_officer boolean DEFAULT false
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_admin_id uuid;
  v_metadata jsonb;
  v_idempotency_key text;
  v_roles text[];
BEGIN
  IF p_type NOT IN ('alert', 'system') THEN
    RAISE EXCEPTION 'notify_admin only accepts type "alert" or "system", got: %', p_type;
  END IF;
  IF p_severity NOT IN ('critical', 'warning', 'info') THEN
    RAISE EXCEPTION 'Invalid severity: %. Must be critical, warning, or info', p_severity;
  END IF;

  v_metadata := jsonb_build_object('audience', 'admin', 'severity', p_severity, 'action_required', p_action_required);

  IF p_entity_type IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_type', p_entity_type);
  END IF;

  IF p_entity_id IS NOT NULL THEN
    v_metadata := v_metadata || jsonb_build_object('entity_id', p_entity_id::text);
  END IF;

  v_metadata := v_metadata || p_extra_metadata;

  IF p_entity_id IS NOT NULL THEN
    v_idempotency_key := format('admin_%s_%s_%s', p_type, p_entity_type, p_entity_id);
  END IF;

  IF p_include_placement_officer THEN
    v_roles := ARRAY['admin', 'super_admin', 'placement_officer'];
  ELSE
    v_roles := ARRAY['admin', 'super_admin'];
  END IF;

  FOR v_admin_id IN
    SELECT id FROM public.profiles WHERE role::text = ANY(v_roles) AND id IS NOT NULL
  LOOP
    INSERT INTO public.notifications (
      recipient_id, type, title, message, link, metadata, idempotency_key, is_read, created_at
    ) VALUES (
      v_admin_id, p_type, p_title, p_message, p_link, v_metadata, v_idempotency_key, false, now()
    )
    ON CONFLICT (idempotency_key) WHERE idempotency_key IS NOT NULL DO NOTHING;
  END LOOP;
END;
$$;

NOTIFY pgrst, 'reload schema';
