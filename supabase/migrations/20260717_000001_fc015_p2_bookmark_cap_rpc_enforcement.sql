-- =============================================================================
-- FC-015 P2 Fix: Enforce 3-bookmark cap at RPC level
-- =============================================================================
-- PROBLEM:
--   The 3-bookmark cap was enforced only in the frontend (JobListingsPage.js).
--   A user could bypass the frontend check and bookmark unlimited jobs by
--   calling toggle_job_bookmark RPC directly.
--
-- FIX:
--   Add a count check inside toggle_job_bookmark RPC. If the user already has
--   3 bookmarks and is trying to add a new one, raise an exception.
--   The frontend already handles this gracefully with a toast message, so we
--   also update the frontend to handle the RPC-level error.
--
-- SAFETY:
--   - Read-only check before INSERT (no side effects on failure)
--   - Existing bookmarks are never affected (only blocks NEW bookmarks)
--   - Uses the same auth.uid() pattern as the existing function
-- =============================================================================

CREATE OR REPLACE FUNCTION public.toggle_job_bookmark(p_job_id uuid)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'pg_temp'
AS $$
DECLARE
  v_exists boolean;
  v_count integer;
  v_max_bookmarks integer := 3;
BEGIN
  -- Safety: must be logged in
  IF auth.uid() IS NULL THEN
    RAISE EXCEPTION 'Not authenticated'
      USING ERRCODE = '28000';
  END IF;

  -- Check if already bookmarked
  SELECT EXISTS (
    SELECT 1
    FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id
  )
  INTO v_exists;

  IF v_exists THEN
    -- Already bookmarked — remove it
    DELETE FROM public.job_bookmarks
    WHERE user_id = auth.uid()
      AND job_id = p_job_id;

    RETURN FALSE; -- now unbookmarked
  ELSE
    -- Not bookmarked — check cap before adding
    SELECT count(*) INTO v_count
    FROM public.job_bookmarks
    WHERE user_id = auth.uid();

    IF v_count >= v_max_bookmarks THEN
      RAISE EXCEPTION 'Bookmark limit reached. You can only bookmark up to % jobs.', v_max_bookmarks
        USING ERRCODE = 'P0003'; -- custom_plpgsql
    END IF;

    -- Insert the new bookmark
    INSERT INTO public.job_bookmarks(user_id, job_id)
    VALUES (auth.uid(), p_job_id)
    ON CONFLICT (job_id, user_id) DO NOTHING;

    RETURN TRUE; -- now bookmarked
  END IF;
END;
$$;

-- Preserve ownership and grants
ALTER FUNCTION public.toggle_job_bookmark(uuid) OWNER TO postgres;
REVOKE ALL ON FUNCTION public.toggle_job_bookmark(uuid) FROM PUBLIC;
GRANT ALL ON FUNCTION public.toggle_job_bookmark(uuid) TO authenticated;
GRANT ALL ON FUNCTION public.toggle_job_bookmark(uuid) TO service_role;

-- =============================================================================
-- Verification: Confirm the function has the cap check
-- =============================================================================
DO $$
DECLARE
  v_src text;
BEGIN
  SELECT prosrc INTO v_src FROM pg_proc WHERE proname = 'toggle_job_bookmark' AND pronamespace = 'public'::regnamespace;
  IF v_src NOT LIKE '%Bookmark limit reached%' THEN
    RAISE EXCEPTION 'Verification failed: toggle_job_bookmark does not contain cap check';
  END IF;
  RAISE NOTICE 'Verification passed: toggle_job_bookmark now enforces 3-bookmark cap';
END;
$$;
