-- Secure notify_user: restore authenticated access but enforce authorization,
-- add tenant_id/sender_id, and prevent cross-tenant / arbitrary user spam.

BEGIN;

CREATE OR REPLACE FUNCTION public.notify_user(
  p_recipient_id uuid,
  p_type text,
  p_title text,
  p_message text,
  p_link text DEFAULT NULL::text,
  p_metadata jsonb DEFAULT '{}'::jsonb
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $function$
DECLARE
  v_sender_id       uuid := auth.uid();
  v_sender_role     text := auth.role();
  v_group_id        uuid;
  v_allowed         boolean := false;
  v_tenant_id       uuid;
  v_safe_metadata   jsonb;
  v_notification_id uuid;
BEGIN
  -- service_role may send system/bulk notifications
  IF v_sender_role = 'service_role' THEN
    v_allowed := true;

  -- Anonymous users may not send notifications
  ELSIF v_sender_id IS NULL THEN
    v_allowed := false;

  -- Users may always notify themselves
  ELSIF v_sender_id = p_recipient_id THEN
    v_allowed := true;

  -- Global admins/super_admins may notify anyone
  ELSIF EXISTS (
    SELECT 1 FROM public.profiles
    WHERE id = v_sender_id
      AND role IN ('admin', 'super_admin')
      AND is_active = true
      AND is_deleted = false
  ) THEN
    v_allowed := true;
  ELSE
    -- Group context: sender must be an approved member; recipient must also be
    -- an approved member, or the sender must be owner/admin of the group.
    BEGIN
      v_group_id := (p_metadata->>'group_id')::uuid;
    EXCEPTION WHEN OTHERS THEN
      v_group_id := NULL;
    END;

    IF v_group_id IS NOT NULL THEN
      -- Approved sender who is owner/admin can notify anyone in the group.
      IF EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = v_sender_id
          AND gm.status = 'approved'
          AND gm.role IN ('owner', 'admin')
      ) THEN
        v_allowed := true;
      END IF;

      -- Approved member can notify other approved members.
      IF NOT v_allowed AND EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = v_sender_id
          AND gm.status = 'approved'
      ) AND EXISTS (
        SELECT 1 FROM public.group_memberships gm
        WHERE gm.group_id = v_group_id
          AND gm.user_id = p_recipient_id
          AND gm.status = 'approved'
      ) THEN
        v_allowed := true;
      END IF;

      -- Pending join request: sender has a pending membership and recipient is
      -- owner/admin of the group.
      IF NOT v_allowed AND p_type = 'group_join_request' THEN
        IF EXISTS (
          SELECT 1 FROM public.group_memberships gm
          WHERE gm.group_id = v_group_id
            AND gm.user_id = v_sender_id
            AND gm.status = 'pending'
        ) AND EXISTS (
          SELECT 1 FROM public.group_memberships gm
          WHERE gm.group_id = v_group_id
            AND gm.user_id = p_recipient_id
            AND gm.status = 'approved'
            AND gm.role IN ('owner', 'admin')
        ) THEN
          v_allowed := true;
        END IF;
      END IF;
    END IF;

    -- Accepted connection (for DM / 1-to-1 notifications without a group context)
    IF NOT v_allowed AND EXISTS (
      SELECT 1 FROM public.connections
      WHERE status = 'accepted'
        AND (
          (requester_id = v_sender_id AND recipient_id = p_recipient_id)
          OR (requester_id = p_recipient_id AND recipient_id = v_sender_id)
        )
    ) THEN
      v_allowed := true;
    END IF;
  END IF;

  IF NOT v_allowed THEN
    RAISE EXCEPTION 'Not allowed to notify this user' USING ERRCODE = '42501';
  END IF;

  -- Recipient tenant determines notification tenant
  SELECT tenant_id INTO v_tenant_id
  FROM public.profiles
  WHERE id = p_recipient_id;

  IF v_tenant_id IS NULL THEN
    v_tenant_id := public.current_tenant_id();
  END IF;

  -- Force audience=user for this entry point (never admin-spoofed)
  v_safe_metadata := p_metadata || jsonb_build_object('audience', 'user');

  INSERT INTO public.notifications (
    recipient_id,
    sender_id,
    tenant_id,
    type,
    title,
    message,
    link,
    metadata,
    is_read,
    created_at
  ) VALUES (
    p_recipient_id,
    CASE
      WHEN v_sender_role = 'authenticated' AND v_sender_id IS NOT NULL THEN v_sender_id
      ELSE NULL
    END,
    v_tenant_id,
    p_type,
    p_title,
    p_message,
    p_link,
    v_safe_metadata,
    false,
    now()
  )
  RETURNING id INTO v_notification_id;

  RETURN v_notification_id;
END;
$function$;

-- Restore authenticated access; keep anon and PUBLIC revoked.
REVOKE ALL ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) FROM PUBLIC, anon, authenticated;
GRANT EXECUTE ON FUNCTION public.notify_user(uuid, text, text, text, text, jsonb) TO authenticated, service_role;

COMMIT;
