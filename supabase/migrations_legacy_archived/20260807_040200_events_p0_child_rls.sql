-- Migration: 20260807_040200_events_p0_child_rls
-- Purpose: Fix RLS on child event tables to allow self-service while preserving privacy.

-- 1. event_attendees
ALTER TABLE public.event_attendees ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_attendees_default_select" ON public.event_attendees;
CREATE POLICY "event_attendees_default_select"
  ON public.event_attendees
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_attendees_default_insert" ON public.event_attendees;
CREATE POLICY "event_attendees_default_insert"
  ON public.event_attendees
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_attendees_default_update" ON public.event_attendees;
CREATE POLICY "event_attendees_default_update"
  ON public.event_attendees
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_attendees_default_delete" ON public.event_attendees;
CREATE POLICY "event_attendees_default_delete"
  ON public.event_attendees
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

-- 2. event_rsvps
ALTER TABLE public.event_rsvps ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_rsvps_default_select" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_select"
  ON public.event_rsvps
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_rsvps_default_insert" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_insert"
  ON public.event_rsvps
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_rsvps_default_update" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_update"
  ON public.event_rsvps
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_rsvps_default_delete" ON public.event_rsvps;
CREATE POLICY "event_rsvps_default_delete"
  ON public.event_rsvps
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

-- 3. event_payment_settings
ALTER TABLE public.event_payment_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_payment_settings_default_select" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_select"
  ON public.event_payment_settings
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_insert" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_insert"
  ON public.event_payment_settings
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_update" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_update"
  ON public.event_payment_settings
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_settings_default_delete" ON public.event_payment_settings;
CREATE POLICY "event_payment_settings_default_delete"
  ON public.event_payment_settings
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

-- 4. event_payment_records
ALTER TABLE public.event_payment_records ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_payment_records_default_select" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_select"
  ON public.event_payment_records
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_records_default_insert" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_insert"
  ON public.event_payment_records
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_payment_records_default_update" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_update"
  ON public.event_payment_records
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_payment_records_default_delete" ON public.event_payment_records;
CREATE POLICY "event_payment_records_default_delete"
  ON public.event_payment_records
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR public.is_event_organizer(event_id)
  );

-- 5. event_feedback
ALTER TABLE public.event_feedback ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "event_feedback_default_select" ON public.event_feedback;
CREATE POLICY "event_feedback_default_select"
  ON public.event_feedback
  FOR SELECT
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR user_id = (SELECT auth.uid() AS uid)
    OR public.is_event_organizer(event_id)
  );

DROP POLICY IF EXISTS "event_feedback_default_insert" ON public.event_feedback;
CREATE POLICY "event_feedback_default_insert"
  ON public.event_feedback
  FOR INSERT
  TO authenticated
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_feedback_default_update" ON public.event_feedback;
CREATE POLICY "event_feedback_default_update"
  ON public.event_feedback
  FOR UPDATE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  )
  WITH CHECK (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );

DROP POLICY IF EXISTS "event_feedback_default_delete" ON public.event_feedback;
CREATE POLICY "event_feedback_default_delete"
  ON public.event_feedback
  FOR DELETE
  TO authenticated
  USING (
    public.is_service_role()
    OR public.has_tenant_permission(tenant_id, 'tenant.members.manage')
    OR public.has_tenant_permission(tenant_id, 'events.manage')
    OR (
      user_id = (SELECT auth.uid() AS uid)
      AND public.is_event_visible_to_user(event_id)
    )
  );
