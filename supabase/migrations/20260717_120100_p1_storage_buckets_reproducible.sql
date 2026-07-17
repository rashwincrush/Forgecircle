-- ============================================================================
-- P1-9: Make manually-created storage buckets reproducible for fresh DB resets
-- ============================================================================
-- Problem: The following 5 buckets were created manually via the Supabase
-- dashboard but have no corresponding migration. On a fresh DB reset
-- (supabase db reset), these buckets vanish and uploads fail.
--
-- This migration inserts each bucket idempotently (ON CONFLICT DO NOTHING)
-- so it is safe to run on databases where the buckets already exist.
--
-- Buckets covered:
--   avatars            — profile avatars (5MB, images)
--   resumes            — user resumes (10MB, PDF/Word)
--   message-attachments — DM attachments (10MB, images + PDF/Word)
--   offer-letters      — placement offer letters (10MB, PDF only)
--   group-resources    — group documents (10MB, PDF/Word/text/images)
--
-- All buckets are private (public = false) — access via signed URLs only.
-- ============================================================================

-- ============================================================================
-- avatars — profile avatars (5MB, images only)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'avatars',
  'avatars',
  false,
  5242880,  -- 5MB
  ARRAY['image/jpeg', 'image/png', 'image/webp', 'image/gif']
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- resumes — user resumes (10MB, PDF / Word)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'resumes',
  'resumes',
  false,
  10485760,  -- 10MB
  ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  ]
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- message-attachments — DM attachments (10MB, images + PDF / Word)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'message-attachments',
  'message-attachments',
  false,
  10485760,  -- 10MB
  ARRAY[
    'image/jpeg',
    'image/png',
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document'
  ]
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- offer-letters — placement offer letters (10MB, PDF only)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'offer-letters',
  'offer-letters',
  false,
  10485760,  -- 10MB
  ARRAY['application/pdf']
)
ON CONFLICT (id) DO NOTHING;

-- ============================================================================
-- group-resources — group documents (10MB, PDF / Word / text / images)
-- ============================================================================

INSERT INTO storage.buckets (id, name, public, file_size_limit, allowed_mime_types)
VALUES (
  'group-resources',
  'group-resources',
  false,
  10485760,  -- 10MB
  ARRAY[
    'application/pdf',
    'application/msword',
    'application/vnd.openxmlformats-officedocument.wordprocessingml.document',
    'text/plain',
    'image/jpeg',
    'image/png'
  ]
)
ON CONFLICT (id) DO NOTHING;
