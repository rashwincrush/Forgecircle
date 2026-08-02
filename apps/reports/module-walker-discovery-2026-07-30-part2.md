### Operating Layers (10 Canonical Layers)

#### 10. CTO Architecture Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ❌ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 11. Customer Support Layer (EXISTS - 60% Complete)
**Entry Point:** `apps/web/src/components/support/` + `apps/web/src/api/support.js`

**Module Inventory:**
- **Support Widget:** SupportWidget component
- **Support Tickets:** Support ticket form, admin queue
- **Knowledge Base:** HelpCenter page (partial)

**12-Check Audit:**
- ✅ Exists: YES
- ⚠️ Complete: 60% (tickets exist, but knowledge base partial)
- ✅ Correct: YES
- ✅ Secure: YES
- ✅ Observable: YES
- ✅ Tested: YES
- ⚠️ Documented: NO
- ✅ Boundaried: YES
- ✅ Resilient: YES
- ✅ Performant: YES
- ⚠️ Compliant: N/A
- ⚠️ Maintainable: NO

#### 12. Finance Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None (payments API exists but billing not implemented)

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ⚠️ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 13. Legal/Compliance Layer (EXISTS - 70% Complete)
**Entry Point:** `apps/web/src/pages/PrivacyCenter.jsx` + GDPR/DPDP tables

**Module Inventory:**
- **Privacy Center:** Data subject requests (access, correction, deletion, portability, restriction, objection)
- **Consent Management:** Cookie consent, consent audit
- **Data Retention:** Retention policies (partial implementation)
- **Sub-processors:** Sub-processor registry (partial)

**12-Check Audit:**
- ✅ Exists: YES
- ⚠️ Complete: 70% (Privacy Center implemented, but retention enforcement partial)
- ✅ Correct: YES
- ✅ Secure: YES
- ✅ Observable: YES (audit logs)
- ✅ Tested: YES (E2E privacy tests)
- ⚠️ Documented: Partial (code comments, but no legal policy doc)
- ✅ Boundaried: YES
- ✅ Resilient: YES
- ✅ Performant: YES
- ✅ Compliant: YES (GDPR/DPDP tables)
- ⚠️ Maintainable: NO (retention enforcement not automated)

#### 14. Management Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ❌ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 15. Operations Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ❌ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 16. Product Layer (EXISTS - 80% Complete)
**Entry Point:** `apps/docs/feature-manifests/` + `apps/web/src/features/`

**Module Inventory:**
- **Feature Manifests:** 15 feature manifests (admin_console, alumni_giving, directory, events, groups, jobs, mentorship, messaging, news, notifications, outcome_evidence, placement, privacy_center, profile, support)
- **Feature Catalog:** Database feature_catalog table with 50+ features
- **Package Management:** Packages, package_features, tenant_entitlements tables

**12-Check Audit:**
- ✅ Exists: YES
- ⚠️ Complete: 80% (manifests exist, but package management UI partial)
- ✅ Correct: YES
- ✅ Secure: YES (super_admin only access)
- ✅ Observable: YES (feature flags, entitlements)
- ✅ Tested: YES (feature flag tests)
- ⚠️ Documented: YES (manifests documented)
- ✅ Boundaried: YES (can_access_feature RPC)
- ✅ Resilient: YES
- ✅ Performant: YES
- ⚠️ Compliant: N/A
- ⚠️ Maintainable: NO (package management UI partial)

#### 17. Professional Domain Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ❌ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 18. Sales/GTM Layer (MISSING - 0% Complete)
**Entry Point:** None

**Module Inventory:** None (PricingPage exists but not connected to billing)

**12-Check Audit:**
- ❌ Exists: NO
- ❌ Complete: NO
- ❌ Correct: N/A
- ❌ Secure: N/A
- ❌ Observable: N/A
- ❌ Tested: NO
- ❌ Documented: NO
- ❌ Boundaried: N/A
- ❌ Resilient: N/A
- ❌ Performant: N/A
- ❌ Compliant: N/A
- ❌ Maintainable: N/A

#### 19. Founder/CEO Layer (EXISTS - 30% Complete)
**Entry Point:** `apps/web/src/components/Founder/FounderCockpit.jsx`

**Module Inventory:**
- **Founder Cockpit:** Persona switcher, system dashboard, activity feed, email outbox
- **Roleplay Context:** Test persona management for QA

**12-Check Audit:**
- ✅ Exists: YES
- ⚠️ Complete: 30% (Founder Cockpit exists, but strategic planning tools missing)
- ✅ Correct: YES
- ✅ Secure: YES (super_admin only access)
- ✅ Observable: YES (activity feed)
- ✅ Tested: YES
- ⚠️ Documented: Partial (code comments, but no strategic docs)
- ✅ Boundaried: YES (super_admin gate)
- ✅ Resilient: YES
- ✅ Performant: YES
- ⚠️ Compliant: N/A
- ⚠️ Maintainable: NO (strategic planning tools missing)

---

## Phase 3: Dependency Mapping

### Frontend → Backend Dependencies
**Direct RPC Calls:** 76 files call `supabase.rpc()` directly
- `apps/web/src/utils/supabase.js` - Core Supabase client with 17 RPC wrappers
- `apps/web/src/api/jobs.js` - 19 RPC calls (get_jobs_public_v5, create_job_validated, etc.)
- `apps/web/src/api/admin.js` - 17 RPC calls (admin_update_profile_approval, admin_list_profiles_for_approval, etc.)
- `apps/web/src/api/groups.js` - 33 RPC calls (join_group_rpc, leave_group_rpc, etc.)
- `apps/web/src/api/mentorship.js` - 10 RPC calls
- `apps/web/src/api/dashboard.js` - 19 RPC calls (getDashboardSummaryForUser, etc.)

**Boundary Leak:** No centralized API layer - UI components call RPCs directly, bypassing consistent permission validation.

### Database → Application Dependencies
**RLS Policy Dependencies:** 773 RLS policies depend on:
- `auth.uid()` for user context
- `current_tenant_id()` for tenant isolation
- `is_tenant_admin()` for admin checks
- `can_access_feature()` for feature gates

**Boundary Leak:** Some RLS policies still use direct `auth.uid()` instead of wrapped calls (P16 incident pattern).

### Cross-Module Dependencies
**AuthContext Dependencies:**
- Depends on: `supabase.auth`, `get_app_context()`, `get_my_permissions()`
- Used by: All protected routes, dashboards, feature components

**TenantContext Dependencies:**
- Depends on: `current_tenant_id()`, `tenants` table
- Used by: V3DashboardShell, V3Sidebar, all tenant-aware UI

---
