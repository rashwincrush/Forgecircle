-- Production bootstrap: email templates + auth trigger for registration
-- Apply via Supabase Dashboard SQL Editor or: supabase db push
-- Do NOT apply to local dev (local already has these from earlier bootstrap)

-- ============================================
-- 1. Ensure email_templates RLS policies exist
-- (table already exists in production with html_body/text_body columns)
-- ============================================

COMMENT ON TABLE public.email_templates IS 'Email templates for transactional emails sent via Edge Functions';

-- RLS: allow authenticated read, admin write
ALTER TABLE public.email_templates ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  -- Allow any authenticated user to read active templates (needed for edge functions)
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'email_templates' AND policyname = 'email_templates_select_authenticated'
  ) THEN
    CREATE POLICY email_templates_select_authenticated ON public.email_templates
      FOR SELECT USING (is_active = true);
  END IF;

  -- Allow service_role full access (edge functions use service role)
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'email_templates' AND policyname = 'email_templates_service_role_all'
  ) THEN
    CREATE POLICY email_templates_service_role_all ON public.email_templates
      FOR ALL USING (true) WITH CHECK (true);
  END IF;
END;
$$;

-- ============================================
-- 2. Seed welcome_email template
-- (uses production column names: html_body, text_body)
-- ============================================
INSERT INTO public.email_templates (
  template_key,
  subject,
  html_body,
  text_body,
  from_email,
  from_name,
  variables,
  is_active,
  is_approved,
  version,
  locale,
  is_rtl,
  category
) VALUES (
  'welcome_email',
  'Welcome to Forgecircle, {{first_name}}!',
  '<!DOCTYPE html>
<html lang="en">
<head>
  <meta charset="UTF-8">
  <meta name="viewport" content="width=device-width, initial-scale=1.0">
  <title>Welcome to Forgecircle</title>
  <style>
    body { margin: 0; padding: 0; background-color: #f4f7fa; font-family: Inter, -apple-system, BlinkMacSystemFont, sans-serif; }
    .container { max-width: 600px; margin: 0 auto; background: #ffffff; border-radius: 16px; overflow: hidden; box-shadow: 0 4px 24px rgba(0,0,0,0.08); }
    .header { background: linear-gradient(135deg, #0ea5e9 0%, #0284c7 100%); padding: 48px 32px; text-align: center; }
    .header h1 { color: #ffffff; font-size: 28px; font-weight: 700; margin: 0 0 8px 0; }
    .header p { color: rgba(255,255,255,0.9); font-size: 16px; margin: 0; }
    .content { padding: 40px 32px; }
    .greeting { font-size: 20px; font-weight: 600; color: #0f172a; margin: 0 0 16px 0; }
    .message { font-size: 15px; line-height: 1.7; color: #475569; margin: 0 0 32px 0; }
    .highlight-box { background: linear-gradient(135deg, #f0f9ff 0%, #e0f2fe 100%); border-left: 4px solid #0ea5e9; border-radius: 8px; padding: 20px 24px; margin: 0 0 32px 0; }
    .highlight-box h3 { font-size: 16px; font-weight: 600; color: #0369a1; margin: 0 0 12px 0; }
    .highlight-box ul { margin: 0; padding-left: 20px; color: #475569; font-size: 14px; line-height: 1.8; }
    .cta-button { display: inline-block; background: linear-gradient(135deg, #0ea5e9 0%, #0284c7 100%); color: #ffffff !important; text-decoration: none; padding: 14px 32px; border-radius: 8px; font-size: 15px; font-weight: 600; }
    .cta-wrapper { text-align: center; margin: 0 0 32px 0; }
    .footer { background: #f8fafc; padding: 24px 32px; text-align: center; }
    .footer p { font-size: 13px; color: #94a3b8; margin: 0 0 8px 0; }
  </style>
</head>
<body>
  <table role="presentation" cellspacing="0" cellpadding="0" border="0" width="100%">
    <tr><td style="padding: 40px 16px;">
      <div class="container">
        <div class="header">
          <h1>Welcome to Forgecircle</h1>
          <p>Your alumni network awaits</p>
        </div>
        <div class="content">
          <p class="greeting">Hello {{first_name}},</p>
          <p class="message">We are thrilled to have you join the Forgecircle alumni community! Your registration is complete and your profile is now live.</p>
          <div class="highlight-box">
            <h3>What you can do next:</h3>
            <ul>
              <li>Complete your profile and add a professional photo</li>
              <li>Browse the alumni directory and reconnect with batchmates</li>
              <li>Explore mentorship opportunities or offer your guidance</li>
              <li>Discover exclusive job leads and career opportunities</li>
              <li>Join industry groups and stay updated on events</li>
            </ul>
          </div>
          <div class="cta-wrapper">
            <a href="{{dashboard_url}}" class="cta-button">Go to My Dashboard</a>
          </div>
          <p class="message" style="text-align: center; font-size: 14px; color: #64748b;">
            If you have any questions, contact us at <a href="mailto:support@forgecircle.com" style="color: #0284c7;">support@forgecircle.com</a>.
          </p>
        </div>
        <div class="footer">
          <p style="font-weight: 600; color: #475569;">Forgecircle Alumni Network</p>
          <p>Connecting maritime professionals worldwide</p>
          <p style="margin-top: 16px; font-size: 12px;">
            You received this email because you registered on Forgecircle.
          </p>
        </div>
      </div>
    </td></tr>
  </table>
</body>
</html>',
  'Hello {{first_name}},

Welcome to Forgecircle! Your registration is complete and your profile is now live.

You can now:
- Complete your profile and add a professional photo
- Browse the alumni directory and reconnect with batchmates
- Explore mentorship opportunities
- Discover exclusive job leads
- Join industry groups and stay updated on events

Go to your dashboard: {{dashboard_url}}

If you have any questions, contact us at support@forgecircle.com.

Forgecircle Alumni Network',
  'noreply@forgecircle.in',
  'Forgecircle Alumni Network',
  '["first_name","dashboard_url"]'::jsonb,
  true,
  true,
  1,
  'en',
  false,
  'transactional'
)
ON CONFLICT (template_key) DO UPDATE SET
  subject = EXCLUDED.subject,
  html_body = EXCLUDED.html_body,
  text_body = EXCLUDED.text_body,
  from_email = EXCLUDED.from_email,
  from_name = EXCLUDED.from_name,
  variables = EXCLUDED.variables,
  updated_at = now();

-- ============================================
-- 3. handle_new_user auth trigger
-- Reads ALL registration fields from NEW.raw_user_meta_data
-- and inserts/upserts a complete public.profiles row.
-- This ensures the profile is fully populated even when
-- email confirmation is ON (no frontend session on signup).
-- ============================================
CREATE OR REPLACE FUNCTION public.handle_new_user()
RETURNS trigger
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_role public.app_role_enum;
  v_graduation_year integer;
  v_expected_graduation_year integer;
BEGIN
  -- Safe role cast: default to 'alumni' if invalid or missing
  BEGIN
    v_role := COALESCE(NULLIF(NEW.raw_user_meta_data->>'user_type', ''), 'alumni')::public.app_role_enum;
  EXCEPTION WHEN invalid_text_representation THEN
    v_role := 'alumni'::public.app_role_enum;
  END;

  -- Parse year fields safely
  BEGIN
    v_graduation_year := NULLIF(NEW.raw_user_meta_data->>'graduation_year', '')::integer;
  EXCEPTION WHEN invalid_text_representation THEN
    v_graduation_year := NULL;
  END;

  BEGIN
    v_expected_graduation_year := NULLIF(NEW.raw_user_meta_data->>'expected_graduation_year', '')::integer;
  EXCEPTION WHEN invalid_text_representation THEN
    v_expected_graduation_year := NULL;
  END;

  INSERT INTO public.profiles (
    id,
    email,
    first_name,
    last_name,
    full_name,
    phone,
    role,
    graduation_year,
    expected_graduation_year,
    degree_code,
    department_id,
    student_id,
    company_name,
    current_job_title,
    location,
    industry,
    company_size,
    company_website,
    about,
    linkedin_url,
    facebook_id,
    website,
    approval_status,
    is_approved,
    verified,
    is_active,
    is_deleted,
    is_hidden,
    show_in_directory,
    privacy_level,
    visibility,
    max_mentees,
    created_at,
    updated_at
  ) VALUES (
    NEW.id,
    COALESCE(NEW.email, ''),
    COALESCE(NEW.raw_user_meta_data->>'first_name', NEW.raw_user_meta_data->>'firstName', ''),
    COALESCE(NEW.raw_user_meta_data->>'last_name', NEW.raw_user_meta_data->>'lastName', ''),
    COALESCE(
      NEW.raw_user_meta_data->>'full_name',
      TRIM(CONCAT(COALESCE(NEW.raw_user_meta_data->>'first_name', ''), ' ', COALESCE(NEW.raw_user_meta_data->>'last_name', ''))),
      ''
    ),
    COALESCE(NEW.raw_user_meta_data->>'phone', ''),
    v_role,
    v_graduation_year,
    v_expected_graduation_year,
    NULLIF(NEW.raw_user_meta_data->>'degree_code', ''),
    NULLIF(NEW.raw_user_meta_data->>'department_id', '')::uuid,
    NULLIF(NEW.raw_user_meta_data->>'student_id', ''),
    NULLIF(NEW.raw_user_meta_data->>'company_name', ''),
    NULLIF(NEW.raw_user_meta_data->>'current_job_title', ''),
    NULLIF(NEW.raw_user_meta_data->>'location', ''),
    NULLIF(NEW.raw_user_meta_data->>'industry', ''),
    NULLIF(NEW.raw_user_meta_data->>'company_size', ''),
    NULLIF(NEW.raw_user_meta_data->>'company_website', ''),
    NULLIF(NEW.raw_user_meta_data->>'about', ''),
    NULLIF(NEW.raw_user_meta_data->>'linkedin_url', ''),
    NULLIF(NEW.raw_user_meta_data->>'facebook_id', ''),
    NULLIF(NEW.raw_user_meta_data->>'website', ''),
    'pending'::public.profile_approval_status,
    false,
    false,
    true,
    false,
    false,
    true,
    'public',
    'public',
    5,
    NOW(),
    NOW()
  )
  ON CONFLICT (id) DO UPDATE SET
    email = EXCLUDED.email,
    first_name = EXCLUDED.first_name,
    last_name = EXCLUDED.last_name,
    full_name = EXCLUDED.full_name,
    phone = EXCLUDED.phone,
    role = EXCLUDED.role,
    graduation_year = EXCLUDED.graduation_year,
    expected_graduation_year = EXCLUDED.expected_graduation_year,
    degree_code = EXCLUDED.degree_code,
    department_id = EXCLUDED.department_id,
    student_id = EXCLUDED.student_id,
    company_name = EXCLUDED.company_name,
    current_job_title = EXCLUDED.current_job_title,
    location = EXCLUDED.location,
    industry = EXCLUDED.industry,
    company_size = EXCLUDED.company_size,
    company_website = EXCLUDED.company_website,
    about = EXCLUDED.about,
    linkedin_url = EXCLUDED.linkedin_url,
    facebook_id = EXCLUDED.facebook_id,
    website = EXCLUDED.website,
    updated_at = NOW();

  RETURN NEW;
END;
$$;

-- Drop existing trigger if present, then recreate
DROP TRIGGER IF EXISTS on_auth_user_created ON auth.users;

CREATE TRIGGER on_auth_user_created
  AFTER INSERT ON auth.users
  FOR EACH ROW
  EXECUTE FUNCTION public.handle_new_user();

-- ============================================
-- 4. profiles RLS: ensure authenticated user can upsert own profile
-- ============================================
DO $$
BEGIN
  -- Policy: authenticated users can insert their own profile
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'profiles_insert_own'
  ) THEN
    CREATE POLICY profiles_insert_own ON public.profiles
      FOR INSERT WITH CHECK (auth.uid() = id);
  END IF;

  -- Policy: authenticated users can update their own profile
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'profiles_update_own'
  ) THEN
    CREATE POLICY profiles_update_own ON public.profiles
      FOR UPDATE USING (auth.uid() = id) WITH CHECK (auth.uid() = id);
  END IF;

  -- Policy: authenticated users can select their own profile
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies WHERE tablename = 'profiles' AND policyname = 'profiles_select_own'
  ) THEN
    CREATE POLICY profiles_select_own ON public.profiles
      FOR SELECT USING (auth.uid() = id);
  END IF;
END;
$$;
