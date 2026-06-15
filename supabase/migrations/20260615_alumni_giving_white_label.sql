-- ============================================================================
-- Alumni Giving — White-Label Branding
-- Date: 2026-06-15
-- Scope:
--   1. Create institution_settings table with org_branding JSONB
--   2. Add RLS policies
--   3. Add RPCs: get_org_branding, update_org_branding (admin-only)
-- Rules:
--   - Admin-only write
--   - Public read (branding is not sensitive)
--   - SECURITY DEFINER RPCs with safe search_path
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. Institution settings table
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.institution_settings (
  id UUID PRIMARY KEY DEFAULT gen_random_uuid(),
  institution_name TEXT DEFAULT 'Alumni Association',
  org_branding JSONB NOT NULL DEFAULT '{}'::jsonb,
  -- org_branding schema:
  -- {
  --   "primaryColor": "#2563eb",
  --   "secondaryColor": "#1e40af",
  --   "logoUrl": "https://...",
  --   "faviconUrl": "https://...",
  --   "customCss": "...",
  --   "footerText": "..."
  -- }
  updated_at TIMESTAMPTZ NOT NULL DEFAULT NOW(),
  updated_by UUID REFERENCES public.profiles(id)
);

-- Insert default row if empty
INSERT INTO public.institution_settings (institution_name, org_branding)
SELECT 'Alumni Association', '{}'::jsonb
WHERE NOT EXISTS (SELECT 1 FROM public.institution_settings);

ALTER TABLE public.institution_settings ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.institution_settings FORCE ROW LEVEL SECURITY;

CREATE POLICY "institution_settings_public_read"
  ON public.institution_settings
  FOR SELECT
  TO authenticated
  USING (true);

CREATE POLICY "institution_settings_admin_write"
  ON public.institution_settings
  FOR ALL
  TO authenticated
  USING (public.app_is_admin_of(auth.uid()))
  WITH CHECK (public.app_is_admin_of(auth.uid()));

-- ============================================================================
-- 2. RPC: get_org_branding
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_org_branding()
RETURNS jsonb
LANGUAGE sql
STABLE
SECURITY DEFINER
SET search_path = public
AS $$
  SELECT COALESCE(
    (SELECT org_branding FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1),
    '{}'::jsonb
  );
$$;

REVOKE EXECUTE ON FUNCTION public.get_org_branding() FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.get_org_branding() FROM anon;
GRANT EXECUTE ON FUNCTION public.get_org_branding() TO authenticated;

-- ============================================================================
-- 3. RPC: update_org_branding
-- Admin only. Sanitizes input.
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_org_branding(
  p_org_branding jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_allowed_keys text[] := ARRAY['primaryColor', 'secondaryColor', 'logoUrl', 'faviconUrl', 'customCss', 'footerText'];
  v_key text;
  v_sanitized jsonb := '{}'::jsonb;
  v_existing record;
BEGIN
  IF NOT public.app_is_admin_of(auth.uid()) THEN
    RAISE EXCEPTION 'Admin access required';
  END IF;

  -- Sanitize: only allowed keys, strip dangerous CSS/JS
  FOR v_key IN SELECT jsonb_object_keys(p_org_branding) LOOP
    IF v_key = ANY(v_allowed_keys) THEN
      IF v_key = 'customCss' THEN
        -- Strip <script> tags and javascript: URLs
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(regexp_replace(
          regexp_replace(p_org_branding->>v_key, '<script[^>]*>.*?</script>', '', 'gi'),
          'javascript:', '', 'gi'
        )));
      ELSE
        v_sanitized := jsonb_set(v_sanitized, ARRAY[v_key], to_jsonb(p_org_branding->>v_key));
      END IF;
    END IF;
  END LOOP;

  SELECT * INTO v_existing FROM public.institution_settings ORDER BY updated_at DESC LIMIT 1;

  IF FOUND THEN
    UPDATE public.institution_settings
    SET org_branding = v_sanitized,
        updated_at = NOW(),
        updated_by = auth.uid()
    WHERE id = v_existing.id;
  ELSE
    INSERT INTO public.institution_settings (institution_name, org_branding, updated_by)
    VALUES ('Alumni Association', v_sanitized, auth.uid());
  END IF;

  RETURN v_sanitized;
END;
$$;

REVOKE EXECUTE ON FUNCTION public.update_org_branding(jsonb) FROM PUBLIC;
REVOKE EXECUTE ON FUNCTION public.update_org_branding(jsonb) FROM anon;
GRANT EXECUTE ON FUNCTION public.update_org_branding(jsonb) TO authenticated;

COMMIT;
