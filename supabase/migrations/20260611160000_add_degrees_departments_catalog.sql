-- ============================================================================
-- DEGREES / DEPARTMENTS CATALOG MIGRATION
-- ============================================================================
-- Problem: degrees, departments tables and their views were never in migrations.
-- They existed in schema.sql (production restore) but were lost on local reset.
-- This migration makes them reproducible from migrations + seeds the catalog.
--
-- Safety: All DDL is idempotent (IF NOT EXISTS / CREATE OR REPLACE / DO blocks).
-- ============================================================================

-- ----------------------------------------------------------------------------
-- 1. TABLES
-- ----------------------------------------------------------------------------

CREATE TABLE IF NOT EXISTS public.degrees (
    code text NOT NULL,
    label text NOT NULL
);

CREATE TABLE IF NOT EXISTS public.departments (
    id uuid DEFAULT gen_random_uuid() NOT NULL,
    degree_code text NOT NULL,
    name text NOT NULL,
    created_at timestamp with time zone DEFAULT now() NOT NULL,
    updated_at timestamp with time zone DEFAULT now() NOT NULL,
    slug text GENERATED ALWAYS AS (
        btrim(regexp_replace(lower(name), '[^a-z0-9]+', '-', 'g'), '-')
    ) STORED
);

-- ----------------------------------------------------------------------------
-- 2. CONSTRAINTS (idempotent)
-- ----------------------------------------------------------------------------

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'degrees_pkey' AND conrelid = 'public.degrees'::regclass
  ) THEN
    ALTER TABLE ONLY public.degrees ADD CONSTRAINT degrees_pkey PRIMARY KEY (code);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'departments_pkey' AND conrelid = 'public.departments'::regclass
  ) THEN
    ALTER TABLE ONLY public.departments ADD CONSTRAINT departments_pkey PRIMARY KEY (id);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'departments_degree_code_name_key' AND conrelid = 'public.departments'::regclass
  ) THEN
    ALTER TABLE ONLY public.departments ADD CONSTRAINT departments_degree_code_name_key UNIQUE (degree_code, name);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_constraint
    WHERE conname = 'departments_degree_code_fkey' AND conrelid = 'public.departments'::regclass
  ) THEN
    ALTER TABLE ONLY public.departments
      ADD CONSTRAINT departments_degree_code_fkey
      FOREIGN KEY (degree_code) REFERENCES public.degrees(code) ON DELETE CASCADE;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 3. TRIGGER FUNCTION + TRIGGER (updated_at touch)
-- ----------------------------------------------------------------------------

CREATE OR REPLACE FUNCTION public._touch_updated_at()
RETURNS trigger
LANGUAGE plpgsql
SET search_path TO 'public', 'auth', 'extensions'
AS $$
begin
  new.updated_at := now();
  return new;
end $$;

DROP TRIGGER IF EXISTS trg_departments_touch ON public.departments;
CREATE TRIGGER trg_departments_touch
    BEFORE UPDATE ON public.departments
    FOR EACH ROW EXECUTE FUNCTION public._touch_updated_at();

-- ----------------------------------------------------------------------------
-- 4. VIEWS
-- ----------------------------------------------------------------------------

CREATE OR REPLACE VIEW public.v_degrees WITH (security_invoker = 'on') AS
SELECT degrees.code AS degree_code,
    COALESCE(degrees.label, degrees.code) AS degree_label
   FROM public.degrees
  ORDER BY COALESCE(degrees.label, degrees.code);

CREATE OR REPLACE VIEW public.v_degree_department_groups WITH (security_invoker = 'on') AS
SELECT g.code AS degree_code,
    COALESCE(g.label, g.code) AS degree_label,
    jsonb_agg(jsonb_build_object('id', d.id, 'name', d.name, 'slug', d.slug) ORDER BY d.name) AS departments
   FROM (public.degrees g
     LEFT JOIN public.departments d ON (d.degree_code = g.code))
  GROUP BY g.code, g.label
  ORDER BY COALESCE(g.label, g.code);

CREATE OR REPLACE VIEW public.v_departments WITH (security_invoker = 'on') AS
SELECT d.id,
    d.degree_code,
    COALESCE(g.label, g.code) AS degree_label,
    d.name AS department_name,
    d.slug
   FROM (public.departments d
     JOIN public.degrees g ON (g.code = d.degree_code))
  ORDER BY COALESCE(g.label, g.code), d.name;

-- ----------------------------------------------------------------------------
-- 5. RLS
-- ----------------------------------------------------------------------------

ALTER TABLE public.degrees ENABLE ROW LEVEL SECURITY;
ALTER TABLE public.departments ENABLE ROW LEVEL SECURITY;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE policyname = 'degrees_select_all' AND schemaname = 'public' AND tablename = 'degrees'
  ) THEN
    CREATE POLICY degrees_select_all ON public.degrees FOR SELECT USING (true);
  END IF;
END $$;

DO $$
BEGIN
  IF NOT EXISTS (
    SELECT 1 FROM pg_policies
    WHERE policyname = 'read departments' AND schemaname = 'public' AND tablename = 'departments'
  ) THEN
    CREATE POLICY "read departments" ON public.departments FOR SELECT USING (true);
  END IF;
END $$;

DO $$
BEGIN
  IF EXISTS (SELECT 1 FROM pg_proc WHERE proname = 'is_user_admin') THEN
    IF NOT EXISTS (
      SELECT 1 FROM pg_policies
      WHERE policyname = 'write departments (admins)' AND schemaname = 'public' AND tablename = 'departments'
    ) THEN
      CREATE POLICY "write departments (admins)" ON public.departments
        TO authenticated
        USING (public.is_user_admin((SELECT auth.uid() AS uid)))
        WITH CHECK (public.is_user_admin((SELECT auth.uid() AS uid)));
    END IF;
  END IF;
END $$;

-- ----------------------------------------------------------------------------
-- 6. GRANTS
-- ----------------------------------------------------------------------------

GRANT ALL ON TABLE public.degrees TO anon;
GRANT ALL ON TABLE public.degrees TO authenticated;
GRANT ALL ON TABLE public.degrees TO service_role;

GRANT ALL ON TABLE public.departments TO anon;
GRANT ALL ON TABLE public.departments TO authenticated;
GRANT ALL ON TABLE public.departments TO service_role;

GRANT ALL ON TABLE public.v_degrees TO service_role;
GRANT SELECT ON TABLE public.v_degrees TO authenticated;
GRANT SELECT ON TABLE public.v_degrees TO anon;

GRANT ALL ON TABLE public.v_degree_department_groups TO service_role;
GRANT SELECT ON TABLE public.v_degree_department_groups TO authenticated;
GRANT SELECT ON TABLE public.v_degree_department_groups TO anon;

GRANT ALL ON TABLE public.v_departments TO service_role;
GRANT SELECT ON TABLE public.v_departments TO authenticated;
GRANT SELECT ON TABLE public.v_departments TO anon;

-- ----------------------------------------------------------------------------
-- 7. SEED DATA
-- ----------------------------------------------------------------------------

INSERT INTO public.degrees (code, label) VALUES
    ('Special Courses', 'Special Courses'),
    ('B.E.', 'B.E.'),
    ('M.E.', 'M.E.'),
    ('B.Tech', 'B.Tech'),
    ('M.Tech', 'M.Tech'),
    ('Diploma', 'Diploma'),
    ('MBA', 'MBA'),
    ('B.Sc.', 'B.Sc.'),
    ('BBA', 'BBA'),
    ('B.Com', 'B.Com'),
    ('B.Sc. (Hons)', 'B.Sc. (Hons)'),
    ('Ph.D. Programmes', 'Ph.D. Programmes')
ON CONFLICT (code) DO NOTHING;

INSERT INTO public.departments (id, degree_code, name, created_at, updated_at) VALUES
    ('6b474905-14c7-435a-82ec-982245bb8d91', 'B.E.', 'Marine Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('d244f351-1090-45e4-a7ec-ded728bdef7f', 'B.E.', 'Petroleum Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('f5f3e47d-0dd1-4af1-9878-7c8b507b6a56', 'B.E.', 'Petroleum & Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('14daffba-7c15-469e-a7bb-7c8747cb3a7e', 'B.E.', 'Mining Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('aff7b6b4-f028-42bd-beb8-d7b15721d396', 'B.E.', 'Marine Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('8da324ef-0213-4e87-b8f9-40a7b691de13', 'B.E.', 'Naval Architecture and Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('779967e7-d35b-4c04-a67a-3a84c724d160', 'B.E.', 'Mechanical Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('ef30ce79-b53c-4904-9341-b9eaa378781a', 'B.E.', 'Electrical and Electronics Engineering - Marine', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('e90e2130-fbe3-4682-b08a-8fe1dee40199', 'B.E.', 'Electrical and Computer Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('48032eec-3625-4640-a7a1-550c253a157d', 'B.E.', 'Harbour and Ocean Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('cd9c4e36-c10e-4f1a-b3f0-bbc9636211bf', 'B.E.', 'Harbour Engineering and Offshore Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('ebe7fd2b-a5d5-4fb0-b893-2b74f275a385', 'B.E.', 'Applied Marine Information Technology and Communication', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('3f81c866-2ec0-4c79-977d-98f83a3d9c18', 'M.E.', 'Naval Architecture and Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9cd1531e-6a07-49be-816a-874554518d05', 'M.E.', 'Petroleum Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('cbb764b0-fe18-4eee-a7db-65bb35f39fe7', 'M.E.', 'Power Systems', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('545fb15f-42a4-4917-8fe0-fca35c8a2895', 'M.E.', 'Marine Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('217191ce-a17c-4b94-a5c9-44714b56eaf0', 'M.E.', 'Thermal and Fluid Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9cd6682c-8025-436b-b407-23f63b56b426', 'M.E.', 'Structural Engineer & Construction', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('bb0cc09c-ff2a-49d2-b5d7-da0f1fa66407', 'B.Tech', 'Food Processing Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('18be7ccf-6dd4-4fc0-8e35-d7b9c4f4037e', 'B.Tech', 'Computer Science and Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('892ba0ca-03fd-44e1-8957-5c865dfbce24', 'B.Tech', 'Computer Science and Engineering (Cyber Security)', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('7e025963-c4bb-482d-a72c-24db021d0f8d', 'B.Tech', 'Computer Science and Engineering (Artificial Intelligence and Machine Learning)', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9a1a3787-5f72-4040-9474-edab92ca77b7', 'B.Tech', 'Artificial Intelligence and Data Science', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('41e5bb55-dfbb-4002-a4af-0d9ab75db7fa', 'B.Tech', 'Computer Science and Engineering (Software Engineering)', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('105a12bc-fd5e-4591-930b-6375a9deb63c', 'M.Tech', 'Marine Engineering Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('dc0d59f0-ee2a-4e06-9327-5e52764a7198', 'M.Tech', 'Petroleum Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('03b93308-ed0e-4520-b0bb-03acef04dc8b', 'M.Tech', 'Naval Architecture and Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('938ef100-9d45-47f0-b471-77ccf7c9ce2f', 'M.Tech', 'Power system and Offshore Energy Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('c357d37b-cd6a-4f9b-bea7-17b86924b873', 'M.Tech', 'Remote Sensing and Geographical information Systems', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('494c6826-c2e2-4af1-821b-afc120245b22', 'Diploma', 'Petroleum Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('da3cfb3d-3a2f-4d65-9071-fa38400274ca', 'Diploma', 'Naval Architecture and Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('d2cf1120-d862-49fa-90d7-d23695905a4f', 'Diploma', 'Mechanical Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('92ecae63-4f22-4c05-aab9-a50de47dfc9e', 'MBA', 'Shipping & Logistics Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('e1154d72-c4ac-44c9-88ca-4c5f0e6d3136', 'MBA', 'Shipping Finance', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('395df969-507e-4aab-90d0-fce5569cab97', 'MBA', 'Oil & Gas Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('feb58bd1-eac1-407b-9708-0e934a58df85', 'MBA', 'Marine Human Resource Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('400637d3-3402-4d88-9478-5ef3800ba966', 'MBA', 'Hospital Administration', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('861b0889-570a-49f2-bb98-0849593fe010', 'B.Sc.', 'Food Processing Technology and Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('7d30b6f2-7094-42cb-aeef-0b44c037b3ab', 'B.Sc.', 'Data Science and Analytics', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('6126bb8d-4d33-4dbb-869f-2132649857b1', 'B.Sc.', 'Artificial Intelligence and Machine Learning', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9fed8822-a360-4800-bc41-07e89c6df901', 'B.Sc.', 'Robotics and Artificial Intelligence', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('802774aa-9d76-49a8-b7b1-bb24f089f71a', 'B.Sc.', 'Artificial Intelligence and Data Science', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('ca3e1cbe-594c-4ddf-ad45-fcf84d7bf572', 'B.Sc.', 'Aviation', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('0f0e33c4-9f35-49fc-8d8f-75f48a7ecd38', 'B.Sc.', 'Ship Operation and Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('dde928f7-6f5e-48f1-8f5a-c1d124d6f715', 'B.Sc.', 'Ship Operations Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('430342ba-a8a1-443d-af99-9d6bbbf40907', 'B.Sc.', 'Nautical Science', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('bb5ac9c9-acd6-4912-bd08-fd2e3c2615d1', 'BBA', 'Airlines and Airport Management', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('a00cc4ea-92b7-4a17-9618-744658d5e4b7', 'BBA', 'eCommerce and Digital Business', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('0f94926b-2662-480c-ae7b-3aa67d36b229', 'BBA', 'Shipping', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('80b7e545-9141-469f-9eb0-f00af032d13d', 'B.Com', 'General', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('7d2c2653-f677-40d0-a574-99853b4c258c', 'B.Com', 'Logistics and Computer Application', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('4afdacc2-0d56-4751-aac2-edcb735ce341', 'B.Com', 'Financial Technology (FinTech) and Artificial Intelligence (AI)', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('49c8eb9f-0970-48cd-8361-3840c885ae5f', 'B.Sc. (Hons)', 'Anesthesia & Operation Theatre Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('6e1791f1-02af-4d7f-8be8-6b08b28bbc33', 'B.Sc. (Hons)', 'Medical Laboratory Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('f1ab6b64-54ab-4cea-94f1-61c800f9a098', 'B.Sc. (Hons)', 'Cardiovascular Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9c7e581d-1476-464d-a78b-b1b64c551b6d', 'B.Sc. (Hons)', 'Respiratory Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('3dd81a28-3b71-4301-aee2-56e7c90d6f17', 'B.Sc. (Hons)', 'Radiology & Image Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('fc94c19b-e673-4ee6-89b3-b242e6810f0d', 'Ph.D. Programmes', 'Management Studies', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('6500cf26-9c49-4245-990e-8805b0a93319', 'Ph.D. Programmes', 'AMET Business School', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('3cdeca53-301d-4284-955f-4221d893bee1', 'Ph.D. Programmes', 'EEE-Marine', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('cbd96871-1e4d-4b67-b101-1a4a8c5b7180', 'Ph.D. Programmes', 'Marine Bio-Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('a1e553e6-1502-4da5-b1a3-ce5843f023ce', 'Ph.D. Programmes', 'Mechanical Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('d03083e9-5a1a-4e27-aa52-332754109cfa', 'Ph.D. Programmes', 'Petroleum Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('0a101b28-3308-4e89-a1d2-89bc19d97178', 'Ph.D. Programmes', 'Physics', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('6d686efd-a6e2-4ea0-b282-1108a39bcc89', 'Ph.D. Programmes', 'Chemistry', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('32f49834-fa60-4425-8586-06c18de1f183', 'Ph.D. Programmes', 'English', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('9205f8f9-2e27-455f-a6e1-6b3da65373a9', 'Ph.D. Programmes', 'Computer Science and Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('be99fa41-405c-4fc9-84a7-11ea69f5cb44', 'Ph.D. Programmes', 'Marine Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('63d72ed0-9a32-4205-af21-e3b92c05e52a', 'Ph.D. Programmes', 'Mathematics', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('8b6a946b-4e03-4358-9f52-b1fac5dd59d9', 'Ph.D. Programmes', 'Nautical Science', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('2b9a9ff4-6280-4413-965e-43af5157c6b4', 'Ph.D. Programmes', 'Naval Architecture and Offshore Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('23c6f33e-0dab-412c-a900-bb1d76b94850', 'Ph.D. Programmes', 'Mining Engineering', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('883fe996-0e47-478f-ae10-89cb7ee401e2', 'Ph.D. Programmes', 'Food Processing Technology', '2025-10-21 10:55:35.348113+00', '2025-10-21 10:55:35.348113+00'),
    ('7b0b08b2-0158-42ca-9577-ec095712e0f8', 'Special Courses', 'Advanced Diploma in Nautical Science', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('47149a9c-e46c-4d1c-9261-fb8eb71f2cd1', 'Special Courses', 'HND Marine Engineering', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('53334b3f-3c05-4320-9e08-41b8486dc932', 'Special Courses', 'HND Nautical Science', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('21e027ba-31f2-483b-9575-cc8c5744a5e4', 'Special Courses', 'GMDSS - India', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('8b0e3b80-c5c1-454e-b734-f081fb98315b', 'Special Courses', 'GMDSS - UK', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('bee80e3e-515a-4042-8c65-6afa3cb4eea6', 'Special Courses', 'B.Voc. Banking, Financial Services and Insurance', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('bc24c63d-7680-4af4-847e-79910527054b', 'Special Courses', 'B.B.M. Shipping', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('17e8540e-318d-4b02-98ec-5de1e0bb8d6b', 'Special Courses', 'Electro Technical Officers (ETO)', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('fb55afd5-d568-4c2a-98e8-74e08cbf78d3', 'Special Courses', 'Graduate Marine Engineering (GME)', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('19d0ae9d-1114-4705-99cd-6e1b4b4368b9', 'Special Courses', 'GP Rating', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('25f1d45b-ac8e-4059-833c-6f2ac29ce630', 'Special Courses', 'MEEO', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('1a120402-95a2-433e-8a9e-370f81a66518', 'Special Courses', 'DNS', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('38e0dfea-76b1-4aee-8bee-be43cf3da12b', 'Special Courses', 'MS by Research in Offshore and Subsea Engineering', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('b683382a-35b1-4824-a417-8a47ebbc0db9', 'Special Courses', 'M.Sc. Marine Biotechnology', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:27:34.55616+00'),
    ('12496dde-e1ba-4a81-90c4-d310f32d9211', 'Special Courses', 'DMS', '2025-11-07 10:52:48.618774+00', '2025-11-07 10:52:48.618774+00'),
    ('4c64a606-512d-4c97-bbac-c50268371387', 'Special Courses', 'MS in Shipping & Port Management', '2025-11-07 10:27:34.55616+00', '2025-11-07 10:54:09.679015+00')
ON CONFLICT (id) DO NOTHING;
