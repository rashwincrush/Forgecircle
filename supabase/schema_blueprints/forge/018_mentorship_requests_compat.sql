-- 018_mentorship_requests_compat.sql
-- Add compatibility columns used by Edge Functions (mentor_id, mentee_id, tenant_id,
-- google_meet_link, google_calendar_event_id) and keep them synchronized with the
-- canonical requester_id / requested_user_id / requester_role model.

SET search_path = forge, public;

ALTER TABLE forge.mentorship_requests
  ADD COLUMN IF NOT EXISTS mentor_id uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS mentee_id uuid REFERENCES forge.profiles(id) ON DELETE SET NULL,
  ADD COLUMN IF NOT EXISTS tenant_id uuid REFERENCES forge.tenants(id) ON DELETE CASCADE,
  ADD COLUMN IF NOT EXISTS google_meet_link text,
  ADD COLUMN IF NOT EXISTS google_calendar_event_id text;

-- Backfill existing rows
UPDATE forge.mentorship_requests
SET
  mentor_id = CASE WHEN requester_role = 'mentee' THEN requested_user_id ELSE requester_id END,
  mentee_id = CASE WHEN requester_role = 'mentee' THEN requester_id ELSE requested_user_id END,
  tenant_id = (SELECT tenant_id FROM forge.mentorship_programs WHERE id = mentorship_requests.mentorship_program_id);

CREATE OR REPLACE FUNCTION forge.set_mentorship_request_compat_fields()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  NEW.mentor_id := CASE
    WHEN NEW.requester_role = 'mentee' THEN NEW.requested_user_id
    WHEN NEW.requester_role = 'mentor' THEN NEW.requester_id
    ELSE NEW.requested_user_id
  END;
  NEW.mentee_id := CASE
    WHEN NEW.requester_role = 'mentee' THEN NEW.requester_id
    WHEN NEW.requester_role = 'mentor' THEN NEW.requested_user_id
    ELSE NEW.requester_id
  END;
  NEW.tenant_id := (SELECT tenant_id FROM forge.mentorship_programs WHERE id = NEW.mentorship_program_id);
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_mentorship_requests_compat ON forge.mentorship_requests;
CREATE TRIGGER trg_mentorship_requests_compat
  BEFORE INSERT OR UPDATE ON forge.mentorship_requests
  FOR EACH ROW EXECUTE FUNCTION forge.set_mentorship_request_compat_fields();

-- Update RLS policy to use tenant scoping where missing
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_tenant_id ON forge.mentorship_requests(tenant_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentor_id ON forge.mentorship_requests(mentor_id);
CREATE INDEX IF NOT EXISTS idx_mentorship_requests_mentee_id ON forge.mentorship_requests(mentee_id);
