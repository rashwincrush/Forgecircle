-- ============================================================================
-- FIX QUEUE_EMAIL FUNCTION COLUMN NAMES
-- Updates queue_email function to match current email_queue schema
-- ============================================================================

BEGIN;

-- Update queue_email function to use correct column names
CREATE OR REPLACE FUNCTION public.queue_email(
  p_to_email text,
  p_template_key text,
  p_template_data jsonb DEFAULT '{}',
  p_from_email text DEFAULT 'noreply@forgecircle.com',
  p_from_name text DEFAULT 'ForgeCircle Platform',
  p_category text DEFAULT 'transactional'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_email_id uuid;
BEGIN
  -- Validate inputs
  IF p_to_email IS NULL OR p_template_key IS NULL THEN
    RAISE EXCEPTION 'Email address and template key are required';
  END IF;
  
  -- Validate template exists
  IF NOT EXISTS (
    SELECT 1 FROM public.email_templates 
    WHERE template_key = p_template_key AND is_active = true
  ) THEN
    RAISE EXCEPTION 'Email template % does not exist or is inactive', p_template_key;
  END IF;
  
  -- Queue email with correct column names
  INSERT INTO public.email_queue (
    to_email,
    template_key,
    template_data,
    from_email,
    from_name,
    category
  ) VALUES (
    p_to_email,
    p_template_key,
    p_template_data,
    p_from_email,
    p_from_name,
    p_category
  ) RETURNING id INTO v_email_id;
  
  RETURN v_email_id;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.queue_email FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.queue_email TO authenticated;

COMMIT;
