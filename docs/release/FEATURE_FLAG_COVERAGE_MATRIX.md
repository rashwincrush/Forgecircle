# FEATURE FLAG COVERAGE MATRIX

**Date:** 2026-06-10  
**Branch:** `main`  
**HEAD Commit:** `db57db6`  
**Auditor:** Devin / FADOS V4 Council  
**Mode:** Evidence-Based Discovery  

---

## 1. Executive Summary

The `feature_flags` table exists with a `get_feature_flags()` RPC. However, **only 6 of ~25 required flags are implemented**. The missing flags cover entire modules (Jobs, Events, Groups, Mentorship, Messaging, etc.) and must be added before the product can safely gate features for different environments or customer tiers.

**Verdict: INCOMPLETE. ~24% feature flag coverage. P0 gap.**

---

## 2. Existing Feature Flags (6 total)

| # | Flag Name | Default | Migration | Frontend Enforces | Backend Enforces | Route/Nav Enforces | Role/RBAC Enforces | Test Evidence | Manual UAT | Status |
|---|-----------|---------|-----------|-------------------|------------------|--------------------|--------------------|---------------|------------|--------|
| 1 | `event_payments_enabled` | `false` | `20260609_05_payment_defaults.sql` | ✅ CreateEvent.js, EditEvent.js, EventDetail.js | ✅ RPC exception | ❌ No | ❌ No | ✅ Payment tests exist | ✅ Verified | **COMPLETE** |
| 2 | `group_campaigns_enabled` | `false` | `20260609_05_payment_defaults.sql` | ✅ GroupCampaignsTab.jsx, CampaignDetail.jsx | ✅ RPC exception | ❌ No | ❌ No | ✅ Campaign tests exist | ✅ Verified | **COMPLETE** |
| 3 | `mock_payments_enabled` | `false` | `20260609_05_payment_defaults.sql` | ✅ EventDetail.js mock button | ✅ `is_mock_payment_allowed()` | ❌ No | ❌ No | ✅ Verified | ✅ Verified | **COMPLETE** |
| 4 | `provider_payments_enabled` | `false` | `20260609_05_payment_defaults.sql` | ❌ No references | ❌ No RPC checks | ❌ No | ❌ No | ❌ N/A | ❌ N/A | **RESERVED** |
| 5 | `foreign_donations_enabled` | `false` | `20260609_05_payment_defaults.sql` | ❌ No references | ❌ No RPC checks | ❌ No | ❌ No | ❌ N/A | ❌ N/A | **RESERVED** |
| 6 | `tax_benefit_enabled` | `false` | `20260609_05_payment_defaults.sql` | ❌ No references | ❌ No RPC checks | ❌ No | ❌ No | ❌ N/A | ❌ N/A | **RESERVED** |

---

## 3. Missing Required Feature Flags (19+ flags)

| # | Flag Name | Parent Module | Current Implementation Status | Existing Flag | Required Flag | Backend Enforced | Frontend Enforced | Route/Nav Enforced | Role/RBAC Enforced | Test Evidence | Manual UAT | Gap/Fix Required |
|---|-----------|---------------|-------------------------------|---------------|---------------|------------------|-------------------|--------------------|--------------------|---------------|------------|------------------|
| 1 | `auth_enabled` | Auth | Complete (always on) | ❌ None | `auth_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (routes always protected) | ⚠️ 3 unit tests | ⚠️ Partial | Add flag + enforce |
| 2 | `directory_enabled` | Directory | Complete | ❌ None | `directory_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce in Nav/App |
| 3 | `profiles_enabled` | Profile | Complete | ❌ None | `profiles_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 4 | `jobs_enabled` | Jobs | Complete | ❌ None | `jobs_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ⚠️ 1 skipped test | ⚠️ Partial | **P0: Add flag + enforce in Nav/App/RLS** |
| 5 | `alumni_job_leads_enabled` | Jobs | Complete | ❌ None | `alumni_job_leads_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (role-based) | ❌ None | ✅ Verified | **P0: Add flag + enforce** |
| 6 | `employer_jobs_enabled` | Jobs | Complete | ❌ None | `employer_jobs_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (role-based) | ❌ None | ✅ Verified | **P0: Add flag + enforce** |
| 7 | `job_applications_enabled` | Jobs | Complete | ❌ None | `job_applications_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | Add flag + enforce |
| 8 | `job_alerts_enabled` | Jobs | Complete | ❌ None | `job_alerts_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 9 | `events_enabled` | Events | Complete | ❌ None | `events_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | **P0: Add flag + enforce in Nav/App** |
| 10 | `event_rsvps_enabled` | Events | Complete | ❌ None | `event_rsvps_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | Add flag + enforce |
| 11 | `groups_enabled` | Groups | Complete | ❌ None | `groups_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | **P0: Add flag + enforce in Nav/App** |
| 12 | `group_posts_enabled` | Groups | Complete | ❌ None | `group_posts_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 13 | `mentorship_enabled` | Mentorship | Complete | ❌ None | `mentorship_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 14 | `messaging_enabled` | Messaging | Complete | ❌ None | `messaging_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | Add flag + enforce |
| 15 | `notifications_enabled` | Notifications | Complete | ❌ None | `notifications_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ✅ Verified | Add flag + enforce |
| 16 | `admin_console_enabled` | Admin | Complete | ❌ None | `admin_console_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (role-based) | ❌ None | ✅ Verified | Add flag + enforce |
| 17 | `analytics_enabled` | Admin | Complete | ❌ None | `analytics_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (role-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 18 | `ai_features_enabled` | AI | Complete (1 feature only) | ❌ None | `ai_features_enabled` | ❌ No | ❌ No | ❌ No | ✅ Yes (permission-based) | ❌ None | ⚠️ Partial | Add flag + enforce |
| 19 | `profile_genie_enabled` | AI/Profile | Complete | ❌ None | `profile_genie_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ None | ❌ None | Add flag + enforce |
| 20 | `career_fit_enabled` | AI/Jobs | Not built | ❌ None | `career_fit_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ None | ❌ None | Add flag + enforce |
| 21 | `mentor_match_ai_enabled` | AI/Mentorship | Not built | ❌ None | `mentor_match_ai_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ None | ❌ None | Add flag + enforce |
| 22 | `smart_digest_enabled` | AI/Notifications | Not built | ❌ None | `smart_digest_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ None | ❌ None | Add flag + enforce |
| 23 | `payments_mock_mode_enabled` | Payments | Exists as `mock_payments_enabled` | ✅ Exists | `payments_mock_mode_enabled` | ✅ Yes | ✅ Yes | ❌ No | ❌ No | ✅ Yes | ✅ Verified | **Rename or alias required** |
| 24 | `payment_provider_enabled` | Payments | Exists as `provider_payments_enabled` | ✅ Exists | `payment_provider_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ N/A | ❌ N/A | **Rename or alias required** |
| 25 | `placement_module_enabled` | Placement | Not built | ❌ None | `placement_module_enabled` | ❌ No | ❌ No | ❌ No | ❌ No | ❌ None | ❌ None | Add flag (must remain `false`) |

---

## 4. Feature Flag Enforcement Locations (Current)

### 4.1 Frontend Enforcement

| Location | Flag Checked | Pattern | Evidence |
|----------|-------------|---------|----------|
| `frontend/src/components/Events/CreateEvent.js` | `event_payments_enabled` | Conditional rendering of payment mode selector | Line 756 |
| `frontend/src/components/Events/EditEvent.js` | `event_payments_enabled` | Conditional rendering of payment mode selector | Line 566 |
| `frontend/src/components/Events/EventDetail.js` | `mock_payments_enabled` | Conditional rendering of mock payment button | Line 1013 |
| `frontend/src/components/Groups/GroupCampaignsTab.jsx` | `group_campaigns_enabled` | Early return with lock icon if disabled | Line 41 |
| `frontend/src/components/Campaigns/CampaignDetail.jsx` | `group_campaigns_enabled` | Early return with lock icon if disabled | Line 121 |

**Total frontend enforcement points: 5**

### 4.2 Backend Enforcement

| RPC/Function | Flag Checked | Pattern | Evidence |
|--------------|-------------|---------|----------|
| `get_event_payment_info()` | `event_payments_enabled` | `IF NOT EXISTS ... RAISE EXCEPTION` | Migration 04, line 29 |
| `submit_event_payment()` | `event_payments_enabled` | `IF NOT EXISTS ... RAISE EXCEPTION` | Migration 04, line 64 |
| `submit_campaign_contribution()` | `group_campaigns_enabled` | `IF NOT EXISTS ... RAISE EXCEPTION` | Migration 04, line 293 |
| `is_mock_payment_allowed()` | `mock_payments_enabled` | Checks `app.environment` setting | Migration 07, line 72 |

**Total backend enforcement points: 4**

### 4.3 Route/Navigation Enforcement

| Location | Flag Checked | Evidence |
|----------|-------------|----------|
| `App.js` | ❌ None | Routes gated by `ProtectedRoute` only |
| `Navigation.js` | ❌ None | Items gated by `hasPermission()` only |
| `ProtectedRoute.js` | ❌ None | Checks permissions/roles only |

**Total route/nav enforcement points: 0**

---

## 5. Required Current Values (Manual-Test Environment)

| Flag | Required Value | Current Default | Action Needed |
|------|---------------|-----------------|---------------|
| `placement_module_enabled` | `false` | **MISSING** | Add to DB with `false` |
| `jobs_enabled` | `true` | **MISSING** | Add to DB with `true` |
| `alumni_job_leads_enabled` | `true` | **MISSING** | Add to DB with `true` |
| `employer_jobs_enabled` | `true` | **MISSING** | Add to DB with `true` |
| `events_enabled` | `true` | **MISSING** | Add to DB with `true` |
| `groups_enabled` | `true` | **MISSING** | Add to DB with `true` |
| `event_payments_enabled` | `true` (local/staging only) | `false` | Toggle in test env |
| `group_campaigns_enabled` | `true` (local/staging only) | `false` | Toggle in test env |
| `payments_mock_mode_enabled` | `true` (local/staging only) | **MISSING** (exists as `mock_payments_enabled`) | Add alias or rename |
| `payment_provider_enabled` | `false` | `false` (as `provider_payments_enabled`) | Add alias or rename |
| `foreign_donations_enabled` | `false` | `false` | OK |
| `tax_benefit_enabled` | `false` | `false` | OK |

---

## 6. Implementation Plan for Missing Flags

### Phase 1: Database (Migration)

```sql
-- Add to a new migration: 20260610_add_module_feature_flags.sql

INSERT INTO public.feature_flags (key, enabled) VALUES
  ('auth_enabled', true),
  ('directory_enabled', true),
  ('profiles_enabled', true),
  ('jobs_enabled', true),
  ('alumni_job_leads_enabled', true),
  ('employer_jobs_enabled', true),
  ('job_applications_enabled', true),
  ('job_alerts_enabled', true),
  ('events_enabled', true),
  ('event_rsvps_enabled', true),
  ('groups_enabled', true),
  ('group_posts_enabled', true),
  ('mentorship_enabled', true),
  ('messaging_enabled', true),
  ('notifications_enabled', true),
  ('admin_console_enabled', true),
  ('analytics_enabled', true),
  ('ai_features_enabled', true),
  ('profile_genie_enabled', true),
  ('career_fit_enabled', false),
  ('mentor_match_ai_enabled', false),
  ('smart_digest_enabled', false),
  ('payments_mock_mode_enabled', false),
  ('payment_provider_enabled', false),
  ('placement_module_enabled', false)
ON CONFLICT (key) DO NOTHING;
```

### Phase 2: Frontend — Navigation (`Navigation.js`)

Add feature flag filtering to `getMenuItems()`:

```javascript
const { data: featureFlags } = useFeatureFlags();

return allMenuItems.filter(item => {
  if (role === 'employer' && (item.path === '/directory' || item.path === '/groups')) return false;
  
  // Feature flag gating
  if (item.path === '/jobs' && !featureFlags?.jobs_enabled) return false;
  if (item.path === '/events' && !featureFlags?.events_enabled) return false;
  if (item.path === '/groups' && !featureFlags?.groups_enabled) return false;
  if (item.path === '/mentorship' && !featureFlags?.mentorship_enabled) return false;
  if (item.path === '/messages' && !featureFlags?.messaging_enabled) return false;
  if (item.path === '/news' && !featureFlags?.news_enabled) return false;
  
  return hasPermission(item.permission);
});
```

### Phase 3: Frontend — Routes (`App.js`)

Wrap module route groups with `FeatureGate` or conditional rendering:

```jsx
{featureFlags?.jobs_enabled && (
  <Route path="/jobs" element={...} />
  ...
)}
{featureFlags?.events_enabled && (
  <Route path="/events/*" element={...} />
  ...
)}
```

### Phase 4: Backend — RLS / RPC (Optional but Recommended)

For high-security modules, add flag checks to critical RLS policies or RPCs:

```sql
-- Example: jobs table RLS
CREATE POLICY "jobs_enabled_check" ON public.jobs
  FOR SELECT TO authenticated
  USING (
    (SELECT enabled FROM public.feature_flags WHERE key = 'jobs_enabled') = true
    AND ...
  );
```

**Note:** RLS policy performance impact must be tested before applying to all tables. Recommended approach: gate at application layer (frontend + RPC) for now.

---

## 7. Flag Ownership Matrix

| Flag | Owner Module | Who Can Toggle | Where Toggled | Impact Scope |
|------|-------------|---------------|---------------|--------------|
| `event_payments_enabled` | Events | Super Admin | DB direct / Admin Settings | Events module only |
| `group_campaigns_enabled` | Groups | Super Admin | DB direct / Admin Settings | Groups module only |
| `mock_payments_enabled` | Payments | Super Admin | DB direct / Admin Settings | Mock payment button only |
| `jobs_enabled` | Jobs | Super Admin | DB direct / Admin Settings | Jobs module (all sub-features) |
| `alumni_job_leads_enabled` | Jobs | Super Admin | DB direct / Admin Settings | Alumni job posting only |
| `employer_jobs_enabled` | Jobs | Super Admin | DB direct / Admin Settings | Employer job posting only |
| `events_enabled` | Events | Super Admin | DB direct / Admin Settings | Events module (all sub-features) |
| `groups_enabled` | Groups | Super Admin | DB direct / Admin Settings | Groups module (all sub-features) |
| `mentorship_enabled` | Mentorship | Super Admin | DB direct / Admin Settings | Mentorship module |
| `messaging_enabled` | Messaging | Super Admin | DB direct / Admin Settings | Messaging module |
| `placement_module_enabled` | Placement | Super Admin | DB direct / Admin Settings | Future Placement module |

---

## 8. Risk Assessment

| Risk | Severity | Likelihood | Impact | Mitigation |
|------|----------|------------|--------|------------|
| Module cannot be disabled without code change | **HIGH** | Certain | Customer cannot disable features | Add missing flags immediately |
| Feature flag bypass via direct API call | **MEDIUM** | Possible | User accesses disabled module | Add backend RPC checks for critical modules |
| Inconsistent flag naming (`mock_payments_enabled` vs `payments_mock_mode_enabled`) | **LOW** | Certain | Confusion in documentation and scripts | Add alias or standardize naming |
| No route-level enforcement | **MEDIUM** | Certain | User gets 404/empty page instead of clear "disabled" message | Add route-level FeatureGate wrappers |

---

## 9. Evidence Sources

| Source | File Path | Relevance |
|--------|-----------|-----------|
| Feature flags table definition | `schema.sql` (line 32058) | Table structure |
| Feature flags defaults | `supabase/migrations/20260609_05_payment_defaults.sql` | 6 existing flags |
| Feature flags RPC | `supabase/migrations/20260609_06_payment_feature_flags_rpc.sql` | `get_feature_flags()` |
| Frontend hook | `frontend/src/hooks/usePayments.js` (lines 121-135) | `useFeatureFlags()` |
| Frontend gate components | `frontend/src/components/FeatureGate.jsx` | Generic gate component |
| Navigation | `frontend/src/components/Layout/Navigation.js` | No flag filtering |
| Routes | `frontend/src/App.js` | No flag routing |
| Database types | `frontend/database.types.ts` (lines 8590-8630) | `email_preferences` columns (NOT feature flags) |

---

*Generated by FADOS V4 Council | Evidence Before Confidence*
