# ALUMNI GIVING MODULE — COMPLETE TIERS, FEATURE FLAGS & ROLES RESEARCH

**Audit Date:** 2026-06-15
**Scope:** Alumni Giving Hub module ONLY
**Method:** FADOS V4 Discovery Mode + Forensic code analysis + Schema verification
**Council:** @SaaSArchitect + @DatabaseRLS + @SecurityAudit + @DebugDeep + @ClaimSafety

---

## EXECUTIVE SUMMARY

| Dimension | Finding |
|-----------|---------|
| **Tiers** | UI-only — zero backend enforcement. |
| **Feature Flags** | 3 flags: `alumni_giving_enabled` (module gate), `alumni_giving_mock_mode_enabled` (test mode), `group_campaigns_enabled` (group fundraising bridge). |
| **Site Roles** | **Restricted to alumni, admin, super_admin** only. Students and employers are excluded. |
| **Sub-modules** | 3 major sub-modules with 15+ features. |
| **Payment** | Manual/mock contributions only. No real payment provider integration. Admin verification queue. |
| **Group Bridge** | Campaigns can be linked to Groups via `group_campaigns_enabled` flag. |

---

## 1. TIERS & PRICING (UI-ONLY)

Same finding as all modules. No backend tier enforcement.

---

## 2. FEATURE FLAGS

| Flag Name | Default | Gated Element | Evidence |
|-----------|---------|---------------|----------|
| `alumni_giving_enabled` | `false` | Entire `/alumni-giving/*` route + nav | `App.js:452`, `Navigation.js:51`, RPC gates |
| `alumni_giving_mock_mode_enabled` | `false` | Mock contribution mode | `20260612_alumni_giving_hub_rpc.sql` |
| `group_campaigns_enabled` | `false` | Group campaign creation | `GroupCampaignsTab.jsx:30`, RPC gates |

---

## 3. ROLES & PERMISSIONS

### 3.1 Site Role Access

| Role | Browse Items? | Contribute? | View My Contributions? | Admin Queue? |
|------|--------------|------------|---------------------|-------------|
| `student` | **NO** | **NO** | **NO** | No |
| `alumni` | Yes | Yes | Yes | No |
| `employer` | **NO** | **NO** | **NO** | No |
| `admin` | Yes | Yes | Yes | Yes |
| `super_admin` | Yes | Yes | Yes | Yes |

### 3.2 Navigation Filter

```javascript
// Navigation.js:68
if (item.path === '/alumni-giving' && !['alumni', 'admin', 'super_admin'].includes(role)) return false;
```

### 3.3 Route Guards

```javascript
// App.js:455
<Route path="/alumni-giving" element={
  <ProtectedRoute allowRoles={['alumni', 'admin', 'super_admin']} requiredPermission="access:profile_settings">
    <AlumniGivingPage />
  </ProtectedRoute>
} />
```

### 3.4 RPC Feature Flag Gates

Multiple RPCs check `alumni_giving_enabled` before proceeding:
```sql
IF NOT EXISTS (
  SELECT 1 FROM public.feature_flags WHERE key = 'alumni_giving_enabled' AND enabled = true
) THEN
  RAISE EXCEPTION 'Alumni Giving is not enabled';
END IF;
```

**Source:** `supabase/migrations/20260612_alumni_giving_hub_rpc.sql`, `20260614_alumni_giving_batch1_data_integrity_security_fix.sql`

---

## 4. MODULE -> SUB-MODULE -> FEATURE TREE

```
MODULE: Alumni Giving Hub
|
|- SUB-MODULE 1: Giving Discovery
|  |- FEATURE 1.1: Browse Items
|  |  |- SUB: List active giving items
|  |  |- SUB: Item cards (title, description, goal, progress)
|  |  |- SUB: Filter by category/status
|  |- FEATURE 1.2: Item Detail
|     |- SUB: Full description
|     |- SUB: Progress tracker
|     |- SUB: Contribution form
|     |- SUB: Anonymous contribution option
|     |- SUB: Mock payment mode (if enabled)
|
|- SUB-MODULE 2: Contributor Experience
|  |- FEATURE 2.1: Make Contribution
|  |  |- SUB: Amount selection
|  |  |- SUB: Anonymous toggle
|  |  |- SUB: Mock mode (skip real payment)
|  |- FEATURE 2.2: My Contributions
|     |- SUB: Contribution history
|     |- SUB: Status per contribution
|     |- SUB: Receipt/download
|
|- SUB-MODULE 3: Admin Oversight
|  |- FEATURE 3.1: Contribution Verification Queue
|  |  |- SUB: Pending contributions list
|  |  |- SUB: Verify contribution
|  |  |- SUB: Confirm contribution
|  |- FEATURE 3.2: Giving Analytics
|  |  |- SUB: Total contributions
|  |  |- SUB: Per-item stats
|  |  |- SUB: Contributor leaderboard
|  |- FEATURE 3.3: Item Management
|     |- SUB: Create giving item
|     |- SUB: Edit item
|     |- SUB: Activate/deactivate
```

---

## 5. DATABASE TABLES

| Table | Purpose | Notes |
|-------|---------|-------|
| `alumni_giving_items` | Giving campaigns/items | Core table |
| `alumni_giving_contributions` | Individual contributions | Linked to items |
| `campaigns` | Group fundraising campaigns | Bridge to Groups module |
| `campaign_contributions` | Group campaign contributions | Separate from giving hub |
| `event_payment_records` | Event payment overlap | Shared with Events module |

---

## 6. PAYMENT FLOW

```
User views giving item
  -> Clicks "Contribute"
    -> If alumni_giving_mock_mode_enabled:
      -> Mock contribution (no real payment)
      -> Status: confirmed immediately
    -> Else:
      -> Manual payment (offline/UPI/bank transfer)
      -> Submit contribution details
      -> Status: pending_admin_verification
      -> Admin reviews in verification queue
      -> Admin confirms
      -> Status: confirmed
```

---

## 7. GROUP CAMPAIGNS BRIDGE

When `group_campaigns_enabled` AND `alumni_giving_enabled` are both true:
- Groups can create fundraising campaigns
- Campaigns appear in the group's Campaigns tab
- Campaign contributions are tracked separately from Alumni Giving Hub contributions
- Admin approval queue covers both

**Source:** `frontend/src/components/Groups/GroupCampaignsTab.jsx:30-33`

---

## 8. CLAIMSAFETY CHECKPOINT

```
Status:         proven (restricted to alumni/admin/super_admin)
                proven (no real payment provider, manual/mock only)
                proven (RPC feature flag gates exist)
                proven (group campaigns bridge requires BOTH flags)
                unknown (full list of contribution status values)
                unknown (whether admin queue handles high volume)

Allowed claim:  Alumni Giving is a restricted module for alumni-only contributions
                with manual payment verification and optional mock mode.

Forbidden claim: The module is open to all users.
                There is automated online payment processing.
                Students or employers can contribute.

Next action:    1. Integrate real payment provider
                2. Document full contribution status lifecycle
                3. Add load testing for admin verification queue
```

---

## 9. KEY SOURCE FILES

- `frontend/src/App.js:452-463` — Route definitions
- `frontend/src/pages/AlumniGivingPage.js` — Browse items
- `frontend/src/pages/AlumniGivingItemDetailPage.js` — Item detail
- `frontend/src/pages/MyContributionsPage.js` — Contributor history
- `frontend/src/pages/AdminAlumniGivingPage.js` — Admin queue
- `frontend/src/components/Groups/GroupCampaignsTab.jsx` — Group bridge
- `supabase/migrations/20260612_alumni_giving_hub_rpc.sql` — RPCs + flags
- `supabase/migrations/20260614_alumni_giving_batch1_data_integrity_security_fix.sql` — Security fixes
