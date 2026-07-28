-- ============================================================================
-- Gate 2: Self-Serve Institution Signup + Setup Wizard Foundation RPCs
-- ============================================================================
-- Provides SECURITY DEFINER RPCs so authenticated users can create and manage
-- their own institutions without needing global admin/super_admin privileges.
--
-- create_institution: any authenticated user with a profile can create a tenant,
--   become its tenant admin, and switch their default membership to it.
-- update_institution_branding: a tenant admin can update logo, colors, name,
--   domain, and discipline for their own institution.
-- tenant_invitations table + create_tenant_invitation: collect invite emails
--   during setup; the actual email send + signup attach is left to Gate 3/4.
-- ============================================================================

-- ─── 1. tenant_invitations table ────────────────────────────────────────────

CREATE TABLE IF NOT EXISTS public.tenant_invitations (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  tenant_id uuid NOT NULL REFERENCES public.tenants(id) ON DELETE CASCADE,
  email text NOT NULL,
  role text NOT NULL DEFAULT 'member' CHECK (role IN ('admin','member','placement_officer','mentor','alumni','student','employer')),
  status text NOT NULL DEFAULT 'pending' CHECK (status IN ('pending','accepted','revoked','expired')),
  invited_by uuid NOT NULL REFERENCES public.profiles(id) ON DELETE CASCADE,
  token text NOT NULL UNIQUE DEFAULT encode(gen_random_bytes(32), 'hex'),
  metadata jsonb NOT NULL DEFAULT '{}'::jsonb,
  expires_at timestamptz NOT NULL DEFAULT (now() + interval '7 days'),
  accepted_at timestamptz,
  created_at timestamptz NOT NULL DEFAULT now(),
  updated_at timestamptz NOT NULL DEFAULT now(),
  UNIQUE (tenant_id, email, status)
);

CREATE INDEX IF NOT EXISTS idx_tenant_invitations_tenant_id
  ON public.tenant_invitations (tenant_id);
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_email
  ON public.tenant_invitations (email);
CREATE INDEX IF NOT EXISTS idx_tenant_invitations_token
  ON public.tenant_invitations (token);

ALTER TABLE public.tenant_invitations ENABLE ROW LEVEL SECURITY;

-- Tenant admins can manage invitations for their tenant; invitees can read
-- their own pending invitation by token.
DROP POLICY IF EXISTS "tenant_invitations_admin_manage" ON public.tenant_invitations;
CREATE POLICY "tenant_invitations_admin_manage"
  ON public.tenant_invitations
  AS RESTRICTIVE
  FOR ALL
  TO authenticated
  USING (
    EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.tenant_id = tenant_invitations.tenant_id
        AND tm.user_id = (SELECT auth.uid() AS uid)
        AND tm.is_active = true
        AND tm.role IN ('admin', 'super_admin')
    )
  )
  WITH CHECK (
    EXISTS (
      SELECT 1 FROM public.tenant_memberships tm
      WHERE tm.tenant_id = tenant_invitations.tenant_id
        AND tm.user_id = (SELECT auth.uid() AS uid)
        AND tm.is_active = true
        AND tm.role IN ('admin', 'super_admin')
    )
  );

DROP POLICY IF EXISTS "tenant_invitations_token_read" ON public.tenant_invitations;
CREATE POLICY "tenant_invitations_token_read"
  ON public.tenant_invitations FOR SELECT
  TO authenticated
  USING (token = (SELECT current_setting('app.invite_token', true) AS token));

GRANT SELECT, INSERT, UPDATE, DELETE ON public.tenant_invitations TO authenticated;
GRANT ALL ON public.tenant_invitations TO service_role;

-- ─── 2. create_institution RPC ──────────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_institution(
  p_name text,
  p_slug text,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT '#2563EB',
  p_logo_url text DEFAULT NULL,
  p_discipline text DEFAULT 'generic'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_slug text;
  v_existing uuid;
  v_profile_exists boolean;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  -- Caller must have a profile row (standard signup creates one)
  SELECT EXISTS (SELECT 1 FROM public.profiles WHERE id = v_user_id) INTO v_profile_exists;
  IF NOT v_profile_exists THEN
    RAISE EXCEPTION 'User profile not found. Complete signup before creating an institution.' USING ERRCODE = '23503';
  END IF;

  -- Normalize and validate slug
  v_slug := lower(regexp_replace(coalesce(p_slug, ''), '[^a-z0-9-]+', '-', 'g'));
  v_slug := regexp_replace(v_slug, '^-+|-+$', '', 'g');
  IF length(v_slug) < 2 THEN
    RAISE EXCEPTION 'Institution slug must be at least 2 alphanumeric characters' USING ERRCODE = '23514';
  END IF;

  SELECT id INTO v_existing FROM public.tenants WHERE slug = v_slug;
  IF v_existing IS NOT NULL THEN
    RAISE EXCEPTION 'Institution slug "%" is already taken', v_slug USING ERRCODE = '23505';
  END IF;

  v_tenant_id := gen_random_uuid();

  INSERT INTO public.tenants (
    id,
    name,
    slug,
    domain,
    plan,
    status,
    primary_color,
    logo_url,
    settings
  ) VALUES (
    v_tenant_id,
    p_name,
    v_slug,
    p_domain,
    'starter',
    'active',
    p_primary_color,
    p_logo_url,
    jsonb_build_object('discipline', p_discipline, 'self_serve_created_at', now())
  );

  -- Seed default tenant customizations for the setup wizard to mutate
  INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
  VALUES
    (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color)),
    (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', '#111b2e')),
    (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
  ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
    value = EXCLUDED.value,
    updated_at = now();

  -- Switch user's default membership to the new institution. First, demote any
  -- existing default memberships.
  UPDATE public.tenant_memberships
  SET is_default = false
  WHERE user_id = v_user_id AND is_default = true;

  INSERT INTO public.tenant_memberships (tenant_id, user_id, role, is_default, is_active)
  VALUES (v_tenant_id, v_user_id, 'admin', true, true)
  ON CONFLICT (tenant_id, user_id) DO UPDATE SET
    role = 'admin',
    is_default = true,
    is_active = true,
    updated_at = now();

  -- Align profiles.tenant_id with the new current tenant so RLS remains consistent
  UPDATE public.profiles
  SET tenant_id = v_tenant_id,
      updated_at = now()
  WHERE id = v_user_id;

  RETURN v_tenant_id;
END;
$$;

-- ─── 3. update_institution_branding RPC ─────────────────────────────────────

CREATE OR REPLACE FUNCTION public.update_institution_branding(
  p_tenant_id uuid DEFAULT NULL,
  p_name text DEFAULT NULL,
  p_domain text DEFAULT NULL,
  p_primary_color text DEFAULT NULL,
  p_logo_url text DEFAULT NULL,
  p_sidebar_background text DEFAULT NULL,
  p_discipline text DEFAULT NULL
)
RETURNS public.tenants
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_tenant_id uuid;
  v_is_admin boolean;
  v_tenant public.tenants%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  v_tenant_id := coalesce(p_tenant_id, public.current_tenant_id());
  IF v_tenant_id IS NULL THEN
    RAISE EXCEPTION 'No institution context found' USING ERRCODE = '23503';
  END IF;

  -- Verify caller is an admin of the target tenant
  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = v_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can update branding' USING ERRCODE = '42501';
  END IF;

  UPDATE public.tenants
  SET
    name = coalesce(p_name, name),
    domain = coalesce(p_domain, domain),
    primary_color = coalesce(p_primary_color, primary_color),
    logo_url = coalesce(p_logo_url, logo_url),
    settings = case
      when p_discipline is null then settings
      else settings || jsonb_build_object('discipline', p_discipline)
    end,
    updated_at = now()
  WHERE id = v_tenant_id
  RETURNING * INTO v_tenant;

  IF p_primary_color IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'primary_color', jsonb_build_object('value', p_primary_color))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_logo_url IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'logo_url', jsonb_build_object('value', p_logo_url))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  IF p_sidebar_background IS NOT NULL THEN
    INSERT INTO public.tenant_customizations (tenant_id, customization_type, key, value)
    VALUES (v_tenant_id, 'branding', 'sidebar_background', jsonb_build_object('value', p_sidebar_background))
    ON CONFLICT (tenant_id, customization_type, key) DO UPDATE SET
      value = EXCLUDED.value,
      updated_at = now();
  END IF;

  RETURN v_tenant;
END;
$$;

-- ─── 4. create_tenant_invitation RPC ────────────────────────────────────────

CREATE OR REPLACE FUNCTION public.create_tenant_invitation(
  p_tenant_id uuid,
  p_email text,
  p_role text DEFAULT 'member'
)
RETURNS public.tenant_invitations
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public'
AS $$
DECLARE
  v_user_id uuid;
  v_is_admin boolean;
  v_invitation public.tenant_invitations%ROWTYPE;
BEGIN
  v_user_id := auth.uid();
  IF v_user_id IS NULL THEN
    RAISE EXCEPTION 'Authentication required' USING ERRCODE = '42501';
  END IF;

  SELECT EXISTS (
    SELECT 1 FROM public.tenant_memberships
    WHERE user_id = v_user_id
      AND tenant_id = p_tenant_id
      AND is_active = true
      AND role IN ('admin', 'super_admin')
  ) INTO v_is_admin;

  IF NOT v_is_admin THEN
    RAISE EXCEPTION 'Only institution admins can invite members' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.tenant_invitations (tenant_id, email, role, invited_by)
  VALUES (p_tenant_id, lower(trim(p_email)), p_role, v_user_id)
  RETURNING * INTO v_invitation;

  RETURN v_invitation;
END;
$$;

-- ─── 5. Grants ─────────────────────────────────────────────────────────────-

GRANT EXECUTE ON FUNCTION public.create_institution TO authenticated;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO authenticated;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO authenticated;

GRANT EXECUTE ON FUNCTION public.create_institution TO service_role;
GRANT EXECUTE ON FUNCTION public.update_institution_branding TO service_role;
GRANT EXECUTE ON FUNCTION public.create_tenant_invitation TO service_role;

NOTIFY pgrst, 'reload schema';
