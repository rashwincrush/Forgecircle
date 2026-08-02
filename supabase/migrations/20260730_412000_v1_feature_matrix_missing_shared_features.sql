-- Migration: 20260730_412000_v1_feature_matrix_missing_shared_features
-- Purpose: FOR-006 — Seed missing shared Confluence features into feature_catalog
--          and map them to the base packages. This is the first step toward
--          the 16-feature package matrix; it unblocks shared modules (News,
--          Messaging) for package-gated tenants.

BEGIN;

-- Platform default tenant for catalog rows.
-- feature_catalog is tenant-scoped; all package-level flags live on the
-- default platform tenant so they are available globally.
DO $$
DECLARE
  v_default_tenant_id uuid := '00000000-0000-0000-0000-000000000001'::uuid;
BEGIN
  -- News
  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'news_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('news_enabled', 'News', 'News articles, categories, comments, views tracking, and admin analytics.', true, v_default_tenant_id);
  END IF;

  -- Messaging
  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'messaging_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('messaging_enabled', 'Messaging', 'Direct messages and group chat with realtime updates, attachments, and content moderation.', true, v_default_tenant_id);
  END IF;

  -- Job portal dual-mode flags (foundation for the Confluence referral/ATS split).
  -- These are not yet used by the UI; the existing jobs module still uses jobs_enabled.
  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'job_referrals_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('job_referrals_enabled', 'Job Referrals', 'Alumni post job referrals from their companies; other alumni see and apply.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'job_ats_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('job_ats_enabled', 'Job ATS Mode', 'Employers post jobs directly; students apply through the placement portal.', true, v_default_tenant_id);
  END IF;

  -- Cross-module bundle differentiators (Complete Campus only).
  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'cross_module_analytics_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('cross_module_analytics_enabled', 'Cross-Module Analytics', 'Analytics combining alumni and placement data.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'alumni_student_mentorship_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('alumni_student_mentorship_enabled', 'Alumni to Student Mentorship', 'Cross-module mentorship linking alumni mentors with student mentees.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'alumni_jobs_for_students_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('alumni_jobs_for_students_enabled', 'Alumni Jobs for Students', 'Alumni post job referrals that students can apply to.', true, v_default_tenant_id);
  END IF;

  -- Placement-module sub-features (Placements and Complete Campus only).
  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'company_crm_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('company_crm_enabled', 'Company CRM', 'Track companies, contacts, and hiring relationships.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'applicant_tracking_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('applicant_tracking_enabled', 'Applicant Tracking', 'Full ATS for placement drives, applications, and pipelines.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'placement_reports_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('placement_reports_enabled', 'Placement Reports', 'Department, batch, and NIRF-style placement reports.', true, v_default_tenant_id);
  END IF;

  IF NOT EXISTS (SELECT 1 FROM public.feature_catalog WHERE feature_key = 'batch_eligibility_enabled') THEN
    INSERT INTO public.feature_catalog (feature_key, display_name, description, is_active, tenant_id)
    VALUES ('batch_eligibility_enabled', 'Batch Eligibility', 'Define and evaluate placement eligibility rules by batch.', true, v_default_tenant_id);
  END IF;
END;
$$;

-- Map the new shared/sub-feature flags to the 16-feature Confluence matrix.
DO $$
DECLARE
  v_alumni uuid;
  v_placements uuid;
  v_complete uuid;
  v_default uuid;
  v_news uuid;
  v_messaging uuid;
  v_job_referrals uuid;
  v_job_ats uuid;
  v_cross_analytics uuid;
  v_alumni_student_mentorship uuid;
  v_alumni_jobs_for_students uuid;
  v_company_crm uuid;
  v_applicant_tracking uuid;
  v_placement_reports uuid;
  v_batch_eligibility uuid;
BEGIN
  SELECT id INTO v_alumni FROM public.packages WHERE package_key = 'alumni_connect';
  SELECT id INTO v_placements FROM public.packages WHERE package_key = 'placements';
  SELECT id INTO v_complete FROM public.packages WHERE package_key = 'complete_campus';
  SELECT id INTO v_default FROM public.packages WHERE package_key = 'default';

  SELECT id INTO v_news FROM public.feature_catalog WHERE feature_key = 'news_enabled';
  SELECT id INTO v_messaging FROM public.feature_catalog WHERE feature_key = 'messaging_enabled';
  SELECT id INTO v_job_referrals FROM public.feature_catalog WHERE feature_key = 'job_referrals_enabled';
  SELECT id INTO v_job_ats FROM public.feature_catalog WHERE feature_key = 'job_ats_enabled';
  SELECT id INTO v_cross_analytics FROM public.feature_catalog WHERE feature_key = 'cross_module_analytics_enabled';
  SELECT id INTO v_alumni_student_mentorship FROM public.feature_catalog WHERE feature_key = 'alumni_student_mentorship_enabled';
  SELECT id INTO v_alumni_jobs_for_students FROM public.feature_catalog WHERE feature_key = 'alumni_jobs_for_students_enabled';
  SELECT id INTO v_company_crm FROM public.feature_catalog WHERE feature_key = 'company_crm_enabled';
  SELECT id INTO v_applicant_tracking FROM public.feature_catalog WHERE feature_key = 'applicant_tracking_enabled';
  SELECT id INTO v_placement_reports FROM public.feature_catalog WHERE feature_key = 'placement_reports_enabled';
  SELECT id INTO v_batch_eligibility FROM public.feature_catalog WHERE feature_key = 'batch_eligibility_enabled';

  -- Shared features: all three base packages + default.
  IF v_news IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_news, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_alumni), (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_messaging IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_messaging, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_alumni), (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  -- Job referrals: Alumni Connect + Complete Campus.
  IF v_job_referrals IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_job_referrals, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_alumni), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  -- Job ATS: Placements + Complete Campus.
  IF v_job_ats IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_job_ats, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  -- Cross-module bundle differentiators: Complete Campus only.
  IF v_cross_analytics IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_cross_analytics, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_alumni_student_mentorship IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_alumni_student_mentorship, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_alumni_jobs_for_students IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_alumni_jobs_for_students, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  -- Placement sub-features: Placements + Complete Campus.
  IF v_company_crm IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_company_crm, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_applicant_tracking IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_applicant_tracking, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_placement_reports IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_placement_reports, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;

  IF v_batch_eligibility IS NOT NULL THEN
    INSERT INTO public.package_features (package_id, feature_id, tenant_id)
    SELECT p, v_batch_eligibility, '00000000-0000-0000-0000-000000000001'::uuid
    FROM (VALUES (v_placements), (v_complete), (v_default)) AS t(p)
    WHERE p IS NOT NULL
    ON CONFLICT DO NOTHING;
  END IF;
END;
$$;

COMMIT;
