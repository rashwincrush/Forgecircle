-- =============================================================================
-- Pilot Avatar / File RPC Compatibility
-- Date: 2026-07-20
-- =============================================================================
-- Re-creates the legacy avatar-management RPCs the frontend relies on, using
-- the V2 tenant-prefixed storage path model.
--
-- Storage path: avatars/{tenant_id}/users/{user_id}/{filename}
-- Public URL is passed by the client and stored in profiles.avatar_url.
-- =============================================================================

BEGIN;

-- ---------------------------------------------------------------------------
-- update_user_avatar(p_file_path, p_avatar_url)
-- Stores the full public URL of an avatar uploaded to the avatars bucket.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.update_user_avatar(
  p_file_path text,
  p_avatar_url text DEFAULT NULL
)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
BEGIN
  UPDATE public.profiles
  SET avatar_url = COALESCE(p_avatar_url, avatar_url),
      updated_at = now()
  WHERE id = v_user_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- delete_user_avatar()
-- Clears the profile avatar_url and removes the storage object if it lives in
-- the avatars bucket.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.delete_user_avatar()
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_user_id uuid := auth.uid();
  v_avatar_url text;
  v_path text;
BEGIN
  SELECT avatar_url INTO v_avatar_url
  FROM public.profiles
  WHERE id = v_user_id;

  IF v_avatar_url IS NOT NULL THEN
    -- Extract the object path from a Supabase public URL like
    -- .../storage/v1/object/public/avatars/{tenant_id}/users/{user_id}/{file}
    v_path := substring(v_avatar_url from '/public/avatars/(.+?)(?:\\?|$)');

    IF v_path IS NOT NULL THEN
      DELETE FROM storage.objects
      WHERE bucket_id = 'avatars' AND name = v_path;
    END IF;
  END IF;

  UPDATE public.profiles
  SET avatar_url = NULL,
      updated_at = now()
  WHERE id = v_user_id;
END;
$$;

-- ---------------------------------------------------------------------------
-- get_signed_avatar_url(p_user_id)
-- Returns the public avatar URL for a user. The bucket is public, so a signed
-- URL is not needed; this RPC preserves the frontend API contract.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_signed_avatar_url(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT avatar_url
  FROM public.profiles
  WHERE id = p_user_id;
$$;

-- ---------------------------------------------------------------------------
-- get_signed_avatar_urls(p_user_ids)
-- Batch version for useAvatar/useAvatars hooks.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.get_signed_avatar_urls(p_user_ids uuid[])
RETURNS TABLE(user_id uuid, avatar_url text)
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT p.id AS user_id, p.avatar_url
  FROM public.profiles p
  WHERE p.id = ANY(p_user_ids);
$$;

-- ---------------------------------------------------------------------------
-- admin_get_avatar(p_user_id)
-- Admin helper to fetch another user's avatar URL.
-- ---------------------------------------------------------------------------
CREATE OR REPLACE FUNCTION public.admin_get_avatar(p_user_id uuid)
RETURNS text
LANGUAGE sql
STABLE SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
  SELECT p.avatar_url
  FROM public.profiles p
  WHERE p.id = p_user_id
    AND (public.is_tenant_admin(p.tenant_id) OR public.is_platform_admin(auth.uid()));
$$;

-- Grants
REVOKE ALL ON FUNCTION public.update_user_avatar(text, text) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.delete_user_avatar() FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_signed_avatar_url(uuid) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.get_signed_avatar_urls(uuid[]) FROM PUBLIC, anon;
REVOKE ALL ON FUNCTION public.admin_get_avatar(uuid) FROM PUBLIC, anon;

GRANT EXECUTE ON FUNCTION public.update_user_avatar(text, text) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.delete_user_avatar() TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_signed_avatar_url(uuid) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.get_signed_avatar_urls(uuid[]) TO authenticated, service_role;
GRANT EXECUTE ON FUNCTION public.admin_get_avatar(uuid) TO authenticated, service_role;

COMMIT;
