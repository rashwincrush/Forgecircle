# B2F Traceability — Phase 1 Handoff Packet
**Project:** PROJ-FORGECIRCLE (ForgeCircle)  
**Playbook:** Backend-to-Frontend Traceability Playbook  
**Generated:** 2026-07-28T05:08:54.460442+00:00  
**Mode:** Discovery / Read-only (no code changes)  
**Scope:** Repository & architecture audit + contract surface mapping (Phases 1 & 2)  

---
## 1. Executive Summary
- Frontend surface: **344** route fragments, **21** `api/` modules, **277** unique RPC calls, **28** table/view references, **11** Edge Function invocations.
- Backend surface (from all `supabase/**/*.sql`): **278** tables, **79** views, **1140** functions, **1971** RLS policies.
- Contract drift: **9** orphan RPCs; **1** frontend-referenced objects missing from schema sources.
- DB health (local dev DB): **15** PASS / **9** FAIL.
- P0/P1/P2 risks: **8** P0, **11** P1, **7** P2.

---
## 2. Stack & Boundary Map
### 2.1 Monorepo layout
| Layer | Location | Framework | Notes |
|---|---|---|---|
| Web SPA | `apps/web` | Vite + React 18 + React Router 7 + Tailwind v3 + TanStack Query | Primary user surface |
| Landing | `apps/landing` | Next.js 16 + Tailwind v4 | Static/marketing; no backend calls detected |
| Mobile | `apps/mobile` | Flutter (iOS/Android) | Out of scope for Phase 1 |
| API / Backend | `supabase` | PostgreSQL 17.6 + Supabase Auth/Realtime/Storage/Edge Functions | 278 tables, 79 views, 1,140 functions, 1,971 policies |
| Edge Functions | `supabase/functions/` | Deno/TypeScript | 35 functions |
| CI/CD | `.github/workflows/` + `vercel.json` | Vercel auto-deploy (GitHub Actions deprecated per AGENTS.md) | Existing workflows present but should not be used |

### 2.2 Frontend → Backend data boundary
```
Browser (React SPA) --supabase-js--> Supabase REST/Auth/Realtime/Storage --> PostgreSQL/RLS/Functions
                                 \--> Edge Functions (Deno) --> External APIs / AI / email
```

### 2.3 Key entry points
- `apps/web/src/App.js` — route shell importing 11 route modules.
- `apps/web/src/utils/supabase.js` — singleton Supabase client (`createClient`) with fetch timeout wrapper.
- `apps/web/src/api/*.js` — 21 API helper modules (admin, jobs, groups, messaging, etc.).
- `apps/web/src/contexts/AuthContext.js` — auth session + session revocation RPCs.
- `apps/web/src/api/apiHelpers.js` — canonical permission guards (`has_platform_permission`, `has_tenant_permission`, `current_tenant_id`).

---
## 3. Contract Surface Registry (B2F IDs)
Machine-readable registry: `b2f-traceability-phase1-contract-registry.json`. Highlights below.

### 3.1 RPC calls (orphan + sample mapped)
| B2F ID | RPC Name | Callers | Schema Status | Claim |
|---|---|---|---|---|
| B2F-018 | `admin_hard_delete_user` | apps/web/src/api/adminUsers.js | ORPHAN | PROVEN_ORPHAN |
| B2F-042 | `approve_super_admin_change` | apps/web/src/components/Admin/SuperAdminPanel.js | ORPHAN | PROVEN_ORPHAN |
| B2F-089 | `export_table_data` | apps/web/src/components/Admin/CSVExport.js | ORPHAN | PROVEN_ORPHAN |
| B2F-092 | `get_admin_job_application` | apps/web/src/components/Admin/placement/AdminJobApplicationEditPage.jsx | ORPHAN | PROVEN_ORPHAN |
| B2F-144 | `get_my_consent_preferences` | apps/web/src/api/privacy.js | ORPHAN | PROVEN_ORPHAN |
| B2F-220 | `request_connection_for_event` | apps/web/src/utils/connections.js | ORPHAN | PROVEN_ORPHAN |
| B2F-237 | `set_admin_job_application_status` | apps/web/src/components/Admin/placement/AdminJobApplicationEditPage.jsx | ORPHAN | PROVEN_ORPHAN |
| B2F-244 | `some_rpc` | apps/web/src/utils/circuitBreaker.js | ORPHAN | PROVEN_ORPHAN |
| B2F-261 | `update_my_consent_preference` | apps/web/src/api/privacy.js | ORPHAN | PROVEN_ORPHAN |
| B2F-001 | `add_company_team_member` | apps/web/src/components/Jobs/CompanyTeamManagement.js | mapped | PROVEN |
| B2F-002 | `add_support_ticket_message` | apps/web/src/api/support.js | mapped | PROVEN |
| B2F-003 | `add_tenant_member` | apps/web/src/components/Admin/PlatformUserManagement.jsx, apps/web/src/components/Founder/TenantManagementPanel.jsx | mapped | PROVEN |
| B2F-004 | `admin_approve_event` | apps/web/src/components/Admin/ContentApproval.js, apps/web/src/utils/moderationApi.js | mapped | PROVEN |
| B2F-005 | `admin_assign_support_ticket` | apps/web/src/api/support.js | mapped | PROVEN |
| ... | *263 additional mapped RPCs* | | | |

### 3.2 Table / view references
| B2F ID | Object | Type | Callers | Schema Status | Claim |
|---|---|---|---|---|---|
| B2F-278 | `admin_analytics_audit_log` | TABLE | apps/web/src/api/news.js | mapped | PROVEN |
| B2F-279 | `admin_impersonation_sessions` | TABLE | apps/web/src/contexts/ViewAsRoleContext.jsx | mapped | PROVEN |
| B2F-280 | `alumni_directory_public` | VIEW | apps/web/src/components/Admin/SecurityCheck.jsx | mapped | PROVEN |
| B2F-281 | `companies` | TABLE | apps/web/src/components/Admin/DataVerificationDashboard.jsx, apps/web/src/components/Placement/GlobalSearch.jsx | mapped | PROVEN |
| B2F-282 | `connections` | TABLE | apps/web/src/components/Notifications/NotificationsPage.js, apps/web/src/hooks/useConnections.js... | mapped | PROVEN |
| B2F-283 | `contact_submissions` | TABLE | apps/web/src/pages/ContactUs.js | mapped | PROVEN |
| B2F-284 | `content_approvals` | TABLE | apps/web/src/components/Admin/ContentApproval.js | mapped | PROVEN |
| B2F-285 | `conversation_participants` | TABLE | apps/web/src/api/dm.js | mapped | PROVEN |
| B2F-286 | `conversations` | TABLE | apps/web/src/api/dm.js | mapped | PROVEN |
| B2F-287 | `directory_profiles_public` | VIEW | apps/web/src/services/directoryApi.js | mapped | PROVEN |
| B2F-288 | `email_templates` | TABLE | apps/web/src/api/emailTemplates.js | mapped | PROVEN |
| B2F-289 | `events` | TABLE | apps/web/src/components/Admin/AdminNarrativeCard.jsx, apps/web/src/components/Admin/ContentApproval.js... | mapped | PROVEN |
| B2F-290 | `job_applications` | TABLE | apps/web/src/components/Admin/DataVerificationDashboard.jsx | mapped | PROVEN |
| B2F-291 | `jobs` | TABLE | apps/web/src/components/Admin/AdminNarrativeCard.jsx, apps/web/src/components/Admin/ContentApproval.js... | mapped | PROVEN |
| B2F-292 | `mentors` | TABLE | apps/web/src/pages/AdminWorklistPage.jsx | mapped | PROVEN |
| B2F-293 | `news_comments` | TABLE | apps/web/src/pages/AdminNewsPage.jsx | mapped | PROVEN |
| B2F-294 | `notifications` | TABLE | apps/web/src/api/mentorshipApi.js, apps/web/src/components/shared/ConnectionCTA.jsx | mapped | PROVEN |
| B2F-295 | `package_features` | TABLE | apps/web/src/utils/supabase.js | mapped | PROVEN |
| B2F-296 | `placement_drives` | TABLE | apps/web/src/components/Placement/GlobalSearch.jsx | mapped | PROVEN |
| B2F-297 | `profiles` | TABLE | apps/web/src/components/Admin/AdminNarrativeCard.jsx, apps/web/src/hooks/useHealthCheck.js... | mapped | PROVEN |
| B2F-298 | `profiles_with_roles` | TABLE? | apps/web/src/components/Admin/AdminNarrativeCard.jsx, apps/web/src/components/Placement/GlobalSearch.jsx | MISSING | CONTRADICTED |
| B2F-299 | `security_events` | TABLE | apps/web/src/components/Auth/Login.js, apps/web/src/components/Profile/ChangeEmailForm.jsx... | mapped | PROVEN |
| B2F-300 | `tenant_entitlements` | TABLE | apps/web/src/components/Founder/TenantManagementPanel.jsx | mapped | PROVEN |
| B2F-301 | `tenant_memberships` | TABLE | apps/web/src/components/Founder/TenantManagementPanel.jsx | mapped | PROVEN |
| B2F-302 | `tenants` | TABLE | apps/web/src/components/Admin/PlatformUserManagement.jsx, apps/web/src/components/Founder/TenantManagementPanel.jsx | mapped | PROVEN |
| B2F-303 | `user_activity_logs` | TABLE | apps/web/src/utils/activityLogger.js | mapped | PROVEN |
| B2F-304 | `v_degree_department_groups` | VIEW | apps/web/src/hooks/useAcademicsCatalog.ts | mapped | PROVEN |
| B2F-305 | `v_degrees` | VIEW | apps/web/src/hooks/useAcademicsCatalog.ts | mapped | PROVEN |

### 3.3 Edge Function invocations
| B2F ID | Function | Callers | Source Exists | Claim |
|---|---|---|---|---|
| B2F-306 | `admin-narrative` | apps/web/src/components/Admin/AdminNarrativeCard.jsx | mapped | PROVEN |
| B2F-307 | `check-job-fit` | apps/web/src/components/Jobs/FitScoreCard.jsx | mapped | PROVEN |
| B2F-308 | `find-mentor-match` | apps/web/src/components/Mentorship/MentorMatchCard.jsx | mapped | PROVEN |
| B2F-309 | `founder-roleplay-swap` | apps/web/src/contexts/RoleplayContext.jsx | mapped | PROVEN |
| B2F-310 | `generate-profile` | apps/web/src/components/Auth/ProfileGenieStep.jsx | mapped | PROVEN |
| B2F-311 | `import-processor` | apps/web/src/components/Admin/CSVImportExport.js | mapped | PROVEN |
| B2F-312 | `send-event-broadcast` | apps/web/src/utils/emailService.js | mapped | PROVEN |
| B2F-313 | `send-job-notification` | apps/web/src/utils/emailService.js | mapped | PROVEN |
| B2F-314 | `send-mentorship-notification` | apps/web/src/utils/emailService.js | mapped | PROVEN |
| B2F-315 | `send-templated-email` | apps/web/src/api/emailTemplates.js, apps/web/src/utils/emailService.js | mapped | PROVEN |
| B2F-316 | `tone-rewrite` | apps/web/src/components/common/ToneAssistant.jsx | mapped | PROVEN |

### 3.4 Storage buckets referenced
| B2F ID | Bucket | Claim |
|---|---|---|
| B2F-402 | `avatars` | PROVEN |
| B2F-403 | `event-images` | PROVEN |
| B2F-404 | `group-avatars` | PROVEN |
| B2F-405 | `offer-letters` | PROVEN |

---
## 4. DB Health Check Results (local dev DB)
Run: `supabase/scripts/db_health_check.sql` against local `public` schema (2026-07-28).
| Check | Expected | Actual | Status |
|---|---|---|---|
| anon_executable_non_sd | 0 | 2 | FAIL |
| anon_executable_sd | 0 | 91 | FAIL |
| auth_rls_initplan | 0 | 4 | FAIL |
| can_access_feature_uses_canonical | 1 | 1 | PASS |
| can_assign_tenant_role_exists | 1 | 1 | PASS |
| can_manage_platform_role_exists | 1 | 1 | PASS |
| duplicate_index | 0 | 0 | PASS |
| feature_role_permissions_in_rls | 0 | 0 | PASS |
| for_all_missing_using | 0 | 0 | PASS |
| generic_membership_role_column | 0 | 0 | PASS |
| get_app_context_uses_entitlements | 1 | 0 | FAIL |
| is_admin_like_uses_canonical_perms | 1 | 0 | FAIL |
| legacy_profile_authz_columns | 0 | 0 | PASS |
| legacy_role_functions_exist | 0 | 0 | PASS |
| legacy_tables_exist | 0 | 0 | PASS |
| multiple_permissive | 54 | 8 | PASS |
| no_primary_key | 0 | 2 | FAIL |
| public_legacy_app_accessible | 0 | 2871 | FAIL |
| rls_enabled_no_policy | 0 | 0 | PASS |
| rls_with_legacy_role_read | 0 | 0 | PASS |
| security_definer_unsafe_search_path | 0 | 130 | FAIL |
| storage_policy_with_legacy_role_read | 0 | 0 | PASS |
| tenant_root_nullable_tenant_id | 0 | 1 | FAIL |
| unindexed_fk | 0 | 0 | PASS |

**Claim label:** PROVEN for local DB; production state may differ.

---
## 5. P0–P4 Risk Map
Full list in `b2f-traceability-phase1-risks.json`.

### P0
- **B2F-244** (dead_rpc): Frontend calls RPC 'some_rpc' with no backend definition in any SQL source
- **B2F-298** (missing_table): Frontend queries table 'profiles_with_roles' which is absent from all schema/migration sources
- **DBHC-anon_executable_non_sd** (db_health): db_health_check 'anon_executable_non_sd' FAIL: expected 0, actual 2
- **DBHC-anon_executable_sd** (db_health): db_health_check 'anon_executable_sd' FAIL: expected 0, actual 91
- **DBHC-auth_rls_initplan** (db_health): db_health_check 'auth_rls_initplan' FAIL: expected 0, actual 4
- **DBHC-public_legacy_app_accessible** (db_health): db_health_check 'public_legacy_app_accessible' FAIL: expected 0, actual 2871
- **DBHC-security_definer_unsafe_search_path** (db_health): db_health_check 'security_definer_unsafe_search_path' FAIL: expected 0, actual 130
- **DBHC-tenant_root_nullable_tenant_id** (db_health): db_health_check 'tenant_root_nullable_tenant_id' FAIL: expected 0, actual 1

### P1
- **B2F-018** (dead_rpc): Frontend calls RPC 'admin_hard_delete_user' with no backend definition in any SQL source
- **B2F-042** (dead_rpc): Frontend calls RPC 'approve_super_admin_change' with no backend definition in any SQL source
- **B2F-089** (dead_rpc): Frontend calls RPC 'export_table_data' with no backend definition in any SQL source
- **B2F-092** (dead_rpc): Frontend calls RPC 'get_admin_job_application' with no backend definition in any SQL source
- **B2F-144** (dead_rpc): Frontend calls RPC 'get_my_consent_preferences' with no backend definition in any SQL source
- **B2F-220** (dead_rpc): Frontend calls RPC 'request_connection_for_event' with no backend definition in any SQL source
- **B2F-237** (dead_rpc): Frontend calls RPC 'set_admin_job_application_status' with no backend definition in any SQL source
- **B2F-261** (dead_rpc): Frontend calls RPC 'update_my_consent_preference' with no backend definition in any SQL source
- **DBHC-get_app_context_uses_entitlements** (db_health): db_health_check 'get_app_context_uses_entitlements' FAIL: expected 1, actual 0
- **DBHC-is_admin_like_uses_canonical_perms** (db_health): db_health_check 'is_admin_like_uses_canonical_perms' FAIL: expected 1, actual 0
- **DBHC-no_primary_key** (db_health): db_health_check 'no_primary_key' FAIL: expected 0, actual 2

### P2
- **B2F-GAP-01** (trace_context): No W3C Trace Context (traceparent/tracestate) or OpenTelemetry instrumentation found in frontend source
- **B2F-306-AI** (ai_output_provenance): AI/LLM edge function 'admin-narrative' invoked by frontend with no provenance trace (model/prompt/version/timestamp) in caller code
- **B2F-307-AI** (ai_output_provenance): AI/LLM edge function 'check-job-fit' invoked by frontend with no provenance trace (model/prompt/version/timestamp) in caller code
- **B2F-308-AI** (ai_output_provenance): AI/LLM edge function 'find-mentor-match' invoked by frontend with no provenance trace (model/prompt/version/timestamp) in caller code
- **B2F-310-AI** (ai_output_provenance): AI/LLM edge function 'generate-profile' invoked by frontend with no provenance trace (model/prompt/version/timestamp) in caller code
- **B2F-316-AI** (ai_output_provenance): AI/LLM edge function 'tone-rewrite' invoked by frontend with no provenance trace (model/prompt/version/timestamp) in caller code
- **B2F-GAP-02** (contract_versioning): api_versions table exists in schema but no evidence of semantic version enforcement for RPC/edge contracts in frontend

### P3

### P4

---
## 6. Claim-Safety Labels
| Claim | Label | Evidence |
|---|---|---|
| Frontend calls 277 unique RPCs | PROVEN | AST/static scan of `apps/web/src` |
| 9 RPCs are orphan (no SQL definition) | PROVEN_ORPHAN | Cross-reference against all `supabase/**/*.sql` functions |
| `profiles_with_roles` is missing from schema | CONTRADICTED | Frontend calls it; no CREATE TABLE/VIEW in any SQL source |
| DB has 278 tables, 79 views, 1140 functions | PROVEN | Parsed all `supabase/**/*.sql` |
| DB health check fails 9 checks locally | PROVEN | Ran `supabase/scripts/db_health_check.sql` against local DB |
| No trace context / OpenTelemetry in frontend | PROVEN_ABSENCE | No `traceparent`/`@opentelemetry` matches in `apps/web/src` |
| No AI output provenance in frontend callers | PROVEN_ABSENCE | Edge function invocations lack model/prompt/version/timestamp logging |
| Contract versioning not enforced | ASSUMED | `api_versions` table exists but no versioned contract usage observed |

---
## 7. Rollback / Safety Notes
- No source files were edited.
- Generated artifacts are read-only evidence and can be regenerated.
- Local DB health results may differ from production; production verification requires running `db_health_check.sql` against project `sjksibkuxvduuuvakwqx`.
- `public_legacy_app_accessible` FAIL is expected from local Phase D cutover (`public_legacy` schema).

---
## 8. Handoff to Phase 3 (Static Trace Linkage)
1. Resolve P0/P1 contract drift (orphan RPCs, missing `profiles_with_roles`).
2. Build bidirectional link graph: route → API module → RPC/table/edge → SQL function/table.
3. Implement W3C Trace Context propagation and OpenTelemetry instrumentation.
4. Re-run `db_health_check.sql` after fixes; all gates must PASS before ship.
5. Add AI output provenance logging for edge functions used by frontend.

**End of Phase 1 handoff.**
