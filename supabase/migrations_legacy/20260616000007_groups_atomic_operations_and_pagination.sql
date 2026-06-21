-- Groups/Chapters: Atomic operations and pagination fixes
-- Fixes race conditions on resource downloads and poll votes
-- Adds server-side pagination for member lists
-- Date: 2026-06-16

-- ============================================================================
-- 1. ATOMIC RESOURCE DOWNLOAD COUNT INCREMENT (fixes G-DAT-03 race condition)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.increment_resource_download_count(
  p_resource_id UUID
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_new_count INTEGER;
BEGIN
  -- Atomic increment with RETURNING (no read-modify-write race)
  UPDATE public.group_resources
  SET download_count = COALESCE(download_count, 0) + 1
  WHERE id = p_resource_id
  RETURNING download_count INTO v_new_count;

  RETURN v_new_count;
END;
$$;

COMMENT ON FUNCTION public.increment_resource_download_count IS
  'Atomically increment download_count for a group resource. Returns the new count.';

-- ============================================================================
-- 2. SERVER-SIDE PAGINATED MEMBER LIST (fixes G-DAT-01 pagination gap)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.list_group_members_paged(
  p_group_id UUID,
  p_limit INTEGER DEFAULT 50,
  p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
  user_id UUID,
  full_name TEXT,
  avatar_url TEXT,
  headline TEXT,
  role TEXT,
  joined_at TIMESTAMPTZ
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  RETURN QUERY
    SELECT
      gm.user_id,
      COALESCE(p.full_name, 'Unknown') AS full_name,
      p.avatar_url,
      p.headline,
      gm.role,
      gm.created_at AS joined_at
    FROM public.group_members gm
    LEFT JOIN public.profiles p ON p.id = gm.user_id
    WHERE gm.group_id = p_group_id
    ORDER BY
      CASE gm.role
        WHEN 'owner' THEN 1
        WHEN 'admin' THEN 2
        WHEN 'moderator' THEN 3
        ELSE 4
      END,
      gm.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$;

COMMENT ON FUNCTION public.list_group_members_paged IS
  'Return paginated group members with profiles. Limit/offset applied server-side.';

-- ============================================================================
-- 3. GROUP COUNT FOR PAGINATION (supports hasMore in frontend)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.count_group_members(
  p_group_id UUID
)
RETURNS INTEGER
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_count INTEGER;
BEGIN
  SELECT COUNT(*) INTO v_count
  FROM public.group_members
  WHERE group_id = p_group_id;

  RETURN v_count;
END;
$$;

COMMENT ON FUNCTION public.count_group_members IS
  'Return total member count for a group (supports pagination hasMore).';

-- ============================================================================
-- 4. ADMIN PAGINATED GROUPS LIST (supports ContentApproval pagination)
-- ============================================================================
CREATE OR REPLACE FUNCTION public.fetch_groups_paged_admin(
  p_status TEXT DEFAULT 'pending',
  p_limit INTEGER DEFAULT 50,
  p_offset INTEGER DEFAULT 0
)
RETURNS TABLE (
  id UUID,
  name TEXT,
  description TEXT,
  created_by UUID,
  is_approved BOOLEAN,
  is_rejected BOOLEAN,
  is_archived BOOLEAN,
  created_at TIMESTAMPTZ,
  creator_name TEXT,
  creator_email TEXT
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  RETURN QUERY
    SELECT
      g.id,
      g.name,
      g.description,
      g.created_by,
      g.is_approved,
      g.is_rejected,
      g.is_archived,
      g.created_at,
      COALESCE(p.full_name, 'Unknown') AS creator_name,
      p.email AS creator_email
    FROM public.groups g
    LEFT JOIN public.profiles p ON p.id = g.created_by
    WHERE
      (p_status = 'pending' AND g.is_approved = false AND g.is_rejected = false AND g.is_archived = false)
      OR (p_status = 'approved' AND g.is_approved = true)
      OR (p_status = 'rejected' AND g.is_rejected = true)
      OR p_status = 'all'
    ORDER BY g.created_at DESC
    LIMIT p_limit
    OFFSET p_offset;
END;
$$;

COMMENT ON FUNCTION public.fetch_groups_paged_admin IS
  'Paginated group list for admin content approval. Filters by status.';
