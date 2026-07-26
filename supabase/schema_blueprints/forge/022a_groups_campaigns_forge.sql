-- 022a_groups_campaigns_forge.sql
-- Create forge.group_campaigns and forge.campaign_contributions tables,
-- RLS policies, and campaign RPCs for the group migration (Batch 5 / Phase D).

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- Types: emulate public enum behavior with text checks
-- -----------------------------------------------------------------------------

-- -----------------------------------------------------------------------------
-- group_campaigns
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.group_campaigns (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  group_id uuid NOT NULL,
  created_by uuid NOT NULL,
  title text NOT NULL,
  description text,
  goal_amount numeric(12,2),
  currency text NOT NULL DEFAULT 'INR',
  status text NOT NULL DEFAULT 'draft',
  starts_at timestamptz,
  ends_at timestamptz,
  compliance_disclaimer text,
  allow_anonymous boolean NOT NULL DEFAULT false,
  reviewed_by uuid,
  reviewed_at timestamptz,
  review_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT group_campaigns_status_check
    CHECK (status = ANY(ARRAY['draft','admin_review','active','paused','completed','rejected','cancelled'])),
  CONSTRAINT group_campaigns_goal_amount_check
    CHECK (goal_amount IS NULL OR goal_amount >= 0::numeric),
  CONSTRAINT group_campaigns_group_id_fkey
    FOREIGN KEY (group_id) REFERENCES forge.groups(id) ON DELETE CASCADE,
  CONSTRAINT group_campaigns_created_by_fkey
    FOREIGN KEY (created_by) REFERENCES forge.profiles(id),
  CONSTRAINT group_campaigns_reviewed_by_fkey
    FOREIGN KEY (reviewed_by) REFERENCES forge.profiles(id),
  CONSTRAINT group_campaigns_tenant_id_fkey
    FOREIGN KEY (tenant_id) REFERENCES forge.tenants(id)
);

CREATE INDEX IF NOT EXISTS idx_group_campaigns_group_id ON forge.group_campaigns(group_id);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_tenant_id ON forge.group_campaigns(tenant_id);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_created_by ON forge.group_campaigns(created_by);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_reviewed_by ON forge.group_campaigns(reviewed_by);
CREATE INDEX IF NOT EXISTS idx_group_campaigns_status ON forge.group_campaigns(status);

-- Auto-populate tenant_id from the parent group
CREATE OR REPLACE FUNCTION forge.trg_group_campaigns_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    SELECT tenant_id INTO NEW.tenant_id
    FROM forge.groups
    WHERE id = NEW.group_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_campaigns_set_tenant_id ON forge.group_campaigns;
CREATE TRIGGER trg_group_campaigns_set_tenant_id
  BEFORE INSERT OR UPDATE ON forge.group_campaigns
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_campaigns_set_tenant_id();

-- updated_at bump
CREATE OR REPLACE FUNCTION forge.trg_group_campaigns_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_group_campaigns_updated_at ON forge.group_campaigns;
CREATE TRIGGER trg_group_campaigns_updated_at
  BEFORE UPDATE ON forge.group_campaigns
  FOR EACH ROW EXECUTE FUNCTION forge.trg_group_campaigns_updated_at();

-- Enable RLS
ALTER TABLE forge.group_campaigns ENABLE ROW LEVEL SECURITY;
ALTER TABLE forge.group_campaigns FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS group_campaigns_select ON forge.group_campaigns;
CREATE POLICY group_campaigns_select ON forge.group_campaigns FOR SELECT TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_campaigns.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        group_campaigns.status IN ('active','completed','rejected','cancelled')
        OR (group_campaigns.status = 'draft' AND group_campaigns.created_by = (SELECT auth.uid() AS uid))
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'metadata'::text)
      )
  )
);

DROP POLICY IF EXISTS group_campaigns_insert ON forge.group_campaigns;
CREATE POLICY group_campaigns_insert ON forge.group_campaigns FOR INSERT TO authenticated
WITH CHECK (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_campaigns.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

DROP POLICY IF EXISTS group_campaigns_update ON forge.group_campaigns;
CREATE POLICY group_campaigns_update ON forge.group_campaigns FOR UPDATE TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_campaigns.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        (group_campaigns.created_by = (SELECT auth.uid() AS uid) AND group_campaigns.status = 'draft')
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_campaigns.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        (group_campaigns.created_by = (SELECT auth.uid() AS uid) AND group_campaigns.status = 'draft')
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

DROP POLICY IF EXISTS group_campaigns_delete ON forge.group_campaigns;
CREATE POLICY group_campaigns_delete ON forge.group_campaigns FOR DELETE TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.groups g
    WHERE g.id = group_campaigns.group_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        (group_campaigns.created_by = (SELECT auth.uid() AS uid) AND group_campaigns.status = 'draft')
        OR forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

-- -----------------------------------------------------------------------------
-- campaign_contributions
-- -----------------------------------------------------------------------------
CREATE TABLE IF NOT EXISTS forge.campaign_contributions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL,
  campaign_id uuid NOT NULL,
  contributor_id uuid NOT NULL,
  amount numeric(12,2) NOT NULL,
  currency text NOT NULL DEFAULT 'INR',
  status text NOT NULL DEFAULT 'pending',
  is_anonymous boolean NOT NULL DEFAULT false,
  donor_note text,
  proof_reference text,
  proof_upload_url text,
  submitted_at timestamptz,
  verified_by uuid,
  verified_at timestamptz,
  verification_notes text,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  CONSTRAINT campaign_contributions_status_check
    CHECK (status = ANY(ARRAY['pending','payment_submitted','admin_verified','confirmed','failed','cancelled','refunded'])),
  CONSTRAINT campaign_contributions_amount_check
    CHECK (amount > 0::numeric),
  CONSTRAINT campaign_contributions_campaign_id_fkey
    FOREIGN KEY (campaign_id) REFERENCES forge.group_campaigns(id) ON DELETE CASCADE,
  CONSTRAINT campaign_contributions_contributor_id_fkey
    FOREIGN KEY (contributor_id) REFERENCES forge.profiles(id) ON DELETE CASCADE,
  CONSTRAINT campaign_contributions_verified_by_fkey
    FOREIGN KEY (verified_by) REFERENCES forge.profiles(id)
);

CREATE INDEX IF NOT EXISTS idx_campaign_contributions_campaign_id ON forge.campaign_contributions(campaign_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_contributor_id ON forge.campaign_contributions(contributor_id);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_verified_by ON forge.campaign_contributions(verified_by);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_status ON forge.campaign_contributions(status);
CREATE INDEX IF NOT EXISTS idx_campaign_contributions_tenant_id ON forge.campaign_contributions(tenant_id);

CREATE OR REPLACE FUNCTION forge.trg_campaign_contributions_set_tenant_id()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  IF NEW.tenant_id IS NULL THEN
    SELECT gc.tenant_id INTO NEW.tenant_id
    FROM forge.group_campaigns gc
    WHERE gc.id = NEW.campaign_id;
  END IF;
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_campaign_contributions_set_tenant_id ON forge.campaign_contributions;
CREATE TRIGGER trg_campaign_contributions_set_tenant_id
  BEFORE INSERT OR UPDATE ON forge.campaign_contributions
  FOR EACH ROW EXECUTE FUNCTION forge.trg_campaign_contributions_set_tenant_id();

CREATE OR REPLACE FUNCTION forge.trg_campaign_contributions_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
BEGIN
  NEW.updated_at := now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_campaign_contributions_updated_at ON forge.campaign_contributions;
CREATE TRIGGER trg_campaign_contributions_updated_at
  BEFORE UPDATE ON forge.campaign_contributions
  FOR EACH ROW EXECUTE FUNCTION forge.trg_campaign_contributions_updated_at();

ALTER TABLE forge.campaign_contributions ENABLE ROW LEVEL SECURITY;
ALTER TABLE forge.campaign_contributions FORCE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS campaign_contributions_select ON forge.campaign_contributions;
CREATE POLICY campaign_contributions_select ON forge.campaign_contributions FOR SELECT TO authenticated
USING (
  campaign_contributions.contributor_id = (SELECT auth.uid() AS uid)
  OR EXISTS (
    SELECT 1 FROM forge.group_campaigns gc
    JOIN forge.groups g ON g.id = gc.group_id
    WHERE gc.id = campaign_contributions.campaign_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'metadata'::text)
      )
  )
);

DROP POLICY IF EXISTS campaign_contributions_insert ON forge.campaign_contributions;
CREATE POLICY campaign_contributions_insert ON forge.campaign_contributions FOR INSERT TO authenticated
WITH CHECK (
  campaign_contributions.contributor_id = (SELECT auth.uid() AS uid)
  AND EXISTS (
    SELECT 1 FROM forge.group_campaigns gc
    JOIN forge.groups g ON g.id = gc.group_id
    WHERE gc.id = campaign_contributions.campaign_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND gc.status = 'active'
  )
);

DROP POLICY IF EXISTS campaign_contributions_update ON forge.campaign_contributions;
CREATE POLICY campaign_contributions_update ON forge.campaign_contributions FOR UPDATE TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.group_campaigns gc
    JOIN forge.groups g ON g.id = gc.group_id
    WHERE gc.id = campaign_contributions.campaign_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
)
WITH CHECK (
  EXISTS (
    SELECT 1 FROM forge.group_campaigns gc
    JOIN forge.groups g ON g.id = gc.group_id
    WHERE gc.id = campaign_contributions.campaign_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

DROP POLICY IF EXISTS campaign_contributions_delete ON forge.campaign_contributions;
CREATE POLICY campaign_contributions_delete ON forge.campaign_contributions FOR DELETE TO authenticated
USING (
  EXISTS (
    SELECT 1 FROM forge.group_campaigns gc
    JOIN forge.groups g ON g.id = gc.group_id
    WHERE gc.id = campaign_contributions.campaign_id
      AND forge.fc_tenant_visible(g.tenant_id)
      AND (
        forge.has_tenant_permission(g.tenant_id, 'tenant.members.manage'::text)
        OR forge.has_platform_permission('platform.tenants.manage'::text)
        OR forge.fc_has_active_support_access(g.tenant_id, 'sensitive'::text)
      )
  )
);

-- -----------------------------------------------------------------------------
-- RPCs
-- -----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION forge.review_campaign(
  p_campaign_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL
)
RETURNS forge.group_campaigns
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_campaign forge.group_campaigns%ROWTYPE;
  v_old_status text;
  v_new_status text;
  v_reviewer uuid;
  v_can_review boolean := false;
  v_valid boolean := false;
  v_group_name text;
  v_tenant_id uuid;
BEGIN
  v_reviewer := auth.uid();
  IF v_reviewer IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = 'insufficient_privilege';
  END IF;

  SELECT * INTO v_campaign FROM forge.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found' USING ERRCODE = 'P0002';
  END IF;

  v_old_status := v_campaign.status;
  v_tenant_id := v_campaign.tenant_id;

  SELECT g.name INTO v_group_name FROM forge.groups g WHERE g.id = v_campaign.group_id;

  v_can_review := forge.is_platform_admin(v_reviewer)
               OR forge.has_platform_permission('platform.tenants.manage')
               OR forge.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
               OR forge.is_group_admin(v_campaign.group_id, v_reviewer);

  IF NOT v_can_review THEN
    RAISE EXCEPTION 'Permission denied: campaign review requires group or platform admin' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF v_campaign.created_by = v_reviewer AND NOT forge.is_platform_admin(v_reviewer) THEN
    RAISE EXCEPTION 'Self-review not permitted' USING ERRCODE = 'P0001';
  END IF;

  IF p_decision IS NULL OR p_decision NOT IN ('approve','reject','pause','resume','complete','cancel') THEN
    RAISE EXCEPTION 'Invalid decision' USING ERRCODE = 'check_violation';
  END IF;

  CASE p_decision
    WHEN 'approve' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'active'; v_valid := true;
      END IF;
    WHEN 'reject' THEN
      IF v_old_status IN ('draft','admin_review') THEN
        v_new_status := 'rejected'; v_valid := true;
      END IF;
    WHEN 'pause' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'paused'; v_valid := true;
      END IF;
    WHEN 'resume' THEN
      IF v_old_status = 'paused' THEN
        v_new_status := 'active'; v_valid := true;
      END IF;
    WHEN 'complete' THEN
      IF v_old_status = 'active' THEN
        v_new_status := 'completed'; v_valid := true;
      END IF;
    WHEN 'cancel' THEN
      IF v_old_status IN ('active','paused') THEN
        v_new_status := 'cancelled'; v_valid := true;
      END IF;
  END CASE;

  IF NOT v_valid THEN
    RAISE EXCEPTION 'Invalid status transition: % -> %', v_old_status, p_decision USING ERRCODE = 'check_violation';
  END IF;

  IF p_decision IN ('reject','pause','cancel') AND (p_notes IS NULL OR trim(p_notes) = '') THEN
    RAISE EXCEPTION 'Notes are required for % actions', p_decision USING ERRCODE = 'not_null_violation';
  END IF;

  UPDATE forge.group_campaigns
  SET status = v_new_status,
      reviewed_by = v_reviewer,
      reviewed_at = now(),
      review_notes = COALESCE(trim(p_notes), review_notes),
      updated_at = now()
  WHERE id = p_campaign_id
  RETURNING * INTO v_campaign;

  BEGIN
    INSERT INTO forge.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, v_reviewer, 'campaign_' || p_decision,
      'group_campaign', p_campaign_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', v_new_status, 'reviewed_by', v_reviewer, 'review_notes', p_notes),
      jsonb_build_object('group_id', v_campaign.group_id, 'group_name', v_group_name, 'decision', p_decision)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_campaign;
END;
$$;

CREATE OR REPLACE FUNCTION forge.submit_campaign_contribution(
  p_campaign_id uuid,
  p_amount numeric,
  p_is_anonymous boolean DEFAULT false,
  p_donor_note text DEFAULT NULL,
  p_proof_reference text DEFAULT NULL,
  p_proof_upload_url text DEFAULT NULL
)
RETURNS forge.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_campaign forge.group_campaigns%ROWTYPE;
  v_record forge.campaign_contributions%ROWTYPE;
BEGIN
  SELECT * INTO v_campaign FROM forge.group_campaigns WHERE id = p_campaign_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Campaign not found';
  END IF;
  IF v_campaign.status != 'active' THEN
    RAISE EXCEPTION 'Campaign is not active. Status: %', v_campaign.status;
  END IF;

  IF p_amount <= 0 THEN
    RAISE EXCEPTION 'Contribution amount must be greater than 0';
  END IF;

  INSERT INTO forge.campaign_contributions (
    tenant_id, campaign_id, contributor_id, amount, currency, status,
    is_anonymous, donor_note, proof_reference, proof_upload_url, submitted_at
  ) VALUES (
    v_campaign.tenant_id, p_campaign_id, auth.uid(), p_amount, v_campaign.currency, 'payment_submitted',
    p_is_anonymous, p_donor_note, p_proof_reference, p_proof_upload_url, now()
  )
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO forge.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, metadata
    ) VALUES (
      'tenant', v_campaign.tenant_id, auth.uid(), 'campaign_contribution_submitted',
      'campaign_contribution', v_record.id,
      jsonb_build_object('campaign_id', p_campaign_id, 'amount', p_amount, 'currency', v_campaign.currency, 'is_anonymous', p_is_anonymous)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;

CREATE OR REPLACE FUNCTION forge.verify_campaign_contribution(
  p_contribution_id uuid,
  p_decision text,
  p_notes text DEFAULT NULL
)
RETURNS forge.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_record forge.campaign_contributions%ROWTYPE;
  v_campaign forge.group_campaigns%ROWTYPE;
  v_old_status text;
  v_new_status text;
  v_tenant_id uuid;
BEGIN
  SELECT * INTO v_record FROM forge.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM forge.group_campaigns WHERE id = v_record.campaign_id;
  v_tenant_id := v_campaign.tenant_id;

  IF NOT (
    forge.has_platform_permission('platform.tenants.manage')
    OR forge.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
    OR forge.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  v_old_status := v_record.status;

  CASE p_decision
    WHEN 'verify' THEN
      IF v_record.status != 'payment_submitted' THEN
        RAISE EXCEPTION 'Can only verify submitted contributions. Current: %', v_record.status;
      END IF;
      v_new_status := 'admin_verified';
    WHEN 'reject' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot reject contribution in status %', v_record.status;
      END IF;
      v_new_status := 'failed';
    WHEN 'cancel' THEN
      IF v_record.status NOT IN ('pending','payment_submitted') THEN
        RAISE EXCEPTION 'Cannot cancel contribution in status %', v_record.status;
      END IF;
      v_new_status := 'cancelled';
    WHEN 'refund' THEN
      IF v_record.status NOT IN ('admin_verified','confirmed') THEN
        RAISE EXCEPTION 'Cannot refund contribution in status %', v_record.status;
      END IF;
      v_new_status := 'refunded';
    ELSE
      RAISE EXCEPTION 'Invalid decision: %', p_decision;
  END CASE;

  UPDATE forge.campaign_contributions
  SET status = v_new_status,
      verified_by = auth.uid(),
      verified_at = now(),
      verification_notes = COALESCE(p_notes, verification_notes),
      updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO forge.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, auth.uid(), 'campaign_contribution_' || p_decision,
      'campaign_contribution', p_contribution_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', v_new_status, 'verified_by', auth.uid(), 'notes', p_notes),
      jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;

CREATE OR REPLACE FUNCTION forge.confirm_campaign_contribution(p_contribution_id uuid)
RETURNS forge.campaign_contributions
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_record forge.campaign_contributions%ROWTYPE;
  v_campaign forge.group_campaigns%ROWTYPE;
  v_old_status text;
  v_tenant_id uuid;
BEGIN
  SELECT * INTO v_record FROM forge.campaign_contributions WHERE id = p_contribution_id;
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Contribution not found';
  END IF;

  SELECT * INTO v_campaign FROM forge.group_campaigns WHERE id = v_record.campaign_id;
  v_tenant_id := v_campaign.tenant_id;

  IF NOT (
    forge.has_platform_permission('platform.tenants.manage')
    OR forge.has_tenant_permission(v_tenant_id, 'tenant.members.manage')
    OR forge.is_group_admin(v_campaign.group_id, auth.uid())
  ) THEN
    RAISE EXCEPTION 'Admin or group admin access required';
  END IF;

  IF v_record.status != 'admin_verified' THEN
    RAISE EXCEPTION 'Can only confirm admin_verified contributions. Current: %', v_record.status;
  END IF;

  v_old_status := v_record.status;

  UPDATE forge.campaign_contributions
  SET status = 'confirmed', updated_at = now()
  WHERE id = p_contribution_id
  RETURNING * INTO v_record;

  BEGIN
    INSERT INTO forge.audit_events (
      scope_type, tenant_id, actor_id, action_code,
      entity_type, entity_id, before_data, after_data, metadata
    ) VALUES (
      'tenant', v_tenant_id, auth.uid(), 'campaign_contribution_confirmed',
      'campaign_contribution', p_contribution_id,
      jsonb_build_object('status', v_old_status),
      jsonb_build_object('status', 'confirmed'),
      jsonb_build_object('campaign_id', v_record.campaign_id, 'contributor_id', v_record.contributor_id)
    );
  EXCEPTION WHEN OTHERS THEN NULL;
  END;

  RETURN v_record;
END;
$$;

-- -----------------------------------------------------------------------------
-- Privilege hardening
-- -----------------------------------------------------------------------------
REVOKE EXECUTE ON FUNCTION forge.review_campaign(uuid, text, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.submit_campaign_contribution(uuid, numeric, boolean, text, text, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.verify_campaign_contribution(uuid, text, text) FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.confirm_campaign_contribution(uuid) FROM anon, PUBLIC;

GRANT EXECUTE ON FUNCTION forge.review_campaign(uuid, text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION forge.submit_campaign_contribution(uuid, numeric, boolean, text, text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION forge.verify_campaign_contribution(uuid, text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION forge.confirm_campaign_contribution(uuid) TO authenticated, service_role;

-- Trigger helpers are not directly callable by API roles
REVOKE EXECUTE ON FUNCTION forge.trg_group_campaigns_set_tenant_id() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_group_campaigns_updated_at() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_campaign_contributions_set_tenant_id() FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION forge.trg_campaign_contributions_updated_at() FROM anon, PUBLIC;
