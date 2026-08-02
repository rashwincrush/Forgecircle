-- Migration: Global platform settings table + access RPCs
-- Date: 2026-07-30

BEGIN;

-- 1. Create platform_settings table
CREATE TABLE IF NOT EXISTS public.platform_settings (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  setting_key text NOT NULL UNIQUE,
  setting_value jsonb NOT NULL DEFAULT '{}'::jsonb,
  updated_by uuid REFERENCES public.profiles(id),
  updated_at timestamp with time zone NOT NULL DEFAULT now(),
  created_at timestamp with time zone NOT NULL DEFAULT now()
);

CREATE INDEX IF NOT EXISTS idx_platform_settings_updated_by ON public.platform_settings(updated_by);

-- 2. RLS
ALTER TABLE public.platform_settings ENABLE ROW LEVEL SECURITY;

DROP POLICY IF EXISTS "platform_settings_select" ON public.platform_settings;
DROP POLICY IF EXISTS "platform_settings_write" ON public.platform_settings;

CREATE POLICY "platform_settings_select"
  ON public.platform_settings
  FOR SELECT
  TO authenticated
  USING (public.has_platform_permission('platform.settings.manage'));

CREATE POLICY "platform_settings_write"
  ON public.platform_settings
  FOR ALL
  TO authenticated
  USING (public.has_platform_permission('platform.settings.manage'))
  WITH CHECK (public.has_platform_permission('platform.settings.manage'));

-- 3. Helpers
CREATE OR REPLACE FUNCTION public.get_platform_setting(p_setting_key text)
RETURNS jsonb
LANGUAGE sql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT setting_value
  FROM public.platform_settings
  WHERE setting_key = p_setting_key
    AND public.has_platform_permission('platform.settings.manage')
  LIMIT 1;
$$;

CREATE OR REPLACE FUNCTION public.set_platform_setting(
  p_setting_key text,
  p_setting_value jsonb DEFAULT '{}'::jsonb
)
RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
BEGIN
  IF NOT public.has_platform_permission('platform.settings.manage') THEN
    RAISE EXCEPTION 'Permission denied' USING ERRCODE = '42501';
  END IF;

  INSERT INTO public.platform_settings (setting_key, setting_value, updated_by)
  VALUES (p_setting_key, p_setting_value, auth.uid())
  ON CONFLICT (setting_key)
  DO UPDATE SET
    setting_value = EXCLUDED.setting_value,
    updated_by = auth.uid(),
    updated_at = now();

  RETURN p_setting_value;
END;
$$;

-- 4. Revoke anon/public
REVOKE EXECUTE ON FUNCTION public.get_platform_setting FROM anon, PUBLIC;
REVOKE EXECUTE ON FUNCTION public.set_platform_setting FROM anon, PUBLIC;

COMMIT;
