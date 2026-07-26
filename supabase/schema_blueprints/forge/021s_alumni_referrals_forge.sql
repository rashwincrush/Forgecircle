-- 021s_alumni_referrals_forge.sql
-- Create forge.alumni_referrals table and helper RPC for the referrals UI.

SET search_path = forge, public;

CREATE TABLE IF NOT EXISTS forge.alumni_referrals (
  id                         uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id                  uuid NOT NULL DEFAULT '00000000-0000-0000-0000-000000000001'::uuid,
  job_id                     uuid NOT NULL,
  shared_by_profile_id       uuid NOT NULL,
  applicant_id               uuid NOT NULL,
  job_application_id         uuid,
  converted_to_application_at timestamptz,
  converted_to_offer_at      timestamptz,
  outcome_status             text NOT NULL DEFAULT 'pending',
  created_at                 timestamptz NOT NULL DEFAULT now(),
  updated_at                 timestamptz NOT NULL DEFAULT now()
);

ALTER TABLE forge.alumni_referrals ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  CREATE POLICY alumni_referrals_select_own
    ON forge.alumni_referrals
    FOR SELECT
    TO authenticated
    USING (
      shared_by_profile_id = (SELECT auth.uid() AS uid)
      OR applicant_id = (SELECT auth.uid() AS uid)
    );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE POLICY alumni_referrals_insert_own
    ON forge.alumni_referrals
    FOR INSERT
    TO authenticated
    WITH CHECK (shared_by_profile_id = (SELECT auth.uid() AS uid));
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE POLICY alumni_referrals_update_own
    ON forge.alumni_referrals
    FOR UPDATE
    TO authenticated
    USING (
      shared_by_profile_id = (SELECT auth.uid() AS uid)
      OR applicant_id = (SELECT auth.uid() AS uid)
    )
    WITH CHECK (
      shared_by_profile_id = (SELECT auth.uid() AS uid)
      OR applicant_id = (SELECT auth.uid() AS uid)
    );
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

DO $$
BEGIN
  CREATE POLICY alumni_referrals_service_all
    ON forge.alumni_referrals
    FOR ALL
    TO service_role
    USING (true)
    WITH CHECK (true);
EXCEPTION WHEN duplicate_object THEN NULL;
END $$;

-- -----------------------------------------------------------------------------
-- get_referrals_for_job: visible to job owner/admin or the referring alumni.
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.get_referrals_for_job(p_job_id uuid)
RETURNS TABLE(
  id uuid, job_id uuid, shared_by_profile_id uuid, applicant_id uuid,
  outcome_status text, created_at timestamptz,
  converted_to_application_at timestamptz, converted_to_offer_at timestamptz,
  applicant jsonb, sharer jsonb
)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
  SELECT
    ar.id,
    ar.job_id,
    ar.shared_by_profile_id,
    ar.applicant_id,
    ar.outcome_status,
    ar.created_at,
    ar.converted_to_application_at,
    ar.converted_to_offer_at,
    jsonb_build_object('id', ap.id, 'full_name', ap.full_name, 'email', ap.email) AS applicant,
    jsonb_build_object('id', sp.id, 'full_name', sp.full_name, 'email', sp.email) AS sharer
  FROM forge.alumni_referrals ar
  JOIN forge.profiles ap ON ap.id = ar.applicant_id
  JOIN forge.profiles sp ON sp.id = ar.shared_by_profile_id
  WHERE ar.job_id = p_job_id
    AND (
      forge.get_user_role(auth.uid()) IN ('admin','super_admin')
      OR EXISTS (
        SELECT 1 FROM forge.jobs j
        WHERE j.id = p_job_id
          AND (j.created_by = auth.uid() OR j.employer_owner_id = auth.uid())
      )
      OR ar.shared_by_profile_id = auth.uid()
    )
  ORDER BY ar.created_at DESC;
$$;

REVOKE ALL ON FUNCTION forge.get_referrals_for_job(uuid) FROM PUBLIC, anon;
GRANT EXECUTE ON FUNCTION forge.get_referrals_for_job(uuid) TO authenticated, service_role;
