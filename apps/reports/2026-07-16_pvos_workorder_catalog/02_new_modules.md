# Section 02 — New Modules (FADOS Strategy): 18 Work Orders

Each new module includes ALL layers: database tables, RPCs, edge functions, frontend components, routes, hooks, RLS, tests.

### 025 — Multi-Tenancy & Institution Management (FC-MOD-27)
- **Task ID:** TASK-FC-20260716-025
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_FRONTEND, L_QA, L_DEVOPS, L_FOUNDER
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, TechnicalAuditCouncil, ProductDecisionCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build multi-tenant architecture: tenant_id on all tables, tenant RLS, institution management UI.
- **DB Objects:** institutions, institution_settings, institution_branding, tenant_memberships; ALTER all existing tables ADD tenant_id UUID NOT NULL DEFAULT current_tenant_id()
- **RPCs:** create_institution, get_institution_config, update_institution_settings, switch_tenant, get_current_tenant
- **Edge Functions:** tenant-context-middleware
- **Endpoints:** /api/institutions, /api/institutions/:id, /api/tenant/switch
- **Frontend:** InstitutionSelector, InstitutionSettings, BrandingEditor, TenantDashboard
- **Routes:** /admin/institutions, /admin/institutions/:id, /admin/branding
- **Hooks:** useInstitution, useTenantContext, useInstitutionBranding
- **RLS:** All existing 180+ tables need tenant_id policy: `tenant_id = current_tenant_id()`
- **Tests:** Tenant isolation test (cross-tenant data access must fail), tenant switch test, branding override test
- **Allowed Scope:** All tables (add tenant_id), new institution tables, tenant middleware
- **Forbidden Scope:** No data migration without backup; no dropping existing RLS policies
- **Acceptance Criteria:** Cross-tenant data access impossible; institution branding overrides work; all existing tests still pass
- **Required Evidence:** Tenant isolation test output, RLS policy audit, migration log, before/after test comparison

### 026 — Discipline Template System (FC-MOD-28)
- **Task ID:** TASK-FC-20260716-026
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA, L_UIUX_PRODUCT
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ProductDecisionCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build discipline template system: field registry, 3 discipline packs (Engineering, Medical, Law), template assignment per institution.
- **DB Objects:** discipline_templates, field_registry, field_definitions, template_field_overrides, institution_template_assignments
- **RPCs:** get_template_fields, assign_template, get_field_registry, create_custom_field
- **Endpoints:** /api/templates, /api/templates/:id/fields, /api/fields, /api/institutions/:id/template
- **Frontend:** TemplateManager, FieldRegistryEditor, DisciplineSelector, TemplatePreview
- **Routes:** /admin/templates, /admin/templates/:id, /admin/fields, /admin/institutions/:id/template
- **Hooks:** useDisciplineTemplate, useFieldRegistry, useTemplateFields
- **Tests:** Template assignment test, field rendering test per discipline, custom field test
- **Allowed Scope:** New tables only; read-only on existing profile tables
- **Forbidden Scope:** No changes to existing profile schema
- **Acceptance Criteria:** 3 discipline templates (Engineering, Medical, Law) functional; custom fields work; template switching preserves data
- **Required Evidence:** Template config JSON, field rendering test per discipline, data preservation test on template switch

### 027 — Field Registry (FC-MOD-28-FEAT-01)
- **Task ID:** TASK-FC-20260716-027
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** TechnicalAuditCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build the universal field registry that powers discipline templates.
- **DB Objects:** field_registry (id, key, label, type, validation, options, is_system, is_custom), field_type_definitions
- **RPCs:** register_field, get_field_definition, validate_field_value
- **Endpoints:** /api/fields, /api/fields/:key
- **Frontend:** FieldEditor, FieldValidator, FieldTypePicker
- **Tests:** Field type validation test (text, number, date, select, multiselect, file, rich text)
- **Allowed Scope:** field_registry table and related only
- **Acceptance Criteria:** All field types validated; custom fields can be added without code changes
- **Required Evidence:** Field type test matrix, validation test output

### 028 — Report Studio (FC-MOD-29)
- **Task ID:** TASK-FC-20260716-028
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA, L_UIUX_PRODUCT, L_FOUNDER
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ProductDecisionCouncil, QAEvidenceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build generic report engine + NAAC report packs + NIRF GO format exports.
- **DB Objects:** report_templates, report_definitions, report_instances, report_data_sources, report_schedules, naac_criteria_mapping, nirf_format_definitions
- **RPCs:** generate_report, get_report_data, export_naac_pack, export_nirf_go, schedule_report, get_report_templates
- **Edge Functions:** report-generator, naac-export, nirf-export
- **Endpoints:** /api/reports, /api/reports/naac, /api/reports/nirf, /api/reports/:id/export
- **Frontend:** ReportStudio, ReportBuilder, ReportViewer, NAACDashboard, NIRFDashboard, ExportDialog
- **Routes:** /admin/reports, /admin/reports/naac, /admin/reports/nirf, /admin/reports/builder
- **Hooks:** useReportData, useNAACMetrics, useNIRFData, useReportScheduler
- **Tests:** NAAC Criterion 5.2/5.4 data accuracy test, NIRF GO format validation test, report export test
- **Allowed Scope:** New report tables, new edge functions, new frontend pages
- **Forbidden Scope:** No changes to placement or outcome evidence data sources
- **Acceptance Criteria:** NAAC report pack generates valid PDF; NIRF GO export matches government format; custom reports can be built
- **Required Evidence:** NAAC PDF sample, NIRF GO CSV sample, report builder test, data accuracy validation against source tables

### 029 — NAAC Report Pack (FC-MOD-29-FEAT-01)
- **Task ID:** TASK-FC-20260716-029
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ClaimSafetyCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build NAAC-specific report packs for Criteria 5.2 (Alumni Engagement) and 5.4 (Outcome Evidence).
- **DB Objects:** naac_criteria_definitions, naac_evidence_mapping, naac_report_instances
- **RPCs:** get_naac_criteria_data, export_naac_criterion, validate_naac_evidence
- **Endpoints:** /api/reports/naac/criteria/:id, /api/reports/naac/export
- **Frontend:** NAACCriteriaView, NAACEvidenceCollector, NAACExportButton
- **Tests:** NAAC criteria data accuracy test, evidence chain test, export format test
- **Allowed Scope:** NAAC-specific tables and endpoints only
- **Acceptance Criteria:** Criteria 5.2 and 5.4 reports generate correctly; evidence has chain of custody
- **Required Evidence:** NAAC report sample, evidence chain audit, criteria data validation

### 030 — NIRF Report Pack (FC-MOD-29-FEAT-02)
- **Task ID:** TASK-FC-20260716-030
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ClaimSafetyCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build NIRF GO format export for placement outcomes and higher studies data.
- **DB Objects:** nirf_go_definitions, nirf_data_mapping, nirf_report_instances
- **RPCs:** get_nirf_outcome_data, export_nirf_go, validate_nirf_data
- **Endpoints:** /api/reports/nirf/go, /api/reports/nirf/export
- **Frontend:** NIRFGOEditor, NIRFDataValidator, NIRFExportButton
- **Tests:** NIRF GO format validation, outcome data accuracy test, higher studies tracking test
- **Allowed Scope:** NIRF-specific tables and endpoints only
- **Acceptance Criteria:** NIRF GO export matches government template; placement + higher studies data complete
- **Required Evidence:** NIRF GO CSV sample, data validation against offer_letters table, format compliance check

### 031 — IPRS-Compliant Offer Capture (FC-MOD-17-FEAT-01)
- **Task ID:** TASK-FC-20260716-031
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ClaimSafetyCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add IPRS-compliant salary component breakdown to offer_letters table.
- **DB Objects:** ALTER offer_letters ADD columns: base_salary, variable_pay, esop_value, joining_bonus, location_allowance, total_ctc, currency, offer_type (on-campus/off-campus), higher_studies_flag
- **RPCs:** submit_iprs_offer, get_iprs_breakdown, validate_offer_components
- **Endpoints:** /api/placement/offers/iprs
- **Frontend:** IPRSOfferForm, SalaryBreakdownEditor, OfferVerificationBadge
- **Tests:** IPRS component validation test, total CTC calculation test, currency conversion test
- **Allowed Scope:** offer_letters table (add columns), new RPCs, new form components
- **Forbidden Scope:** No changes to placement drive logic
- **Acceptance Criteria:** Offer letters capture full IPRS breakdown; total CTC auto-calculates; data exports to NIRF
- **Required Evidence:** IPRS form test, CTC calculation test, NIRF export integration test

### 032 — Evidence Center (FC-MOD-30)
- **Task ID:** TASK-FC-20260716-032
- **Priority:** P0
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, ClaimSafetyCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build evidence center with chain-of-custody for NAAC/NIRF submission evidence.
- **DB Objects:** evidence_objects, evidence_chain, evidence_verifications, evidence_attachments, evidence_audit_trail
- **RPCs:** submit_evidence, verify_evidence, get_evidence_chain, export_evidence_pack
- **Edge Functions:** evidence-hash-generator (SHA-256 for chain of custody)
- **Endpoints:** /api/evidence, /api/evidence/:id/chain, /api/evidence/export
- **Frontend:** EvidenceCenter, EvidenceUploader, EvidenceChainViewer, VerificationWorkflow, ExportPackDialog
- **Routes:** /admin/evidence, /admin/evidence/:id, /admin/evidence/verify
- **Hooks:** useEvidence, useEvidenceChain, useEvidenceVerification
- **Tests:** Chain of custody test, tamper detection test, evidence export test
- **Allowed Scope:** New evidence tables and endpoints only
- **Forbidden Scope:** No changes to outcome evidence module
- **Acceptance Criteria:** Evidence has immutable chain of custody; tamper detection works; export pack includes all metadata
- **Required Evidence:** Chain of custody test, tamper detection test, export pack sample

### 033 — Self-Serve Excel Importer (FC-MOD-31)
- **Task ID:** TASK-FC-20260716-033
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA, L_UIUX_PRODUCT
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil, ProductDecisionCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build self-serve Excel/CSV import wizard with column mapping, dry-run, and validation.
- **DB Objects:** import_jobs, import_mappings, import_validation_results, import_templates (uses existing csv_import_history)
- **RPCs:** create_import_job, upload_import_file, map_columns, dry_run_import, execute_import, get_import_status
- **Edge Functions:** excel-parser, import-validator
- **Endpoints:** /api/imports, /api/imports/:id/dry-run, /api/imports/:id/execute
- **Frontend:** ImportWizard, FileUploader, ColumnMapper, DryRunPreview, ValidationReport, ImportHistory
- **Routes:** /admin/imports, /admin/imports/new, /admin/imports/:id, /admin/imports/history
- **Hooks:** useImportJob, useColumnMapping, useDryRun
- **Tests:** Column mapping test, dry-run validation test, large file import test, error handling test
- **Allowed Scope:** New import tables, edge functions, frontend wizard
- **Forbidden Scope:** No direct writes to production tables without dry-run approval
- **Acceptance Criteria:** Admin can import alumni/student data via Excel without engineering help; dry-run catches errors; column mapping is saved for reuse
- **Required Evidence:** Import wizard flow test, dry-run report sample, 1000-row import test, error recovery test

### 034 — Institution Setup Wizard (FC-MOD-32)
- **Task ID:** TASK-FC-20260716-034
- **Priority:** P1
- **Layers:** L_FRONTEND, L_BACKEND, L_DATABASE, L_UIUX_PRODUCT, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ProductDecisionCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build institution onboarding wizard: create institution, configure branding, select discipline template, import initial data, set up admin.
- **DB Objects:** institution_setup_steps, institution_onboarding_state
- **RPCs:** start_onboarding, complete_step, get_onboarding_state, finish_onboarding
- **Endpoints:** /api/onboarding, /api/onboarding/step/:id
- **Frontend:** OnboardingWizard, Step1_InstitutionInfo, Step2_Branding, Step3_DisciplineTemplate, Step4_ImportData, Step5_AdminSetup, Step6_Review
- **Routes:** /onboarding, /onboarding/step/:id
- **Hooks:** useOnboarding, useOnboardingStep
- **Tests:** Full onboarding flow test, partial save/resume test, skip step test
- **Allowed Scope:** New onboarding tables, wizard components
- **Forbidden Scope:** No changes to institution management module
- **Acceptance Criteria:** New institution can be fully set up in < 15 minutes; wizard saves progress; all steps have validation
- **Required Evidence:** Full onboarding flow test, resume test, validation test per step

### 035 — Packaging & Billing System (FC-MOD-33)
- **Task ID:** TASK-FC-20260716-035
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_SECURITY, L_QA, L_FOUNDER
- **Engines:** ForgeBuild, ForgeRevenue
- **Councils:** ProductDecisionCouncil, SecurityComplianceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build packaging, entitlement, and billing system for multi-institution SaaS.
- **DB Objects:** packages, package_features, entitlements, subscriptions, invoices, payment_transactions, billing_events, usage_meter
- **RPCs:** create_package, assign_package, check_entitlement, generate_invoice, record_payment, get_usage
- **Edge Functions:** billing-worker, invoice-generator, usage-aggregator
- **Endpoints:** /api/billing/packages, /api/billing/subscriptions, /api/billing/invoices, /api/billing/usage
- **Frontend:** PackageManager, SubscriptionManager, InvoiceList, UsageDashboard, BillingSettings
- **Routes:** /admin/billing, /admin/billing/packages, /admin/billing/subscriptions, /admin/billing/invoices
- **Hooks:** useEntitlement, useSubscription, useUsage, useInvoice
- **Tests:** Package assignment test, entitlement check test, invoice generation test, usage metering test
- **Allowed Scope:** New billing tables, edge functions, frontend
- **Forbidden Scope:** No changes to feature flag system (integration only)
- **Acceptance Criteria:** Packages can be created and assigned; entitlements gate features; invoices generate correctly; usage is metered
- **Required Evidence:** Package config, entitlement test, invoice sample, usage report

### 036 — WhatsApp Business API (FC-MOD-34)
- **Task ID:** TASK-FC-20260716-036
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_SECURITY, L_QA, L_DEVOPS
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Replace mock WhatsApp outbox with real WhatsApp Business API integration.
- **DB Objects:** whatsapp_templates, whatsapp_messages, whatsapp_conversations, whatsapp_opt_ins, whatsapp_webhook_events (replace/upgrade existing mock tables)
- **RPCs:** send_whatsapp_message, create_whatsapp_template, get_whatsapp_opt_in, process_whatsapp_webhook
- **Edge Functions:** whatsapp-sender, whatsapp-webhook-handler, whatsapp-template-approver
- **Endpoints:** /api/whatsapp/send, /api/whatsapp/templates, /webhooks/whatsapp
- **Frontend:** WhatsAppDashboard, TemplateManager, MessageHistory, OptInManager
- **Routes:** /admin/whatsapp, /admin/whatsapp/templates, /admin/whatsapp/history
- **Hooks:** useWhatsApp, useWhatsAppTemplates
- **Tests:** Message send test, webhook handling test, opt-in compliance test, template approval test
- **Allowed Scope:** WhatsApp tables, edge functions, frontend
- **Forbidden Scope:** No changes to notification system (integration only)
- **Acceptance Criteria:** Real WhatsApp messages send; webhook receives delivery status; opt-in is enforced; templates are approved before use
- **Required Evidence:** Test message send log, webhook receipt log, opt-in flow test, template approval flow test

### 037 — Vernacular / i18n (FC-MOD-35)
- **Task ID:** TASK-FC-20260716-037
- **Priority:** P1
- **Layers:** L_FRONTEND, L_BACKEND, L_UIUX_PRODUCT, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ProductDecisionCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Add Hindi + Tamil + Telugu translations for all user-facing strings. Currently only job posting flow has i18n.
- **DB Objects:** translation_keys, translations, institution_locale_preferences
- **RPCs:** get_translations, set_institution_locale, get_available_locales
- **Endpoints:** /api/i18n/:locale, /api/institutions/:id/locale
- **Frontend:** LanguageSwitcher, TranslatedString, RTLHandler (for future Urdu/Arabic)
- **Routes:** (all existing routes — add locale prefix /hi/, /ta/, /te/)
- **Hooks:** useTranslation, useLocale, useInstitutionLocale
- **Tests:** Translation completeness test per locale, RTL layout test, locale switch test
- **Allowed Scope:** i18n configuration, translation files, language switcher component
- **Forbidden Scope:** No changes to business logic
- **Acceptance Criteria:** 3 languages (hi, ta, te) fully translated; language switcher works; institution can set default locale
- **Required Evidence:** Translation coverage report per locale, locale switch test, screenshot in each language

### 038 — PWA Layer (FC-MOD-36)
- **Task ID:** TASK-FC-20260716-038
- **Priority:** P1
- **Layers:** L_FRONTEND, L_DEVOPS, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Convert web app to PWA: service worker, offline support, installable, push notifications.
- **DB Objects:** (none — frontend only)
- **Endpoints:** /sw.js (service worker), /manifest.json
- **Frontend:** ServiceWorker, OfflinePage, InstallPrompt, PushNotificationHandler
- **Tests:** Offline access test, install prompt test, push notification test
- **Allowed Scope:** apps/web PWA configuration, service worker, manifest
- **Forbidden Scope:** No changes to business logic
- **Acceptance Criteria:** App is installable; critical pages work offline; push notifications work on mobile
- **Required Evidence:** Lighthouse PWA score, offline test, install test, push notification test

### 039 — SSO Integration (FC-MOD-37)
- **Task ID:** TASK-FC-20260716-039
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_BACKEND, L_QA, L_DEVOPS
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Implement Google, Microsoft, and SAML SSO for institutions.
- **DB Objects:** sso_provider_configs (exists — populate), sso_user_mappings, sso_session_log
- **RPCs:** configure_sso, initiate_sso, handle_sso_callback, link_sso_account
- **Edge Functions:** sso-google-callback, sso-microsoft-callback, sso-saml-callback
- **Endpoints:** /auth/sso/google, /auth/sso/microsoft, /auth/sso/saml, /auth/sso/callback
- **Frontend:** SSOConfigPanel, SSOLoginButtons, SSOLinkingFlow
- **Routes:** /admin/sso, /login/sso
- **Tests:** Google SSO test, Microsoft SSO test, SAML SSO test, account linking test
- **Allowed Scope:** SSO tables, edge functions, auth flow
- **Forbidden Scope:** No changes to existing auth.users structure
- **Acceptance Criteria:** All 3 SSO providers work; institution can configure SSO; accounts can be linked
- **Required Evidence:** SSO flow test per provider, account linking test, institution config test

### 040 — ERP/SIS Connectors (FC-MOD-38)
- **Task ID:** TASK-FC-20260716-040
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_QA, L_DEVOPS
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** TechnicalAuditCouncil, QAEvidenceCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build connectors for common Indian HEI ERP/SIS systems (SAP, Oracle, custom).
- **DB Objects:** erp_connections, erp_sync_jobs, erp_field_mappings, erp_sync_log
- **RPCs:** create_erp_connection, sync_erp_data, get_sync_status, configure_field_mapping
- **Edge Functions:** erp-sync-worker, erp-field-transformer
- **Endpoints:** /api/erp/connections, /api/erp/sync, /api/erp/sync/:id/status
- **Frontend:** ERPConnectionManager, SyncDashboard, FieldMappingEditor, SyncHistory
- **Routes:** /admin/erp, /admin/erp/connections, /admin/erp/sync
- **Tests:** Sync test with mock ERP, field mapping test, error handling test, large sync test
- **Allowed Scope:** New ERP tables, edge functions, frontend
- **Forbidden Scope:** No direct ERP system access without credentials
- **Acceptance Criteria:** Admin can configure ERP connection; sync runs on schedule; field mappings transform data correctly
- **Required Evidence:** Sync test output, field mapping test, error recovery test

### 041 — Stakeholder Survey Distribution (FC-MOD-39)
- **Task ID:** TASK-FC-20260716-041
- **Priority:** P1
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** QAEvidenceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build NAAC's ~100-stakeholder validation survey distribution and collection system.
- **DB Objects:** survey_templates, survey_distributions, survey_responses, survey_recipients, survey_analytics
- **RPCs:** create_survey, distribute_survey, collect_response, get_survey_analytics
- **Edge Functions:** survey-distributor, survey-reminder-sender
- **Endpoints:** /api/surveys, /api/surveys/:id/distribute, /api/surveys/:id/responses
- **Frontend:** SurveyBuilder, SurveyDistributor, ResponseCollector, SurveyAnalytics
- **Routes:** /admin/surveys, /admin/surveys/:id, /admin/surveys/:id/analytics
- **Tests:** Survey distribution test, response collection test, analytics test, reminder test
- **Allowed Scope:** New survey tables, edge functions, frontend
- **Acceptance Criteria:** Survey can be distributed to 100+ stakeholders; responses collected and analyzed; reminders sent automatically
- **Required Evidence:** Distribution test, response collection test, analytics report sample

### 042 — Public Outcomes Microsite (FC-MOD-40)
- **Task ID:** TASK-FC-20260716-042
- **Priority:** P2
- **Layers:** L_FRONTEND, L_BACKEND, L_DATABASE, L_DEVOPS, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ClaimSafetyCouncil, ProductDecisionCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build public-facing outcomes microsite for institutions to publish placement/alumni stats.
- **DB Objects:** public_outcomes_config, public_outcomes_data, microsite_settings
- **RPCs:** publish_outcomes, get_public_outcomes, configure_microsite
- **Endpoints:** /api/public/outcomes/:institutionId, /api/public/microsite/:institutionId
- **Frontend:** PublicOutcomesPage, MicrositeTemplate, OutcomesChart, AlumniMap
- **Routes:** /public/:institutionId/outcomes (public, no auth)
- **Tests:** Public access test (no auth), data accuracy test, SEO test, responsive test
- **Allowed Scope:** New public tables, public routes, microsite frontend
- **Forbidden Scope:** No exposure of PII; no auth-gated data on public routes
- **Acceptance Criteria:** Public outcomes page loads without auth; data is aggregated (no PII); SEO-optimized
- **Required Evidence:** Public access test, PII redaction test, Lighthouse SEO score, data accuracy test

### 043 — Re-engagement Campaigns (FC-MOD-41)
- **Task ID:** TASK-FC-20260716-043
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Councils:** ProductDecisionCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build re-engagement campaign system for inactive alumni.
- **DB Objects:** campaigns, campaign_audiences, campaign_messages, campaign_analytics, campaign_triggers
- **RPCs:** create_campaign, launch_campaign, get_campaign_analytics, trigger_re_engagement
- **Edge Functions:** campaign-sender, campaign-analyzer
- **Endpoints:** /api/campaigns, /api/campaigns/:id/launch, /api/campaigns/:id/analytics
- **Frontend:** CampaignBuilder, AudienceSelector, CampaignCalendar, AnalyticsDashboard
- **Routes:** /admin/campaigns, /admin/campaigns/:id, /admin/campaigns/analytics
- **Tests:** Campaign launch test, audience targeting test, analytics test
- **Allowed Scope:** New campaign tables, edge functions, frontend
- **Acceptance Criteria:** Admin can create and launch re-engagement campaigns; analytics track open/click/response rates
- **Required Evidence:** Campaign launch test, analytics report sample, audience targeting test

### 044 — Peer Benchmarking (FC-MOD-42)
- **Task ID:** TASK-FC-20260716-044
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** ProductDecisionCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Build peer benchmarking: compare institution's alumni engagement, placement, giving metrics against peer set.
- **DB Objects:** benchmark_metrics, benchmark_groups, benchmark_snapshots, peer_comparisons
- **RPCs:** get_benchmark_data, create_benchmark_group, get_peer_comparison
- **Endpoints:** /api/benchmarks, /api/benchmarks/compare
- **Frontend:** BenchmarkDashboard, PeerComparisonChart, MetricSelector, BenchmarkReport
- **Routes:** /admin/benchmarks, /admin/benchmarks/compare
- **Tests:** Benchmark calculation test, peer group test, anonymization test
- **Allowed Scope:** New benchmark tables, frontend
- **Acceptance Criteria:** Institution can see anonymized peer comparison; metrics are accurate; peer data is anonymized
- **Required Evidence:** Benchmark calculation test, anonymization test, comparison report sample
