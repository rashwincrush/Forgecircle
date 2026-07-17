# Section 04 — Cross-Cutting Infrastructure: 20 Work Orders

### 075 — Brand Collision Resolution / White-Label System
- **Task ID:** TASK-FC-20260716-075
- **Priority:** P0
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_UIUX_PRODUCT, L_DEVOPS, L_FOUNDER
- **Engines:** ForgeBuild
- **Councils:** ProductDecisionCouncil
- **Matrix:** MATRIX-03
- **Persona Policy:** Canonical only
- **Objective:** Remove all "ForgeCircle" hardcoded branding; make every institution see their own brand.
- **DB Objects:** institution_branding (institution_id, logo_url, primary_color, secondary_color, font, custom_css, footer_text)
- **RPCs:** get_branding, update_branding, get_branding_assets
- **Endpoints:** /api/branding, /api/branding/assets
- **Frontend:** BrandingProvider, DynamicLogo, DynamicTheme, CSSInjector
- **Allowed Scope:** All frontend components (replace hardcoded brand), new branding table
- **Forbidden Scope:** No changes to business logic
- **Acceptance Criteria:** Zero hardcoded "ForgeCircle" in user-facing UI; each institution sees their brand; CSS overrides work
- **Required Evidence:** Branding audit (grep for hardcoded brand), per-institution screenshot, CSS override test

### 076 — India Data Residency / Hosting Migration
- **Task ID:** TASK-FC-20260716-076
- **Priority:** P1
- **Layers:** L_DEVOPS, L_DATABASE, L_SECURITY, L_FOUNDER
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Migrate Supabase hosting to India region (Mumbai) for DPDP data residency compliance.
- **DB Objects:** (migration of all existing tables)
- **Endpoints:** (all — DNS cutover)
- **Allowed Scope:** Infrastructure only — no code changes
- **Forbidden Scope:** No data loss; requires maintenance window and founder approval
- **Acceptance Criteria:** All data hosted in India region; DPDP data residency requirement met; zero data loss
- **Required Evidence:** Migration plan, data validation report, DNS cutover test, rollback plan

### 077 — Audit Trail Immutability
- **Task ID:** TASK-FC-20260716-077
- **Priority:** P1
- **Layers:** L_DATABASE, L_SECURITY, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** SecurityComplianceCouncil, ClaimSafetyCouncil
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Make all audit tables (admin_actions, directory_audit_logs, etc.) immutable — no UPDATE/DELETE possible.
- **DB Objects:** ALTER all audit tables: REVOKE UPDATE, DELETE from all roles; add trigger to prevent UPDATE/DELETE
- **RPCs:** (none — trigger-based)
- **Allowed Scope:** Audit tables only
- **Forbidden Scope:** No changes to non-audit tables
- **Acceptance Criteria:** No role can UPDATE or DELETE audit records; trigger blocks attempts; INSERT only
- **Required Evidence:** Immutability test (try UPDATE/DELETE as each role), trigger test

### 078 — Rate Limiting Enhancement
- **Task ID:** TASK-FC-20260716-078
- **Priority:** P2
- **Layers:** L_BACKEND, L_SECURITY, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Enhance rate limiting to cover all sensitive endpoints (auth, file upload, API calls).
- **DB Objects:** rate_limit_config (endpoint_pattern, limit, window, per_role_overrides)
- **RPCs:** check_rate_limit, update_rate_limit_config
- **Edge Functions:** rate-limiter-middleware
- **Endpoints:** /api/rate-limits
- **Allowed Scope:** Rate limit infrastructure
- **Acceptance Criteria:** All sensitive endpoints rate-limited; per-role overrides work; 429 response with Retry-After header
- **Required Evidence:** Rate limit test per endpoint, 429 response test, per-role override test

### 079 — CSP and Security Headers
- **Task ID:** TASK-FC-20260716-079
- **Priority:** P1
- **Layers:** L_SECURITY, L_DEVOPS, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Implement Content Security Policy, X-Frame-Options, X-Content-Type-Options, Strict-Transport-Security.
- **DB Objects:** (none — infrastructure config)
- **Endpoints:** (all — headers on all responses)
- **Allowed Scope:** Vite config, Supabase edge function config, CDN config
- **Acceptance Criteria:** All security headers present; CSP blocks inline scripts; no mixed content
- **Required Evidence:** Header scan report, CSP violation test, securityheaders.com score

### 080 — Database Index Optimization
- **Task ID:** TASK-FC-20260716-080
- **Priority:** P2
- **Layers:** L_DATABASE, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** TechnicalAuditCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Audit and optimize all database indexes; remove unused; add missing.
- **DB Objects:** (index audit and creation/dropping)
- **RPCs:** (none)
- **Allowed Scope:** Indexes only — no schema changes
- **Acceptance Criteria:** No missing indexes for FKs; no duplicate indexes; query performance improved
- **Required Evidence:** Index audit report, before/after query performance comparison, db_health_check.sql output

### 081 — Edge Function Cold Start Optimization
- **Task ID:** TASK-FC-20260716-081
- **Priority:** P2
- **Layers:** L_DEVOPS, L_BACKEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Councils:** TechnicalAuditCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Optimize edge function cold starts; implement warming strategy.
- **DB Objects:** (none)
- **Edge Functions:** (all — optimize)
- **Allowed Scope:** All edge functions
- **Acceptance Criteria:** Cold start < 2s for all functions; warming cron configured
- **Required Evidence:** Cold start timing report per function, warming test

### 082 — Frontend Bundle Analysis & Code Splitting
- **Task ID:** TASK-FC-20260716-082
- **Priority:** P2
- **Layers:** L_FRONTEND, L_DEVOPS, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Analyze bundle size; implement code splitting for routes; lazy load heavy components.
- **DB Objects:** (none)
- **Frontend:** React.lazy for all route components, dynamic imports for heavy libs
- **Allowed Scope:** apps/web Vite config and route components
- **Acceptance Criteria:** Initial bundle < 200KB gzipped; route chunks < 100KB each; Lighthouse > 90
- **Required Evidence:** Bundle analysis report, Lighthouse score, chunk size report

### 083 — Realtime Subscription Optimization
- **Task ID:** TASK-FC-20260716-083
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Optimize Supabase realtime subscriptions; reduce unnecessary subscriptions; add cleanup.
- **DB Objects:** ALTER tables SET REPLICA IDENTITY DEFAULT (where not needed)
- **Frontend:** useSubscription hook with cleanup, subscription manager
- **Allowed Scope:** Realtime config and subscription hooks
- **Acceptance Criteria:** No memory leaks from subscriptions; only necessary tables have realtime; connection pool stable
- **Required Evidence:** Memory leak test, subscription count test, connection stability test

### 084 — CI/CD Pipeline Enhancement
- **Task ID:** TASK-FC-20260716-084
- **Priority:** P2
- **Layers:** L_DEVOPS, L_QA
- **Engines:** ForgeBuild, ForgeQA
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Enhance CI/CD: add bundle size check, Lighthouse CI, dependency audit, SAST scan.
- **DB Objects:** (none)
- **Allowed Scope:** .github/workflows/ only
- **Acceptance Criteria:** CI runs bundle check, Lighthouse, npm audit, SAST; all gates must pass
- **Required Evidence:** CI green run, Lighthouse CI report, SAST report

### 085 — Staging Environment Setup
- **Task ID:** TASK-FC-20260716-085
- **Priority:** P1
- **Layers:** L_DEVOPS, L_DATABASE, L_FOUNDER
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Set up staging environment with its own Supabase project for pre-production testing.
- **DB Objects:** (full schema clone)
- **Endpoints:** staging.forgecircle.in
- **Allowed Scope:** New Supabase project, new Vercel deployment target
- **Acceptance Criteria:** Staging has same schema as prod; data is anonymized; auto-deploys from staging branch
- **Required Evidence:** Staging URL, schema parity test, anonymization test

### 086 — API Versioning
- **Task ID:** TASK-FC-20260716-086
- **Priority:** P2
- **Layers:** L_BACKEND, L_DEVOPS
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add API versioning (v1, v2) for forward compatibility.
- **DB Objects:** (none)
- **Endpoints:** /api/v1/*, /api/v2/*
- **Allowed Scope:** API route configuration
- **Acceptance Criteria:** v1 endpoints preserved; v2 can add breaking changes; version header supported
- **Required Evidence:** v1 compatibility test, v2 endpoint test

### 087 — Webhook System for External Integrations
- **Task ID:** TASK-FC-20260716-087
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_QA
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Outgoing webhooks for external systems (ERP, CRM, analytics) to subscribe to platform events.
- **DB Objects:** webhook_endpoints, webhook_subscriptions, webhook_deliveries, webhook_retry_log
- **RPCs:** register_webhook, trigger_webhook, get_delivery_status
- **Edge Functions:** webhook-sender, webhook-retry-processor
- **Endpoints:** /api/webhooks, /api/webhooks/:id/deliveries
- **Allowed Scope:** New webhook tables, edge functions
- **Acceptance Criteria:** Webhooks deliver with retry; HMAC signature verified; delivery log maintained
- **Required Evidence:** Delivery test, retry test, signature verification test

### 088 — File Storage Optimization
- **Task ID:** TASK-FC-20260716-088
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_DEVOPS, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Optimize Supabase Storage: add image compression, virus scanning, storage quotas per tenant.
- **DB Objects:** storage_quotas, file_scan_results
- **Edge Functions:** image-compressor, virus-scanner
- **Allowed Scope:** Storage config and new edge functions
- **Acceptance Criteria:** Images auto-compressed; files virus-scanned; tenant storage quotas enforced
- **Required Evidence:** Compression test, scan test, quota enforcement test

### 089 — Backup & Disaster Recovery
- **Task ID:** TASK-FC-20260716-089
- **Priority:** P1
- **Layers:** L_DEVOPS, L_DATABASE, L_FOUNDER
- **Engines:** ForgeBuild
- **Councils:** SecurityComplianceCouncil
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Automated daily backups with 30-day retention; disaster recovery plan; quarterly DR drill.
- **DB Objects:** (backup config)
- **Allowed Scope:** Supabase backup config, DR documentation
- **Acceptance Criteria:** Daily backups run; restore tested; RTO < 4 hours; RPO < 24 hours
- **Required Evidence:** Backup log, restore test, DR plan document

### 090 — Analytics & Event Tracking
- **Task ID:** TASK-FC-20260716-090
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Comprehensive analytics: user actions, feature usage, funnel tracking, cohort analysis.
- **DB Objects:** analytics_events, analytics_funnels, analytics_cohorts, analytics_dashboards
- **RPCs:** track_event, get_funnel_data, get_cohort_data
- **Edge Functions:** analytics-processor
- **Endpoints:** /api/analytics/events, /api/analytics/funnels, /api/analytics/cohorts
- **Frontend:** AnalyticsDashboard, FunnelChart, CohortTable, EventTracker
- **Allowed Scope:** New analytics tables, edge function, frontend
- **Acceptance Criteria:** Events tracked from all modules; funnels calculate correctly; cohort analysis works
- **Required Evidence:** Event tracking test, funnel calculation test, cohort test

### 091 — Search Infrastructure (Elasticsearch/Meilisearch)
- **Task ID:** TASK-FC-20260716-091
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_DEVOPS, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Add full-text search infrastructure for directory, jobs, events, news.
- **DB Objects:** search_index_config, search_sync_log
- **Edge Functions:** search-indexer, search-query
- **Endpoints:** /api/search
- **Allowed Scope:** New search infrastructure
- **Acceptance Criteria:** Search returns relevant results across modules; fuzzy matching works; search < 100ms
- **Required Evidence:** Search relevance test, performance test, index sync test

### 092 — Email Template System Enhancement
- **Task ID:** TASK-FC-20260716-092
- **Priority:** P2
- **Layers:** L_BACKEND, L_FRONTEND, L_QA
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Enhance email template system: visual editor, per-institution templates, A/B testing.
- **DB Objects:** email_templates (enhance existing), email_template_versions, email_ab_tests
- **RPCs:** create_email_template, render_email, send_templated_email (enhance)
- **Edge Functions:** (uses existing send-templated-email)
- **Endpoints:** /api/email/templates, /api/email/templates/:id/preview
- **Frontend:** EmailTemplateEditor, EmailPreview, EmailABTest
- **Allowed Scope:** Email infrastructure
- **Acceptance Criteria:** Templates can be visually edited; per-institution overrides work; A/B testing tracks open rates
- **Required Evidence:** Template render test, per-institution override test, A/B test

### 093 — Mobile App: React Native / Expo Scaffold
- **Task ID:** TASK-FC-20260716-093
- **Priority:** P2
- **Layers:** L_FRONTEND, L_DEVOPS, L_QA, L_FOUNDER
- **Engines:** ForgeBuild
- **Matrix:** MATRIX-03, MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Build React Native/Expo mobile app scaffold with core flows (auth, dashboard, directory, messaging).
- **DB Objects:** (uses existing Supabase backend)
- **Endpoints:** (uses existing API)
- **Frontend:** App.tsx, Navigation, AuthStack, MainStack, Dashboard, DirectoryScreen, MessagingScreen
- **Allowed Scope:** New apps/mobile directory
- **Acceptance Criteria:** App builds and runs on iOS + Android; auth flow works; core screens render
- **Required Evidence:** iOS build, Android build, auth flow test, screen render test

### 094 — Cron Job Management System
- **Task ID:** TASK-FC-20260716-094
- **Priority:** P2
- **Layers:** L_DATABASE, L_BACKEND, L_DEVOPS, L_QA
- **Engines:** ForgeBuild, ForgeAutomation
- **Matrix:** MATRIX-12
- **Persona Policy:** Canonical only
- **Objective:** Centralized cron job management: schedule, monitor, alert on failure.
- **DB Objects:** cron_jobs, cron_executions, cron_alerts
- **RPCs:** get_cron_status, trigger_cron_manually, update_cron_schedule
- **Endpoints:** /api/cron, /api/cron/:id/executions
- **Frontend:** CronDashboard, CronJobList, ExecutionHistory
- **Allowed Scope:** New cron management tables, frontend
- **Acceptance Criteria:** All cron jobs visible in dashboard; failures alerted; manual trigger works
- **Required Evidence:** Cron status test, failure alert test, manual trigger test
