-- 022b_groups_admin_review_forge.sql
-- Add missing approved_by column to forge.groups and create the
-- forge.admin_review_group RPC used by Admin/ContentApproval.js.

SET search_path = forge, pg_temp;

-- -----------------------------------------------------------------------------
-- Add approved_by column (mirrors public.groups schema)
-- -----------------------------------------------------------------------------
ALTER TABLE forge.groups
  ADD COLUMN IF NOT EXISTS approved_by uuid;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conrelid = 'forge.groups'::regclass AND conname = 'groups_approved_by_fkey'
  ) THEN
    ALTER TABLE forge.groups
      ADD CONSTRAINT groups_approved_by_fkey
      FOREIGN KEY (approved_by) REFERENCES forge.profiles(id) ON DELETE SET NULL;
  END IF;
END $$;

CREATE INDEX IF NOT EXISTS idx_groups_approved_by ON forge.groups(approved_by);

-- -----------------------------------------------------------------------------
-- admin_review_group RPC for forge
-- -----------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION forge.admin_review_group(
  p_group_id uuid,
  p_action text,
  p_notes text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = forge, pg_temp
AS $$
DECLARE
  v_tenant_id uuid;
BEGIN
  SELECT tenant_id INTO v_tenant_id FROM forge.groups WHERE id = p_group_id;
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'Group not found' USING ERRCODE = 'P0002';
  END IF;

  IF NOT forge.is_platform_admin() THEN
    RAISE EXCEPTION 'Not authorized' USING ERRCODE = 'insufficient_privilege';
  END IF;

  IF p_action = 'approve' THEN
    UPDATE forge.groups
    SET is_approved = true,
        is_rejected = false,
        approval_status = 'approved',
        approved_by = auth.uid(),
        review_notes = p_notes,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'reject' THEN
    UPDATE forge.groups
    SET is_approved = false,
        is_rejected = true,
        approval_status = 'rejected',
        approved_by = auth.uid(),
        rejection_reason = COALESCE(p_notes, ''),
        review_notes = p_notes,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSIF p_action = 'reset' THEN
    UPDATE forge.groups
    SET is_approved = false,
        is_rejected = false,
        approval_status = 'pending',
        approved_by = NULL,
        review_notes = NULL,
        rejection_reason = NULL,
        updated_at = now()
    WHERE id = p_group_id AND tenant_id = v_tenant_id;

  ELSE
    RAISE EXCEPTION 'Invalid action' USING ERRCODE = '22023';
  END IF;
END;
$$;

REVOKE EXECUTE ON FUNCTION forge.admin_review_group(uuid, text, text) FROM anon, PUBLIC;
GRANT EXECUTE ON FUNCTION forge.admin_review_group(uuid, text, text) TO authenticated, service_role;
