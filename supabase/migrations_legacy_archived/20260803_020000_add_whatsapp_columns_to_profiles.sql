-- 20260803_020000_add_whatsapp_columns_to_profiles.sql
-- FSRD Story 1: Fix profiles 406 errors
-- The frontend WhatsApp notification feature queries whatsapp_phone and
-- whatsapp_connected_at columns that were never created in the profiles table.
-- This migration adds both columns as nullable (users don't have WhatsApp
-- connected by default).

ALTER TABLE public.profiles
  ADD COLUMN IF NOT EXISTS whatsapp_phone text,
  ADD COLUMN IF NOT EXISTS whatsapp_connected_at timestamptz;

-- Add a comment for documentation
COMMENT ON COLUMN public.profiles.whatsapp_phone IS 'WhatsApp phone number in E.164 format (nullable — user may not have WhatsApp connected)';
COMMENT ON COLUMN public.profiles.whatsapp_connected_at IS 'Timestamp when the user connected their WhatsApp account (nullable)';
