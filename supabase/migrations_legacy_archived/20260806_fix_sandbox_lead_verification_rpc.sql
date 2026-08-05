-- Fix: update_sandbox_lead_verification referenced non-existent updated_at column
-- Root cause: Function SET updated_at = now() but sandbox_leads table has no updated_at column
-- Impact: Entire sandbox verification flow was broken — email OTP verification succeeded
--   via Supabase Auth, but the DB record was never updated, so start_sandbox_session
--   always failed with "At least one verification method must be completed"
-- Fix: Remove the updated_at = now() line from the function body

CREATE OR REPLACE FUNCTION public.update_sandbox_lead_verification(p_lead_id uuid, p_email_verified boolean DEFAULT false, p_phone_verified boolean DEFAULT false, p_whatsapp_verified boolean DEFAULT false)
RETURNS void
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path TO 'public', 'auth', 'extensions', 'pg_temp'
AS $function$
BEGIN
  UPDATE public.sandbox_leads
  SET
    email_verified = p_email_verified,
    phone_verified = p_phone_verified,
    whatsapp_verified = p_whatsapp_verified,
    verified_at = CASE WHEN p_email_verified OR p_phone_verified OR p_whatsapp_verified THEN now() ELSE verified_at END,
    whatsapp_verified_at = CASE WHEN p_whatsapp_verified THEN now() ELSE whatsapp_verified_at END
  WHERE id = p_lead_id;
END;
$function$;
