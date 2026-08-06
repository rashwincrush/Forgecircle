-- Migration: 20260807_040100_events_p0_rls_and_views
-- Purpose: Add soft-delete columns to events, fix event view RLS, and update helper functions.

-- 1. Soft-delete columns
ALTER TABLE public.events
  ADD COLUMN IF NOT EXISTS is_deleted boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS deleted_at timestamptz DEFAULT NULL;

UPDATE public.events SET is_deleted = false WHERE is_deleted IS NULL;

-- 2. Helper functions
CREATE OR REPLACE FUNCTION public.is_event_organizer(p_event_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id
      AND e.is_deleted = false
      AND (e.organizer_id = (SELECT auth.uid() AS uid)
           OR e.created_by = (SELECT auth.uid() AS uid)
           OR e.creator_id = (SELECT auth.uid() AS uid))
  );
$$;

CREATE OR REPLACE FUNCTION public.is_event_visible_to_user(p_event_id uuid)
RETURNS boolean
LANGUAGE sql
STABLE
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
  SELECT EXISTS (
    SELECT 1 FROM public.events e
    WHERE e.id = p_event_id
      AND e.is_deleted = false
      AND (
        public.is_service_role()
        OR public.has_tenant_permission(e.tenant_id, 'tenant.members.manage')
        OR public.has_tenant_permission(e.tenant_id, 'events.manage')
        OR e.organizer_id = (SELECT auth.uid() AS uid)
        OR e.created_by = (SELECT auth.uid() AS uid)
        OR e.creator_id = (SELECT auth.uid() AS uid)
        OR (
          EXISTS (
            SELECT 1 FROM public.tenant_memberships tm
            WHERE tm.tenant_id = e.tenant_id
              AND tm.user_id = (SELECT auth.uid() AS uid)
              AND tm.is_active = true
          )
          AND e.is_published = true
          AND e.approval_status = 'approved'
          AND (
            public.current_user_is_student() = false
            OR public.is_content_visible_to_student(e.allow_students, true, true)
          )
        )
      )
  );
$$;

-- 3. Fix is_admin_or_event_owner to use canonical authz
CREATE OR REPLACE FUNCTION public.is_admin_or_event_owner(p_event_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_profile_id uuid := auth.uid();
BEGIN
  IF v_profile_id IS NULL THEN
    RETURN false;
  END IF;

  -- Canonical admin check via tenant membership + permissions
  IF public.app_is_admin_of(v_profile_id) THEN
    RETURN true;
  END IF;

  RETURN public.is_event_organizer(p_event_id);
END;
$$;

-- 4. Recreate public views with is_deleted filter and security_invoker
DROP VIEW IF EXISTS public.v_events_with_end_at;
CREATE VIEW public.v_events_with_end_at
WITH (security_invoker = true)
AS
SELECT
  id,
  created_at,
  updated_at,
  title,
  description,
  start_date,
  end_date,
  venue,
  is_virtual,
  virtual_link,
  organizer_id,
  featured_image_url,
  is_featured,
  category,
  max_attendees,
  is_published,
  tags,
  slug,
  agenda,
  event_type,
  cost,
  sponsors,
  registration_url,
  registration_deadline,
  created_by,
  creator_id,
  virtual_meeting_link,
  user_id,
  is_approved,
  reminder_sent,
  address,
  organizer_email,
  organizer_name,
  organizer_phone,
  price,
  price_type,
  long_description,
  requirements,
  amenities,
  gallery,
  status,
  additional_info,
  requires_approval,
  is_public,
  registration_required,
  updated_by,
  location,
  rejection_reason,
  approval_status,
  reviewed_by,
  reviewed_at,
  group_id,
  short_description,
  is_rejected,
  start_at,
  end_at,
  featured_image_path,
  COALESCE(end_at, start_at) AS computed_end_at,
  allow_students
FROM public.events e
WHERE e.is_deleted = false
  AND (
    public.current_user_is_student() = false
    OR public.is_content_visible_to_student(
         e.allow_students,
         e.approval_status = 'approved'::public.approval_status,
         e.is_published
       )
  );

DROP VIEW IF EXISTS public.events_moderation_queue;
CREATE VIEW public.events_moderation_queue
WITH (security_invoker = true)
AS
SELECT
  id,
  created_at,
  updated_at,
  title,
  description,
  start_date,
  end_date,
  venue,
  is_virtual,
  virtual_link,
  organizer_id,
  featured_image_url,
  is_featured,
  category,
  max_attendees,
  is_published,
  tags,
  slug,
  agenda,
  event_type,
  cost,
  sponsors,
  registration_url,
  registration_deadline,
  created_by,
  creator_id,
  virtual_meeting_link,
  user_id,
  is_approved,
  reminder_sent,
  address,
  organizer_email,
  organizer_name,
  organizer_phone,
  price,
  price_type,
  long_description,
  requirements,
  amenities,
  gallery,
  status,
  additional_info,
  requires_approval,
  is_public,
  registration_required,
  updated_by,
  location,
  rejection_reason,
  approval_status,
  reviewed_by,
  reviewed_at,
  group_id,
  short_description,
  is_rejected,
  start_at,
  end_at
FROM public.events e
WHERE e.is_deleted = false
  AND e.requires_approval IS DISTINCT FROM false
  AND COALESCE(e.approval_status, 'pending'::public.approval_status) = 'pending'::public.approval_status;

-- Enable security_invoker on other event views that touch sensitive tables
DO $$
DECLARE
  v_view text;
BEGIN
  FOR v_view IN
    SELECT viewname
    FROM pg_views
    WHERE schemaname = 'public'
      AND viewname IN (
        'event_attendees_with_profiles',
        'v_my_event_rsvp',
        'v_event_organizer'
      )
  LOOP
    EXECUTE format('ALTER VIEW public.%I SET (security_invoker = true)', v_view);
  END LOOP;
END;
$$;

-- 5. Update events RLS
DROP POLICY IF EXISTS "events_default_select" ON public.events;
CREATE POLICY "events_default_select"
  ON public.events
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR (
      is_deleted = false
      AND (
        public.has_tenant_permission(tenant_id, 'tenant.members.manage')
        OR public.has_tenant_permission(tenant_id, 'events.manage')
        OR created_by = (SELECT auth.uid() AS uid)
        OR organizer_id = (SELECT auth.uid() AS uid)
        OR (
          EXISTS (
            SELECT 1 FROM public.tenant_memberships tm
            WHERE tm.tenant_id = events.tenant_id
              AND tm.user_id = (SELECT auth.uid() AS uid)
              AND tm.is_active = true
          )
          AND is_published = true
          AND approval_status = 'approved'
          AND (
            public.current_user_is_student() = false
            OR public.is_content_visible_to_student(allow_students, true, true)
          )
        )
      )
    )
  );

DROP POLICY IF EXISTS "events_default_insert" ON public.events;
CREATE POLICY "events_default_insert"
  ON public.events
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
  );

DROP POLICY IF EXISTS "events_default_update" ON public.events;
CREATE POLICY "events_default_update"
  ON public.events
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.create')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  );

DROP POLICY IF EXISTS "events_default_delete" ON public.events;
CREATE POLICY "events_default_delete"
  ON public.events
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR is_event_organizer(id)
  );

-- 6. Fix delete_event_safe to soft-delete
CREATE OR REPLACE FUNCTION public.delete_event_safe(p_event_id uuid)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $$
DECLARE
  v_caller_id uuid := auth.uid();
  v_tenant uuid := public.current_tenant_id();
  v_event record;
BEGIN
  IF v_caller_id IS NULL THEN
    RAISE EXCEPTION 'Not authenticated' USING ERRCODE = '28000';
  END IF;

  IF NOT public.is_admin_or_event_owner(p_event_id) THEN
    RAISE EXCEPTION 'Forbidden: you must be an admin or event organizer' USING ERRCODE = '42501';
  END IF;

  SELECT id, title, tenant_id INTO v_event
  FROM public.events
  WHERE id = p_event_id AND is_deleted = false;

  IF v_event.id IS NULL THEN
    RAISE EXCEPTION 'Event not found' USING ERRCODE = 'P0002';
  END IF;

  IF v_event.tenant_id IS DISTINCT FROM v_tenant AND NOT public.is_platform_admin() THEN
    RAISE EXCEPTION 'Cross-tenant access denied' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.admin_actions (
    admin_id, action_type, target_type, target_id, description, metadata, tenant_id
  ) VALUES (
    v_caller_id,
    'delete_event',
    'event',
    p_event_id,
    'Soft-deleted event',
    jsonb_build_object('event_title', v_event.title),
    v_tenant
  );

  DELETE FROM public.event_groups WHERE event_id = p_event_id;
  DELETE FROM public.event_payment_settings WHERE event_id = p_event_id;
  DELETE FROM public.event_payment_records WHERE event_id = p_event_id;
  DELETE FROM public.event_feedback WHERE event_id = p_event_id;
  DELETE FROM public.event_attendees WHERE event_id = p_event_id;
  DELETE FROM public.event_rsvps WHERE event_id = p_event_id;

  UPDATE public.events
  SET is_deleted = true,
      deleted_at = now(),
      is_published = false,
      updated_at = now()
  WHERE id = p_event_id;
END;
$$;
