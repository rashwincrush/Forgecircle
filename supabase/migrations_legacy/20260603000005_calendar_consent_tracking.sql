-- Add consent tracking for calendar integration (GDPR/DPDP compliance)
-- Enables opt-in calendar sync with proper consent tracking

begin;

-- Add calendar consent fields to profiles
ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS calendar_sync_enabled BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS calendar_sync_provider TEXT CHECK (calendar_sync_provider IN ('google', 'outlook', 'apple', 'none')),
  ADD COLUMN IF NOT EXISTS calendar_sync_consent BOOLEAN DEFAULT false,
  ADD COLUMN IF NOT EXISTS calendar_sync_consent_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS calendar_sync_consent_ip TEXT,
  ADD COLUMN IF NOT EXISTS calendar_sync_consent_user_agent TEXT,
  ADD COLUMN IF NOT EXISTS calendar_sync_revoked_at TIMESTAMPTZ,
  ADD COLUMN IF NOT EXISTS calendar_sync_revocation_reason TEXT;

-- Add index for users with calendar sync enabled
CREATE INDEX IF NOT EXISTS idx_profiles_calendar_sync_enabled
  ON public.profiles(calendar_sync_enabled)
  WHERE calendar_sync_enabled = true;

-- Add comments for documentation
COMMENT ON COLUMN public.profiles.calendar_sync_enabled IS 'Whether user has opted in to calendar sync';
COMMENT ON COLUMN public.profiles.calendar_sync_provider IS 'Calendar provider: google, outlook, apple, none';
COMMENT ON COLUMN public.profiles.calendar_sync_consent IS 'User consent for calendar sync (GDPR/DPDP compliance)';
COMMENT ON COLUMN public.profiles.calendar_sync_consent_at IS 'Timestamp when consent was given';
COMMENT ON COLUMN public.profiles.calendar_sync_consent_ip IS 'IP address when consent was given (audit trail)';
COMMENT ON COLUMN public.profiles.calendar_sync_consent_user_agent IS 'User agent when consent was given (audit trail)';
COMMENT ON COLUMN public.profiles.calendar_sync_revoked_at IS 'Timestamp when consent was revoked';
COMMENT ON COLUMN public.profiles.calendar_sync_revocation_reason IS 'Reason for consent revocation';

-- Create function to update calendar consent
CREATE OR REPLACE FUNCTION public.update_calendar_consent(
  p_calendar_sync_enabled BOOLEAN,
  p_calendar_sync_provider TEXT DEFAULT 'none',
  p_consent_ip TEXT DEFAULT NULL,
  p_consent_user_agent TEXT DEFAULT NULL
)
RETURNS JSONB
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_current_user_id UUID := auth.uid();
  v_result JSONB;
BEGIN
  -- Validate inputs
  IF v_current_user_id IS NULL THEN
    RAISE EXCEPTION 'user_not_authenticated';
  END IF;

  IF p_calendar_sync_enabled IS NULL THEN
    RAISE EXCEPTION 'calendar_sync_enabled_is_required';
  END IF;

  IF p_calendar_sync_enabled = true AND p_calendar_sync_provider IS NULL THEN
    RAISE EXCEPTION 'calendar_sync_provider_required_when_enabled';
  END IF;

  IF p_calendar_sync_enabled = true AND p_calendar_sync_provider NOT IN ('google', 'outlook', 'apple') THEN
    RAISE EXCEPTION 'invalid_calendar_sync_provider';
  END IF;

  -- Update consent
  IF p_calendar_sync_enabled = true THEN
    -- Grant consent
    UPDATE public.profiles
    SET 
      calendar_sync_enabled = p_calendar_sync_enabled,
      calendar_sync_provider = p_calendar_sync_provider,
      calendar_sync_consent = true,
      calendar_sync_consent_at = now(),
      calendar_sync_consent_ip = p_consent_ip,
      calendar_sync_consent_user_agent = p_consent_user_agent,
      calendar_sync_revoked_at = NULL,
      calendar_sync_revocation_reason = NULL,
      updated_at = now()
    WHERE id = v_current_user_id;
  ELSE
    -- Revoke consent
    UPDATE public.profiles
    SET 
      calendar_sync_enabled = false,
      calendar_sync_provider = 'none',
      calendar_sync_consent = false,
      calendar_sync_revoked_at = now(),
      calendar_sync_revocation_reason = 'user_revoked',
      updated_at = now()
    WHERE id = v_current_user_id;
  END IF;

  -- Return success
  SELECT jsonb_build_object(
    'success', true,
    'calendar_sync_enabled', p_calendar_sync_enabled,
    'calendar_sync_provider', p_calendar_sync_provider,
    'message', CASE
      WHEN p_calendar_sync_enabled = true THEN 'Calendar sync consent granted'
      ELSE 'Calendar sync consent revoked'
    END
  ) INTO v_result;

  RETURN v_result;
END;
$$;

-- Grant execute permission
GRANT EXECUTE ON FUNCTION public.update_calendar_consent TO authenticated;

-- Create audit table for consent changes
CREATE TABLE IF NOT EXISTS public.calendar_consent_audit (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  user_id UUID NOT NULL,
  action TEXT NOT NULL CHECK (action IN ('grant', 'revoke')),
  old_calendar_sync_enabled BOOLEAN,
  new_calendar_sync_enabled BOOLEAN,
  old_calendar_sync_provider TEXT,
  new_calendar_sync_provider TEXT,
  ip_address TEXT,
  user_agent TEXT,
  created_at TIMESTAMPTZ DEFAULT now()
);

-- Add foreign key constraint
ALTER TABLE public.calendar_consent_audit DROP CONSTRAINT IF EXISTS calendar_consent_audit_user_fk, ADD CONSTRAINT calendar_consent_audit_user_fk FOREIGN KEY (user_id)
  REFERENCES public.profiles(id)
  ON DELETE CASCADE;

-- Add indexes
CREATE INDEX IF NOT EXISTS idx_calendar_consent_audit_user_id
  ON public.calendar_consent_audit(user_id);

CREATE INDEX IF NOT EXISTS idx_calendar_consent_audit_created_at
  ON public.calendar_consent_audit(created_at DESC);

-- Enable RLS
ALTER TABLE public.calendar_consent_audit ENABLE ROW LEVEL SECURITY;

-- RLS policies
CREATE POLICY "admins_can_view_all_consent_audit"
  ON public.calendar_consent_audit FOR SELECT
  TO authenticated
  USING (is_site_admin());

CREATE POLICY "users_can_view_own_consent_audit"
  ON public.calendar_consent_audit FOR SELECT
  TO authenticated
  USING (user_id = auth.uid());

CREATE POLICY "system_can_insert_consent_audit"
  ON public.calendar_consent_audit FOR INSERT
  TO authenticated
  WITH CHECK (false);

-- Create trigger to auto-log consent changes
CREATE OR REPLACE FUNCTION public.log_calendar_consent_changes()
RETURNS TRIGGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
BEGIN
  IF TG_OP = 'UPDATE' THEN
    IF OLD.calendar_sync_consent IS DISTINCT FROM NEW.calendar_sync_consent THEN
      INSERT INTO public.calendar_consent_audit (
        user_id,
        action,
        old_calendar_sync_enabled,
        new_calendar_sync_enabled,
        old_calendar_sync_provider,
        new_calendar_sync_provider,
        ip_address,
        user_agent
      ) VALUES (
        NEW.id,
        CASE
          WHEN NEW.calendar_sync_consent = true THEN 'grant'
          ELSE 'revoke'
        END,
        OLD.calendar_sync_enabled,
        NEW.calendar_sync_enabled,
        OLD.calendar_sync_provider,
        NEW.calendar_sync_provider,
        NEW.calendar_sync_consent_ip,
        NEW.calendar_sync_consent_user_agent
      );
    END IF;
  END IF;

  RETURN NEW;
END;
$$;

-- Create trigger on profiles
DROP TRIGGER IF EXISTS calendar_consent_audit_trigger ON public.profiles;
CREATE TRIGGER calendar_consent_audit_trigger
  AFTER UPDATE ON public.profiles
  FOR EACH ROW
  WHEN (OLD.calendar_sync_consent IS DISTINCT FROM NEW.calendar_sync_consent)
  EXECUTE FUNCTION public.log_calendar_consent_changes();

-- Grant permissions
GRANT SELECT ON public.calendar_consent_audit TO authenticated;

commit;
