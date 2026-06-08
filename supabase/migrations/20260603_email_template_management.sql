-- ============================================================================
-- EMAIL TEMPLATE MANAGEMENT UI SUPPORT
-- Adds version history and CRUD RPCs for email templates
-- ============================================================================

BEGIN;

-- ============================================================================
-- 1. EMAIL TEMPLATE VERSIONS TABLE
-- Stores version history for email templates
-- ============================================================================

CREATE TABLE IF NOT EXISTS public.email_template_versions (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  template_id uuid NOT NULL REFERENCES public.email_templates(id) ON DELETE CASCADE,
  subject text NOT NULL,
  html_content text NOT NULL,
  text_content text,
  version_number integer NOT NULL,
  change_notes text,
  changed_by uuid REFERENCES public.profiles(id) ON DELETE SET NULL,
  created_at timestamptz DEFAULT now(),
  UNIQUE(template_id, version_number)
);

-- Enable RLS
ALTER TABLE public.email_template_versions ENABLE ROW LEVEL SECURITY;

-- Only admins can read version history
CREATE POLICY "admins_read_email_template_versions" ON public.email_template_versions
  FOR SELECT USING (public.is_platform_admin(auth.uid()));

-- ============================================================================
-- 2. RPC: GET EMAIL TEMPLATES (with optional filters)
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_email_templates(
  p_template_key text DEFAULT NULL,
  p_category text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_search text DEFAULT NULL,
  p_limit integer DEFAULT 50,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  template_key text,
  subject text,
  html_content text,
  text_content text,
  from_email text,
  from_name text,
  category text,
  is_active boolean,
  created_at timestamptz,
  updated_at timestamptz,
  version_count bigint
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    t.id,
    t.template_key,
    t.subject,
    t.html_content,
    t.text_content,
    t.from_email,
    t.from_name,
    t.category,
    t.is_active,
    t.created_at,
    t.updated_at,
    COALESCE(v.count, 0)::bigint as version_count
  FROM public.email_templates t
  LEFT JOIN (
    SELECT template_id, COUNT(*) as count
    FROM public.email_template_versions
    GROUP BY template_id
  ) v ON v.template_id = t.id
  WHERE 
    (p_template_key IS NULL OR t.template_key = p_template_key)
    AND (p_category IS NULL OR t.category = p_category)
    AND (p_is_active IS NULL OR t.is_active = p_is_active)
    AND (p_search IS NULL OR 
         t.subject ILIKE '%' || p_search || '%' OR 
         t.template_key ILIKE '%' || p_search || '%')
  ORDER BY t.updated_at DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.get_email_templates FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_email_templates TO authenticated;

-- ============================================================================
-- 3. RPC: GET EMAIL TEMPLATE BY ID
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_email_template_by_id(
  p_template_id uuid
)
RETURNS public.email_templates
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_template public.email_templates%ROWTYPE;
BEGIN
  SELECT t.* INTO v_template
  FROM public.email_templates t
  WHERE t.id = p_template_id;
  
  RETURN v_template;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.get_email_template_by_id FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_email_template_by_id TO authenticated;

-- ============================================================================
-- 4. RPC: CREATE EMAIL TEMPLATE
-- ============================================================================

CREATE OR REPLACE FUNCTION public.create_email_template(
  p_template_key text,
  p_subject text,
  p_html_content text,
  p_text_content text DEFAULT NULL,
  p_from_email text DEFAULT 'noreply@forgecircle.com',
  p_from_name text DEFAULT 'ForgeCircle Platform',
  p_category text DEFAULT 'transactional',
  p_is_active boolean DEFAULT true
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_template_id uuid;
  v_max_version integer;
BEGIN
  -- Insert template
  INSERT INTO public.email_templates (
    template_key,
    subject,
    html_content,
    text_content,
    from_email,
    from_name,
    category,
    is_active
  ) VALUES (
    p_template_key,
    p_subject,
    p_html_content,
    p_text_content,
    p_from_email,
    p_from_name,
    p_category,
    p_is_active
  ) RETURNING id INTO v_template_id;
  
  -- Create initial version
  INSERT INTO public.email_template_versions (
    template_id,
    subject,
    html_content,
    text_content,
    version_number,
    change_notes,
    changed_by
  ) VALUES (
    v_template_id,
    p_subject,
    p_html_content,
    p_text_content,
    1,
    'Initial version',
    auth.uid()
  );
  
  RETURN v_template_id;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.create_email_template FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.create_email_template TO authenticated;

-- ============================================================================
-- 5. RPC: UPDATE EMAIL TEMPLATE
-- ============================================================================

CREATE OR REPLACE FUNCTION public.update_email_template(
  p_template_id uuid,
  p_subject text DEFAULT NULL,
  p_html_content text DEFAULT NULL,
  p_text_content text DEFAULT NULL,
  p_from_email text DEFAULT NULL,
  p_from_name text DEFAULT NULL,
  p_category text DEFAULT NULL,
  p_is_active boolean DEFAULT NULL,
  p_change_notes text DEFAULT NULL
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_template_id uuid;
  v_max_version integer;
  v_old_subject text;
  v_old_html_content text;
  v_old_text_content text;
BEGIN
  -- Get current values
  SELECT subject, html_content, text_content
  INTO v_old_subject, v_old_html_content, v_old_text_content
  FROM public.email_templates
  WHERE id = p_template_id;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Template not found';
  END IF;
  
  -- Update template
  UPDATE public.email_templates
  SET 
    subject = COALESCE(p_subject, subject),
    html_content = COALESCE(p_html_content, html_content),
    text_content = COALESCE(p_text_content, text_content),
    from_email = COALESCE(p_from_email, from_email),
    from_name = COALESCE(p_from_name, from_name),
    category = COALESCE(p_category, category),
    is_active = COALESCE(p_is_active, is_active),
    updated_at = now()
  WHERE id = p_template_id
  RETURNING id INTO v_template_id;
  
  -- Get next version number
  SELECT COALESCE(MAX(version_number), 0) + 1
  INTO v_max_version
  FROM public.email_template_versions
  WHERE template_id = p_template_id;
  
  -- Create new version if content changed
  IF p_subject IS NOT NULL OR p_html_content IS NOT NULL OR p_text_content IS NOT NULL THEN
    INSERT INTO public.email_template_versions (
      template_id,
      subject,
      html_content,
      text_content,
      version_number,
      change_notes,
      changed_by
    ) VALUES (
      v_template_id,
      COALESCE(p_subject, v_old_subject),
      COALESCE(p_html_content, v_old_html_content),
      COALESCE(p_text_content, v_old_text_content),
      v_max_version,
      p_change_notes,
      auth.uid()
    );
  END IF;
  
  RETURN v_template_id;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.update_email_template FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.update_email_template TO authenticated;

-- ============================================================================
-- 6. RPC: DELETE EMAIL TEMPLATE
-- ============================================================================

CREATE OR REPLACE FUNCTION public.delete_email_template(
  p_template_id uuid
)
RETURNS boolean
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  DELETE FROM public.email_templates
  WHERE id = p_template_id;
  
  RETURN FOUND;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.delete_email_template FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.delete_email_template TO authenticated;

-- ============================================================================
-- 7. RPC: GET EMAIL TEMPLATE VERSIONS
-- ============================================================================

CREATE OR REPLACE FUNCTION public.get_email_template_versions(
  p_template_id uuid,
  p_limit integer DEFAULT 20,
  p_offset integer DEFAULT 0
)
RETURNS TABLE (
  id uuid,
  template_id uuid,
  subject text,
  html_content text,
  text_content text,
  version_number integer,
  change_notes text,
  changed_by uuid,
  changed_by_name text,
  created_at timestamptz
)
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  RETURN QUERY
  SELECT 
    v.id,
    v.template_id,
    v.subject,
    v.html_content,
    v.text_content,
    v.version_number,
    v.change_notes,
    v.changed_by,
    p.first_name || ' ' || p.last_name as changed_by_name,
    v.created_at
  FROM public.email_template_versions v
  LEFT JOIN public.profiles p ON p.id = v.changed_by
  WHERE v.template_id = p_template_id
  ORDER BY v.version_number DESC
  LIMIT p_limit
  OFFSET p_offset;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.get_email_template_versions FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.get_email_template_versions TO authenticated;

-- ============================================================================
-- 8. RPC: ROLLBACK TO TEMPLATE VERSION
-- ============================================================================

CREATE OR REPLACE FUNCTION public.rollback_email_template_version(
  p_template_id uuid,
  p_version_number integer
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
DECLARE
  v_template_id uuid;
  v_max_version integer;
  v_version_record public.email_template_versions%ROWTYPE;
BEGIN
  -- Get version to rollback to
  SELECT * INTO v_version_record
  FROM public.email_template_versions
  WHERE template_id = p_template_id AND version_number = p_version_number;
  
  IF NOT FOUND THEN
    RAISE EXCEPTION 'Version not found';
  END IF;
  
  -- Update template with version content
  UPDATE public.email_templates
  SET 
    subject = v_version_record.subject,
    html_content = v_version_record.html_content,
    text_content = v_version_record.text_content,
    updated_at = now()
  WHERE id = p_template_id
  RETURNING id INTO v_template_id;
  
  -- Get next version number
  SELECT COALESCE(MAX(version_number), 0) + 1
  INTO v_max_version
  FROM public.email_template_versions
  WHERE template_id = p_template_id;
  
  -- Create new version for rollback
  INSERT INTO public.email_template_versions (
    template_id,
    subject,
    html_content,
    text_content,
    version_number,
    change_notes,
    changed_by
  ) VALUES (
    v_template_id,
    v_version_record.subject,
    v_version_record.html_content,
    v_version_record.text_content,
    v_max_version,
    'Rollback to version ' || p_version_number,
    auth.uid()
  );
  
  RETURN v_template_id;
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.rollback_email_template_version FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.rollback_email_template_version TO authenticated;

-- ============================================================================
-- 9. RPC: TEST SEND EMAIL TEMPLATE
-- ============================================================================

CREATE OR REPLACE FUNCTION public.test_send_email_template(
  p_template_key text,
  p_test_email text,
  p_template_data jsonb DEFAULT '{}'
)
RETURNS uuid
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public, pg_temp
AS $$
BEGIN
  -- Validate test email
  IF p_test_email IS NULL OR p_test_email = '' THEN
    RAISE EXCEPTION 'Test email address is required';
  END IF;
  
  -- Queue test email using existing queue_email function
  RETURN public.queue_email(
    p_to_email => p_test_email,
    p_template_key => p_template_key,
    p_template_data => p_template_data,
    p_category => 'test'
  );
END;
$$;

-- Grant permissions
REVOKE EXECUTE ON FUNCTION public.test_send_email_template FROM PUBLIC;
GRANT EXECUTE ON FUNCTION public.test_send_email_template TO authenticated;

-- ============================================================================
-- 10. INDEXES FOR PERFORMANCE
-- ============================================================================

CREATE INDEX IF NOT EXISTS idx_email_template_versions_template_id 
  ON public.email_template_versions(template_id);

CREATE INDEX IF NOT EXISTS idx_email_template_versions_changed_by 
  ON public.email_template_versions(changed_by);

CREATE INDEX IF NOT EXISTS idx_email_template_versions_created_at 
  ON public.email_template_versions(created_at DESC);

COMMIT;
