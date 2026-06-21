-- ============================================================================
-- Phase 0B: Add master feature flag for Placement Lite
-- ============================================================================
-- Purpose: Gate the upcoming Placement Lite module without adding any
-- placement tables, UI, or eligibility rules.
--
-- This is a data-only, idempotent migration. It does not create new schema
-- objects beyond the existing `feature_flags` table.
-- ============================================================================

INSERT INTO public.feature_flags (key, enabled)
VALUES ('placements_enabled', false)
ON CONFLICT (key) DO NOTHING;
