-- ============================================================================
-- Phase 5A: activity_events RLS Hardening
-- ============================================================================
-- Purpose: Enable RLS on activity_events and add least-privilege policies.
--          activity_events is used as an audit log by placement and other
--          modules. If RLS is disabled, any authenticated user could
--          potentially query the full audit trail.
--
-- Assumption: The activity_events table already exists in the target database.
--             No CREATE TABLE statement was found in version control; this
--             migration only adds RLS policies.
--
-- Idempotency: All operations use IF NOT EXISTS or idempotent guards.
-- ============================================================================

-- ---------------------------------------------------------------------------
-- 1. Enable RLS on activity_events (if table exists)
-- ---------------------------------------------------------------------------
DO $$
BEGIN
    IF EXISTS (
        SELECT 1 FROM information_schema.tables
        WHERE table_schema = 'public' AND table_name = 'activity_events'
    ) THEN
        ALTER TABLE public.activity_events ENABLE ROW LEVEL SECURITY;
    ELSE
        RAISE NOTICE 'activity_events table not found — skipping RLS enable. Apply table schema first.';
    END IF;
END $$;

-- ---------------------------------------------------------------------------
-- 2. Revoke unsafe anon/public access
-- ---------------------------------------------------------------------------
REVOKE ALL ON public.activity_events FROM anon;
REVOKE ALL ON public.activity_events FROM PUBLIC;

-- ---------------------------------------------------------------------------
-- 3. Least-privilege policies
-- ---------------------------------------------------------------------------

-- 3.1 Admin/super_admin can select all activity events (audit queries)
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'activity_events'
          AND policyname = 'activity_events_admin_select_all'
    ) THEN
        CREATE POLICY "activity_events_admin_select_all"
            ON public.activity_events
            FOR SELECT
            TO authenticated
            USING (
                EXISTS (
                    SELECT 1 FROM public.profiles p
                    WHERE p.id = auth.uid()
                      AND p.role = ANY (ARRAY['admin'::text, 'super_admin'::text]::app_role_enum[])
                      AND p.approval_status = 'approved'::profile_approval_status
                      AND COALESCE(p.is_deleted, false) = false
                )
            );
    END IF;
END $$;

-- 3.2 Authenticated users can insert their own audit events (for RPC logging)
--     Note: Most inserts happen via SECURITY DEFINER / INVOKER RPCs where
--     auth.uid() is the actor. This policy allows direct inserts only for
--     the user's own events.
DO $$
BEGIN
    IF NOT EXISTS (
        SELECT 1 FROM pg_policies
        WHERE schemaname = 'public'
          AND tablename = 'activity_events'
          AND policyname = 'activity_events_authenticated_insert_own'
    ) THEN
        CREATE POLICY "activity_events_authenticated_insert_own"
            ON public.activity_events
            FOR INSERT
            TO authenticated
            WITH CHECK (
                actor_id = auth.uid()
            );
    END IF;
END $$;

-- 3.3 No broad authenticated SELECT — regular users cannot read audit events
--     (only admin select policy above grants read access)

-- ---------------------------------------------------------------------------
-- 4. Grants for authenticated insert (RPC logging)
-- ---------------------------------------------------------------------------
GRANT INSERT ON public.activity_events TO authenticated;

-- ---------------------------------------------------------------------------
-- 5. Rollback notes
-- ---------------------------------------------------------------------------
-- To rollback this migration:
--   ALTER TABLE public.activity_events DISABLE ROW LEVEL SECURITY;
--   DROP POLICY IF EXISTS "activity_events_admin_select_all" ON public.activity_events;
--   DROP POLICY IF EXISTS "activity_events_authenticated_insert_own" ON public.activity_events;
--   REVOKE INSERT ON public.activity_events FROM authenticated;
--
-- Note: Dropping policies does not delete existing audit data.
--       Disabling RLS removes policy enforcement but keeps the table.
-- ============================================================================
