# APP_AUDIT_02_FEATURE_GAP_ANALYSIS.md

**Generated:** 2026-06-07  
**Branch:** audit/existing-feature-db-gap-fixes-2025-06-07  
**Commit:** b6f2eb4  
**Auditor:** Devin (Automated)  

---

## EXECUTIVE SUMMARY

This analysis maps every major feature against three evidence sources: code existence, database support, and E2E test coverage. Gaps are classified by severity and fixability.

**Build Status:** PASSES (with warnings)  
**Smoke Test:** 67 passed, 1 failed, 6 skipped (3.0m)  
**Security Advisor:** Multiple WARN-level items (see Section 5)  
**Performance Advisor:** Multiple WARN-level items (see Section 5)  

---

## 1. FEATURE-BY-FEATURE STATUS

### 1.1 AUTHENTICATION & USER MANAGEMENT

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Registration | YES | YES | YES | **COMPLETE** | — |
| Login | YES | YES | YES | **COMPLETE** | — |
| Password Reset | YES | YES | Partial | **COMPLETE** | — |
| Email Verification | YES | YES | Partial | **COMPLETE** | — |
| Profile Completion | YES | YES | YES | **COMPLETE** | — |
| Role Selection | YES | YES | YES | **COMPLETE** | — |
| Admin Approval Workflow | YES | YES | YES | **COMPLETE** | 118 approval log rows confirm active use |
| User Blocking | YES | YES | Partial | **COMPLETE** | Migration `20260610_restore_user_block_with_auth.sql` |
| Security Questions | YES | YES | Partial | **COMPLETE** | `security_questions` + `security_question_attempts` |
| Admin Impersonation | YES | YES | Partial | **COMPLETE** | `admin_impersonation_sessions` table exists |
| OAuth (Google/LinkedIn) | Partial | YES | Partial | **PARTIAL** | Code references exist but `signInWithGoogle`/`signInWithLinkedIn` imported but unused in `EnhancedRegister.js` |

### 1.2 DIRECTORY

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Alumni Directory | YES | YES | YES | **COMPLETE** | — |
| Profile Cards | YES | YES | YES | **COMPLETE** | — |
| Profile Search | YES | YES | YES | **COMPLETE** | — |
| Profile Detail View | YES | YES | YES | **COMPLETE** | — |
| Contact Info | YES | YES | Partial | **COMPLETE** | — |
| Connection Request | YES | YES | YES | **COMPLETE** | — |

### 1.3 JOBS

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Job Listings | YES | YES | YES | **COMPLETE** | — |
| Job Posting | YES | YES | YES | **COMPLETE** | — |
| Job Details | YES | YES | YES | **COMPLETE** | — |
| Job Applications | YES | YES | YES | **COMPLETE** | — |
| Application Tracking | YES | YES | YES | **COMPLETE** | — |
| Job Alerts | YES | YES | Partial | **PARTIAL** | Email delivery blocked (no SMTP provider configured) |
| Offer Letters | YES | YES | Partial | **PARTIAL** | UI components exist but integration into application flow uncertain |
| Resume Upload | YES | YES | Partial | **COMPLETE** | — |
| Fit Score / AI | Partial | Partial | No | **CONFIGURATION_PENDING** | `groqService.js` disabled direct calls |

### 1.4 MENTORSHIP

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Mentor Registration | YES | YES | YES | **COMPLETE** | — |
| Mentorship Requests | YES | YES | YES | **COMPLETE** | — |
| Request Accept/Reject | YES | YES | YES | **COMPLETE** | — |
| Find Mentors | YES | YES | YES | **COMPLETE** | — |
| Video Session Scheduling | YES | YES | Partial | **COMPLETE** | Jitsi Meet integration confirmed |
| Calendar Integration | YES | Partial | Partial | **PARTIAL** | Google Calendar edge function exists; consent tracking table exists |
| Session History | Partial | Partial | No | **NOT_IMPLEMENTED** | `mentorship_sessions` table marked DEPRECATED |
| Progress Tracking | No | No | No | **NOT_IMPLEMENTED** | — |
| Goals Tracking | No | No | No | **NOT_IMPLEMENTED** | — |
| Session Notes | No | No | No | **NOT_IMPLEMENTED** | — |

### 1.5 EVENTS

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Event Listings | YES | YES | YES | **COMPLETE** | — |
| Event Creation | YES | YES | YES | **COMPLETE** | — |
| Event Edit | YES | YES | Partial | **COMPLETE** | — |
| RSVP | YES | YES | Partial | **COMPLETE** | — |
| Event Feedback | YES | YES | Partial | **COMPLETE** | — |
| Event Photos | YES | YES | Partial | **COMPLETE** | — |
| Event Reminders | Partial | YES | No | **CONFIGURATION_PENDING** | `send_event_reminders` edge function + pg_cron job exist; requires email provider |

### 1.6 GROUPS

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Group Listings | YES | YES | YES | **COMPLETE** | — |
| Group Creation | YES | YES | YES | **COMPLETE** | — |
| Group Join/Leave | YES | YES | YES | **COMPLETE** | — |
| Group Posts | YES | YES | YES | **COMPLETE** | — |
| Group Comments | YES | YES | YES | **COMPLETE** | — |
| Content Moderation Queue | Partial | YES | No | **PARTIAL** | `content_approvals` + `content_moderation` tables exist; UI for bulk review not implemented |
| Content Flagging | No | No | No | **NOT_IMPLEMENTED** | — |

### 1.7 MESSAGING

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| DM Threads | YES | YES | YES | **COMPLETE** | — |
| Send Messages | YES | YES | YES | **COMPLETE** | — |
| Message Attachments | YES | YES | Partial | **COMPLETE** | Bucket exists; RLS fixed in migration |
| Realtime Updates | YES | YES | Partial | **COMPLETE** | — |

### 1.8 ADMIN

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| User Management | YES | YES | YES | **COMPLETE** | — |
| Content Approval | YES | YES | Partial | **COMPLETE** | — |
| Email Template Management | YES | YES | Partial | **PARTIAL** | UI complete; RPCs exist; test coverage partial |
| Analytics Dashboard | YES | Partial | Partial | **PARTIAL** | UI shell exists; most metrics use mock data |
| CSV Import/Export | YES | YES | Partial | **COMPLETE** | — |
| Data Validation | YES | YES | Partial | **COMPLETE** | — |
| System Alerts | Partial | YES | No | **PARTIAL** | `system_alerts` table exists; UI unclear |

### 1.9 NOTIFICATIONS

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| In-App Notifications | YES | YES | YES | **COMPLETE** | — |
| Notification Preferences | YES | YES | Partial | **COMPLETE** | — |
| Email Notifications | Partial | YES | No | **CONFIGURATION_PENDING** | Templates + queue + edge functions exist; SMTP/Resend provider not configured |
| Weekly Digest | Partial | YES | No | **CONFIGURATION_PENDING** | Edge function exists; requires email provider |

### 1.10 AI FEATURES

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Job Post Suggestions | Partial | YES | No | **CONFIGURATION_PENDING** | `ai-job-post-assistant` edge function exists; Groq API key missing |
| Profile Generation | Partial | YES | No | **CONFIGURATION_PENDING** | `generate-profile` edge function exists; not wired to UI |
| Job Fit Scoring | Partial | YES | No | **CONFIGURATION_PENDING** | `check-job-fit` edge function exists; not verified |
| Analytics Narrative | Partial | Partial | No | **CONFIGURATION_PENDING** | Frontend service disabled direct calls |
| AI Usage Logging | YES | YES | No | **PARTIAL** | `ai_usage_logs` table exists; logging coverage unclear |

### 1.11 GDPR / COMPLIANCE

| Feature | Code Exists | DB/RLS | Tests | Status | Gap |
|---|---|---|---|---|---|
| Data Export Request | YES | YES | Partial | **COMPLETE** | — |
| Data Export Download | YES | YES | Partial | **COMPLETE** | — |
| Data Deletion | Partial | Partial | No | **NOT_IMPLEMENTED** | Deletion queue table exists; full workflow not implemented |

---

## 2. CONFIGURATION-PENDING FEATURES

These features are code-complete but blocked by missing external provider configuration:

| # | Feature | Blocker | Evidence | Estimated Effort to Unblock |
|---|---|---|---|---|
| CP-01 | Email Notifications | No SMTP/SendGrid/Resend provider configured | `configure-smtp` edge function exists; `smtp_settings` table exists | 2-4 hours |
| CP-02 | Job Alert Emails | Same as CP-01 | `20250429_pg_cron_job_alerts_and_digest.sql` | 1-2 hours (after CP-01) |
| CP-03 | Event Reminder Emails | Same as CP-01 | `send_event_reminders` edge function + `pg_cron` job | 1-2 hours (after CP-01) |
| CP-04 | AI Job Post Suggestions | No Groq API key in Supabase secrets | `ai-job-post-assistant` edge function exists | 2-3 hours |
| CP-05 | Profile Generation AI | Same as CP-04 | `generate-profile` edge function exists | 1-2 hours |
| CP-06 | Job Fit Scoring | Same as CP-04 | `check-job-fit` edge function exists | 1-2 hours |
| CP-07 | Weekly Digest | Same as CP-01 | `send-weekly-digest` edge function exists | 1-2 hours (after CP-01) |

---

## 3. NOTABLE GAPS REQUIRING CODE CHANGES

| # | Gap | Severity | Evidence | Fix Type |
|---|---|---|---|---|
| GAP-01 | **82 `catch (_)` swallowed errors** remain across frontend + edge functions | HIGH | `GAP_REGISTRY_20260605.md` | Code refactor — triage each catch block |
| GAP-02 | Analytics Dashboard uses mock data for most metrics | MEDIUM | `INCOMPLETE_FEATURES_REPORT_2026-06-06.md` | Backend RPC + frontend data integration |
| GAP-03 | Offer Letter UI not integrated into job application flow | MEDIUM | `AUDIT_01_EXISTING_FEATURE_INVENTORY.md` says "implementation uncertain" | Frontend routing + component integration |
| GAP-04 | Mentorship session history, progress, goals, notes not implemented | MEDIUM | `INCOMPLETE_FEATURES_REPORT_2026-06-06.md` | New tables + UI components |
| GAP-05 | Groups content flagging + bulk moderation not implemented | MEDIUM | `INCOMPLETE_FEATURES_REPORT_2026-06-06.md` | New tables + UI components |
| GAP-06 | Manual route construction remains in notifications, legacy components | MEDIUM | `GAP_REGISTRY_20260605.md` | Refactor to `canonicalRoutes.js` |
| GAP-07 | Lint/a11y warning debt — many unused vars, hook dependency warnings | MEDIUM | Build log (hundreds of warnings) | Incremental cleanup |
| GAP-08 | Full role journey QA (alumni/student/employer/admin/pending/blocked walkthrough) | MEDIUM | `GAP_REGISTRY_20260605.md` | E2E test execution + gap documentation |
| GAP-09 | OAuth sign-in imported but unused in registration | LOW | `EnhancedRegister.js` unused imports | Either implement or remove dead code |

---

## 4. SECURITY ADVISOR FINDINGS (MCP `get_advisors`)

**Status:** WARN-level items detected. Not critical but should be addressed.

### 4.1 SECURITY DEFINER Functions Callable by `anon`

Multiple `SECURITY DEFINER` RPC functions are executable by the anonymous role. This is a known pattern in the codebase — directory and group functions are intentionally public-read but use SECURITY DEFINER to bypass RLS for performance. The risk is that if any of these functions have write paths or leak data, they are exposed without authentication.

**Affected functions (sample from advisor output):**
- `get_directory_cards`
- `get_directory_profile`
- `get_directory_profiles` (multiple overloads)
- `get_directory_profiles_search`
- `get_directory_profiles_secure`
- `get_directory_role_counts`
- `get_group_details_secure`

**Assessment:** These are read-only directory browse functions. The SECURITY DEFINER is used to return public profile data without requiring login. This is intentional per `ADR_001_MESSAGING_ARCHITECTURE.md` and `AUDIT_06_RLS_PERMISSION_AUDIT.md`. **Risk: LOW** for read functions, but each should be verified to have no write side effects.

### 4.2 RLS `auth_rls_initplan` Performance Warnings

Multiple RLS policies re-evaluate `auth.uid()` or `current_setting()` per row instead of using `(select auth.uid())`. This causes suboptimal query performance at scale.

**Affected tables (sample):**
- `mentorship_plans`
- `smtp_settings`
- `profiles` (`profiles_select_connected_users`)
- `job_offer_responses`
- `mentor_calendar_auth`

**Assessment:** These are performance optimizations, not security gaps. The P3 audit already partially addressed this with `RLS_INITPLAN` migrations. **Risk: LOW** for security; **MEDIUM** for performance at scale.

---

## 5. BUILD & TEST EVIDENCE

| Check | Result | Notes |
|---|---|---|
| `npm run build` | **PASS** (exit 0) | 100+ warnings (unused vars, hook deps, a11y) but no errors |
| Smoke Test (74 tests) | **67 passed, 1 failed, 6 skipped** | 1 mobile failure: "Admin Settings" link resolved but hidden (viewport/mobile menu issue) |
| E2E Test Infrastructure | **89 test files** | Comprehensive coverage across auth, jobs, mentorship, events, groups, messaging, admin |
| CI/CD | **4 GitHub workflows** | E2E on PR/push, daily cron, smoke scheduled, performance |

---

## 6. GAP PRIORITY MATRIX

| Priority | Gap | Action Required |
|---|---|---|
| **P0 — Blocker** | Swallowed errors (GAP-01) | Triage all 82 `catch (_)` blocks; add telemetry or user-visible failure |
| **P1 — High** | Email provider configuration (CP-01–CP-07) | Configure SendGrid/Resend/SMTP in Supabase; verify edge functions |
| **P1 — High** | Offer Letter integration (GAP-03) | Wire `OfferLetterView` + `OfferLetterActions` into application tracking flow |
| **P2 — Medium** | Analytics real data (GAP-02) | Build RPCs for engagement, job success, mentorship metrics |
| **P2 — Medium** | Mentorship advanced features (GAP-04) | New tables + UI for session history, progress, goals |
| **P2 — Medium** | Groups moderation (GAP-05) | Content flagging system + moderation queue UI |
| **P2 — Medium** | Route construction refactor (GAP-06) | Migrate remaining manual URLs to `canonicalRoutes.js` |
| **P3 — Low** | Lint/a11y cleanup (GAP-07) | Incremental warning reduction |
| **P3 — Low** | OAuth cleanup (GAP-09) | Remove dead imports or implement OAuth flows |
