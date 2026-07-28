-- Profile canonical columns: add fields the frontend (AuthContext, MentorshipHub,
-- ProfileCompletion, AdminWorklistPage) expects on the profiles row. These were
-- present in the B2F application layer but missing from the local canonical baseline.
--
-- approval_status / is_approved mirror lifecycle_status for UX-facing checks.
-- role mirrors the default tenant_memberships.tenant_role for synchronous client reads.
-- department is the human-readable/academics-catalog department the user selects.
-- is_mentor / mentor_status / mentee_status support MentorshipHub tab guards.

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS approval_status text NOT NULL DEFAULT 'pending',
  ADD COLUMN IF NOT EXISTS is_approved boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS department text,
  ADD COLUMN IF NOT EXISTS role text,
  ADD COLUMN IF NOT EXISTS is_mentor boolean NOT NULL DEFAULT false,
  ADD COLUMN IF NOT EXISTS mentor_status text,
  ADD COLUMN IF NOT EXISTS mentee_status text;

-- Backfill existing rows so lifecycle_status and approval_status stay consistent.
UPDATE public.profiles
SET approval_status = CASE lifecycle_status
                        WHEN 'active' THEN 'approved'
                        WHEN 'rejected' THEN 'rejected'
                        ELSE 'pending'
                      END,
    is_approved = (lifecycle_status = 'active')
WHERE approval_status = 'pending' AND is_approved = false;
