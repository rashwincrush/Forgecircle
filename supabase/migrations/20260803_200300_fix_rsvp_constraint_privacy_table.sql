-- ============================================================
-- Migration: Fix event_rsvps check constraint + Privacy preferences table
-- Date: 2026-08-03
-- Eagle: Blocker Resolver (Eagle 3) + Reroute (Eagle 12)
-- Bugs fixed: event_rsvps attendance_status check constraint, privacy_preferences table
-- ============================================================

-- ── Fix 13: event_rsvps attendance_status check constraint ──
-- Bug: Frontend uses 'going' but DB check only allows 'registered','attended','cancelled','no_show'
-- Fix: Add 'going' and 'attending' to the allowed values
ALTER TABLE public.event_rsvps DROP CONSTRAINT IF EXISTS event_rsvps_attendance_status_check;
ALTER TABLE public.event_rsvps ADD CONSTRAINT event_rsvps_attendance_status_check
  CHECK (attendance_status = ANY (ARRAY['going'::text, 'attending'::text, 'registered'::text, 'attended'::text, 'cancelled'::text, 'no_show'::text, 'checked_in'::text, 'waitlisted'::text]));

-- ── Fix 14: Create privacy_preferences table ──
-- Bug: Frontend has a Privacy Center but privacy_preferences table doesn't exist
CREATE TABLE IF NOT EXISTS public.privacy_preferences (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001',
  user_id uuid NOT NULL,
  show_profile_in_directory boolean DEFAULT true,
  show_contact_info boolean DEFAULT true,
  show_email boolean DEFAULT true,
  show_phone boolean DEFAULT true,
  allow_messages_from_connections boolean DEFAULT true,
  allow_messages_from_anyone boolean DEFAULT false,
  allow_mentorship_requests boolean DEFAULT true,
  allow_job_alerts boolean DEFAULT true,
  allow_event_notifications boolean DEFAULT true,
  data_processing_consent boolean DEFAULT false,
  marketing_consent boolean DEFAULT false,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE(user_id)
);

-- RLS for privacy_preferences
ALTER TABLE public.privacy_preferences ENABLE ROW LEVEL SECURITY;

CREATE POLICY "privacy_prefs_read_own"
  ON public.privacy_preferences FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY "privacy_prefs_insert_own"
  ON public.privacy_preferences FOR INSERT
  TO authenticated
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "privacy_prefs_update_own"
  ON public.privacy_preferences FOR UPDATE
  TO authenticated
  USING (user_id = auth.uid())
  WITH CHECK (user_id = auth.uid());

CREATE POLICY "privacy_prefs_delete_own"
  ON public.privacy_preferences FOR DELETE
  TO authenticated
  USING (user_id = auth.uid());

-- Grant access
GRANT SELECT, INSERT, UPDATE, DELETE ON public.privacy_preferences TO authenticated;
