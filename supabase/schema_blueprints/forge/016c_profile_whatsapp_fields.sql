-- 016c_profile_whatsapp_fields.sql
-- Add WhatsApp-specific columns used by send-whatsapp-notification edge function.

SET search_path = forge, public;

ALTER TABLE forge.profiles
  ADD COLUMN IF NOT EXISTS whatsapp_phone text,
  ADD COLUMN IF NOT EXISTS whatsapp_connected_at timestamptz;
