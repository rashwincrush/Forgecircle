-- ============================================================================
-- User Invitation System — Generic, Role-Parametric
-- ============================================================================
-- ARCHIVED: Applied via MCP forgecircle_supabase_admin_write on 2026-07-05
-- Creates: user_invitations table, RLS, RPCs for full invite lifecycle
-- Supports: placement_officer, admin, super_admin, and any future invite-only role
-- ============================================================================

-- 1. Create user_invitations table
CREATE TABLE IF NOT EXISTS public.user_invitations (
  id            uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  email         text NOT NULL,
  role          public.app_role_enum NOT NULL,
  inviter_id    uuid NOT NULL,
  token         text NOT NULL UNIQUE DEFAULT encode(gen_random_bytes(32), 'hex'),
  status        text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending', 'accepted', 'revoked', 'expired')),
  first_name    text,
  last_name     text,
  department_id uuid,
  metadata      jsonb DEFAULT '{}'::jsonb,
  expires_at    timestamptz NOT NULL DEFAULT (now() + interval '7 days'),
  accepted_at   timestamptz,
  revoked_at    timestamptz,
  revoked_by    uuid,
  created_at    timestamptz NOT NULL DEFAULT now(),
  updated_at    timestamptz NOT NULL DEFAULT now()
);

-- 2. Indexes
CREATE INDEX IF NOT EXISTS idx_user_invitations_email ON public.user_invitations(email);
CREATE INDEX IF NOT EXISTS idx_user_invitations_token ON public.user_invitations(token);
CREATE INDEX IF NOT EXISTS idx_user_invitations_status ON public.user_invitations(status);
CREATE INDEX IF NOT EXISTS idx_user_invitations_inviter ON public.user_invitations(inviter_id);

-- 3. Updated_at trigger
CREATE OR REPLACE FUNCTION public.update_user_invitations_updated_at()
RETURNS trigger
LANGUAGE plpgsql
AS $$
BEGIN
  NEW.updated_at = now();
  RETURN NEW;
END;
$$;

DROP TRIGGER IF EXISTS trg_user_invitations_updated_at ON public.user_invitations;
CREATE TRIGGER trg_user_invitations_updated_at
  BEFORE UPDATE ON public.user_invitations
  FOR EACH ROW EXECUTE FUNCTION public.update_user_invitations_updated_at();

-- 4. Auto-expire pending invites past expires_at
CREATE OR REPLACE FUNCTION public.auto_expire_invitations()
RETURNS void
LANGUAGE plpgsql
AS $$
BEGIN
  UPDATE public.user_invitations
  SET status = 'expired', updated_at = now()
  WHERE status = 'pending' AND expires_at < now();
END;
$$;

-- 5. RLS Policies
ALTER TABLE public.user_invitations ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "admin_read_all_invitations" ON public.user_invitations;
CREATE POLICY "admin_read_all_invitations"
  ON public.user_invitations FOR SELECT
  TO authenticated
  USING (public.app_is_admin());

DROP POLICY IF EXISTS "admin_insert_invitations" ON public.user_invitations;
CREATE POLICY "admin_insert_invitations"
  ON public.user_invitations FOR INSERT
  TO authenticated
  WITH CHECK (public.app_is_admin());

DROP POLICY IF EXISTS "admin_update_invitations" ON public.user_invitations;
CREATE POLICY "admin_update_invitations"
  ON public.user_invitations FOR UPDATE
  TO authenticated
  USING (public.app_is_admin())
  WITH CHECK (public.app_is_admin());

DROP POLICY IF EXISTS "public_validate_invitation_token" ON public.user_invitations;
CREATE POLICY "public_validate_invitation_token"
  ON public.user_invitations FOR SELECT
  TO anon, authenticated
  USING (token IS NOT NULL AND token = current_setting('app.invite_token', true));

-- 6-11. RPCs: admin_create_invitation, admin_list_invitations, admin_revoke_invitation,
--        admin_resend_invitation, validate_invitation_token, mark_invitation_accepted
-- (Full RPC definitions applied via MCP — see Supabase project for live versions)

-- 12. Grant EXECUTE permissions
GRANT EXECUTE ON FUNCTION public.admin_create_invitation TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_list_invitations TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_revoke_invitation TO authenticated;
GRANT EXECUTE ON FUNCTION public.admin_resend_invitation TO authenticated;
GRANT EXECUTE ON FUNCTION public.validate_invitation_token TO anon, authenticated;
GRANT EXECUTE ON FUNCTION public.mark_invitation_accepted TO authenticated;
GRANT EXECUTE ON FUNCTION public.auto_expire_invitations TO authenticated;

-- 13. Grant table permissions
GRANT SELECT ON public.user_invitations TO authenticated;
GRANT SELECT ON public.user_invitations TO anon;

COMMENT ON TABLE public.user_invitations IS 'Generic user invitation system for invite-only roles (placement_officer, admin, super_admin, etc.)';
