-- Migration: enable_indian_language_flags
-- Applied: 2026-08-06 16:30:00 via Supabase MCP apply_migration
-- Purpose: Enable feature flags for Tamil, Malayalam, Telugu, Kannada languages
--          and mark them as 'ready' in feature_catalog.
-- Verified: 6 language flags enabled (ar, hi, ta, ml, te, kn), 6 catalog entries 'ready'

-- Step 1: Add feature flags for Tamil, Malayalam, Telugu, Kannada (Hindi already exists)
INSERT INTO feature_flags (key, enabled) VALUES
  ('lang_ta', true),
  ('lang_ml', true),
  ('lang_te', true),
  ('lang_kn', true)
ON CONFLICT (key) DO UPDATE SET enabled = true;

-- Step 2: Update feature_catalog readiness to 'ready' for implemented languages
UPDATE feature_catalog SET readiness_status = 'ready', updated_at = now()
WHERE feature_key IN ('lang_ta', 'lang_ml', 'lang_te', 'lang_kn');
