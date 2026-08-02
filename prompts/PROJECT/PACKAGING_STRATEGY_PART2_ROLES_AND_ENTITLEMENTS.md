# ForgeCircle Packaging Strategy — Part 2: Role Auto-Provisioning and Entitlement Gating

**Status:** Discovery + suggestion mode only. No implementation authorized.
**Mode:** Plan document for founder review and sign-off.
**Date:** 2026-07-29
**Project:** `PROJ-FORGECIRCLE`

---

## Companion Documents

- **Part 1:** `PACKAGING_STRATEGY_PART1_VERDICT_AND_CATALOG.md` — Verdict, discovery evidence, package catalog
- **Part 2 (this file):** Role auto-provisioning, entitlement gating, RLS implications
- **Part 3:** `PACKAGING_STRATEGY_PART3_ROADMAP_AND_ACCREDITATION.md` — Phased roadmap, accreditation module, rollback notes

---

## 1. The Missing Piece: `package_default_roles`

### 1.1 Why this table is the unlock

Your vision — "buy placements pack → get tenant owner + placement officer + sub-admins automatically" — requires a mapping from package → roles. That mapping does not exist today. Roles are assigned manually via `tenant_memberships`.

The web research calls this pattern `package_default_roles` (Microsoft Entra access packages) or `SBAC` (Subscription-Based Access Control). Every platform that auto-provisions roles on purchase has this table.

### 1.2 Proposed table design

```sql
CREATE TABLE package_default_roles (
  id uuid PRIMARY KEY DEFAULT gen_random_uuid(),
  package_id uuid NOT NULL REFERENCES packages(id) ON DELETE CASCADE,
  role_key text NOT NULL,  -- references role_catalog.role_key, NOT tenant_role_enum directly
  auto_assign_strategy text NOT NULL DEFAULT 'on_purchase_create_slot',
    -- on_purchase_create_slot: create the role slot (empty) so the tenant owner can assign people
    -- on_purchase_assign_to_owner: auto-assign this role to the institute_owner
    -- on_purchase_assign_to_all_admins: auto-assign to all existing admins
  is_required boolean DEFAULT true,  -- if true, role slot cannot be removed while package active
  sort_order integer DEFAULT 0,
  created_at timestamptz DEFAULT now(),
  updated_at timestamptz DEFAULT now(),
  UNIQUE (package_id, role_key)
);
```

**Key design decisions:**

1. **`role_key` references `role_catalog`**, not the enum directly. This lets you add new roles (like `iqac_coordinator`) without enum migration churn — you add them to `role_catalog` first, then reference them here.
2. **`auto_assign_strategy`** has three modes because not every role should be auto-assigned to a person. Most roles should just create an empty *slot* that the tenant owner fills. Only `institute_owner` and `tenant_admin` should auto-assign to a person.
3. **`is_required`** prevents the tenant owner from deleting a role slot that the package depends on (e.g. you can't remove `placement_officer` while the `placements` package is active).

### 1.3 Example seed for the `placements` package

```sql
INSERT INTO package_default_roles (package_id, role_key, auto_assign_strategy, is_required) VALUES
  ('<placements_package_id>', 'institute_owner', 'on_purchase_assign_to_owner', true),
  ('<placements_package_id>', 'tenant_admin', 'on_purchase_assign_to_owner', true),
  ('<placements_package_id>', 'placement_officer', 'on_purchase_create_slot', true),
  ('<placements_package_id>', 'staff', 'on_purchase_create_slot', false);
```

This means: when a college buys `placements`, the system auto-creates an empty `placement_officer` slot (the institute owner assigns someone to it) and an empty `staff` slot. The `institute_owner` and `tenant_admin` roles auto-assign to the purchaser.

### 1.4 Example seed for `engineering_bundle`

```sql
INSERT INTO package_default_roles (package_id, role_key, auto_assign_strategy, is_required) VALUES
  ('<engineering_bundle_id>', 'institute_owner', 'on_purchase_assign_to_owner', true),
  ('<engineering_bundle_id>', 'tenant_admin', 'on_purchase_assign_to_owner', true),
  ('<engineering_bundle_id>', 'admin', 'on_purchase_create_slot', true),
  ('<engineering_bundle_id>', 'placement_officer', 'on_purchase_create_slot', true),
  ('<engineering_bundle_id>', 'iqac_coordinator', 'on_purchase_create_slot', true),  -- NEW ROLE
  ('<engineering_bundle_id>', 'staff', 'on_purchase_create_slot', false),
  ('<engineering_bundle_id>', 'alumni', 'on_purchase_create_slot', false),
  ('<engineering_bundle_id>', 'student', 'on_purchase_create_slot', false),
  ('<engineering_bundle_id>', 'employer', 'on_purchase_create_slot', false),
  ('<engineering_bundle_id>', 'mentor', 'on_purchase_create_slot', false);
```

---

## 2. The Provisioning Function: `provision_tenant_package()`

### 2.1 What it does

When a tenant is granted a package (a `tenant_entitlements` row is inserted), this function:

1. Reads the package's `package_features` and inserts/updates `tenant_entitlements` feature grants
2. Reads the package's `package_default_roles` and creates role slots
3. For `on_purchase_assign_to_owner` strategy, assigns the role to the tenant's `institute_owner`
4. For `on_purchase_assign_to_all_admins`, assigns to all existing `tenant_admin` members
5. For `on_purchase_create_slot`, creates an empty role slot (a row in a new `tenant_role_slots` table, or a marker in `tenant_memberships` with `is_slot = true`)
6. Logs to `activity_events` for audit

### 2.2 Proposed function signature

```sql
CREATE OR REPLACE FUNCTION provision_tenant_package(
  p_tenant_id uuid,
  p_package_id uuid,
  p_assigned_by uuid DEFAULT NULL  -- NULL for system/auto-provisioning
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
  v_tenant_owner uuid;
  v_feature record;
  v_role record;
  v_existing_count integer;
BEGIN
  -- 1. Validate tenant and package exist
  -- 2. Insert tenant_entitlements for each package_feature
  -- 3. For each package_default_role:
  --    a. on_purchase_assign_to_owner → upsert tenant_memberships for owner
  --    b. on_purchase_assign_to_all_admins → upsert for all admins
  --    c. on_purchase_create_slot → create empty role slot
  -- 4. Log to activity_events
  -- 5. Return summary {features_granted, roles_provisioned, slots_created}
  RETURN v_result;
END;
$$;
```

### 2.3 The role slot concept

Today, `tenant_memberships` only stores actual user-to-role assignments. There is no concept of "this role exists in this tenant but nobody is assigned yet." You need this so the institute owner sees "Placement Officer (unassigned)" in their admin panel and can assign someone.

**Option A (recommended): Add `is_slot` column to `tenant_memberships`**

```sql
ALTER TABLE tenant_memberships ADD COLUMN is_slot boolean DEFAULT false;
ALTER TABLE tenant_memberships ADD COLUMN slot_created_by_package_id uuid REFERENCES packages(id);
ALTER TABLE tenant_memberships ADD COLUMN user_id uuid NULL;  -- nullable: NULL = empty slot
```

This reuses the existing table. A slot is just a `tenant_memberships` row with `is_slot = true` and `user_id = NULL`. When the owner assigns someone, you set `user_id` and `is_slot = false`.

**Option B: New `tenant_role_slots` table**

Separate table for slots. Cleaner but more tables. I recommend Option A for simplicity.

### 2.4 The deprovisioning function: `deprovision_tenant_package()`

**Critical for security** (OWASP A01, CWE-284). When a package is downgraded or cancelled:

```sql
CREATE OR REPLACE FUNCTION deprovision_tenant_package(
  p_tenant_id uuid,
  p_package_id uuid,
  p_reason text DEFAULT 'downgrade'
) RETURNS jsonb
LANGUAGE plpgsql
SECURITY DEFINER
SET search_path = public
AS $$
DECLARE
  v_result jsonb;
BEGIN
  -- 1. Find all tenant_entitlements granted via this package → mark inactive or delete
  -- 2. Find all role slots created by this package → remove (if is_required) or keep (if manually assigned)
  -- 3. Find all role assignments auto-assigned via this package → remove unless manually reassigned
  -- 4. Log to activity_events with reason
  -- 5. Return summary {features_revoked, roles_deprovisioned, assignments_removed}
  RETURN v_result;
END;
$$;
```

**Rules:**
- `is_required = true` slots are always removed on deprovisioning
- `is_required = false` slots that have a user assigned are kept (the tenant owner manually assigned someone)
- Auto-assigned roles (`on_purchase_assign_to_owner`) are removed unless the user has another active package granting the same role

### 2.5 Trigger wiring

```sql
-- Trigger on tenant_entitlements INSERT
CREATE TRIGGER trg_provision_tenant_package
  AFTER INSERT ON tenant_entitlements
  FOR EACH ROW
  WHEN (NEW.is_active = true AND NEW.is_addon = false)
  EXECUTE FUNCTION provision_tenant_package_trigger();

-- Trigger on tenant_entitlements UPDATE (status change to inactive/cancelled)
CREATE TRIGGER trg_deprovision_tenant_package
  AFTER UPDATE OF status ON tenant_entitlements
  FOR EACH ROW
  WHEN (OLD.status = 'active' AND NEW.status IN ('suspended', 'expired', 'cancelled'))
  EXECUTE FUNCTION deprovision_tenant_package_trigger();
```

---

## 3. Re-enabling Entitlement Gating in the Frontend

### 3.1 Current state

`apps/web/src/hooks/useFeatureFlag.js` resolves in this priority:
1. `can_access_feature()` RPC (checks global flag + entitlement + role permission)
2. Entitled features (tenant package entitlements)
3. Global feature flags
4. Feature dependencies (runtime `requires` field)

Tier gates were **removed** (set to empty object) on 2026-07-08. All features are available to all users.

### 3.2 What needs to change

The `can_access_feature()` RPC is correct and already does the right thing. The frontend just needs to **trust it again** instead of falling back to "all features available."

**Proposed change to `useFeatureFlag.js`:**

```javascript
// Current (broken): tier gates empty, all features available
const TIER_GATES = {};

// Proposed: remove tier gates entirely, rely on can_access_feature() RPC
// The RPC already checks: feature_catalog active + tenant_entitlements active + role_permissions
// No need for client-side tier gates at all
```

The frontend should:
1. Call `can_access_feature(feature_key)` for every feature manifest on app load
2. Cache the result per session
3. Show/hide nav items, routes, and UI components based on the RPC result
4. Show an "Upgrade to access [feature]" CTA when a feature is entitlement-blocked (not role-blocked)

### 3.3 The "blocked by entitlement" vs "blocked by role" distinction

This is important for UX:

| Block reason | UX response |
|---|---|
| Feature not in tenant's package | "Upgrade to [bundle name] to access [feature]" → link to pricing |
| Feature in package but user lacks role | "Contact your administrator for access" |
| Feature globally disabled (engineering flag) | Hide entirely (no CTA) |

The `can_access_feature()` RPC returns a boolean today. To distinguish these cases, either:
- **Option A**: Extend the RPC to return a JSON with `{allowed: bool, block_reason: 'entitlement'|'role'|'flag'}`
- **Option B**: Add a separate `get_feature_block_reason()` RPC
- **Option C**: Frontend checks entitlement list from `get_app_context()` first, then role permissions separately

I recommend Option A — extend `can_access_feature()` to return richer info. It's one RPC call instead of two.

### 3.4 Nav gating (sidebarNav.js)

Today, `apps/web/src/navigation/sidebarNav.js` gates by role flags (`adminOnly`, `superAdminOnly`, `placementOnly`, `employerOnly`, `employerHidden`). It does NOT gate by package/entitlement.

**Proposed addition:** each nav item gets an optional `featureKey` field:

```javascript
{
  id: 'placement-drives',
  label: 'Placement Drives',
  to: '/placement/drives',
  featureKey: 'placements_enabled',  // NEW — checked via can_access_feature
  roleGate: 'placementOnly',         // existing — checked via role
}
```

A nav item is shown only if BOTH the featureKey is entitled AND the roleGate passes.

---

## 4. RLS Policy Implications

### 4.1 Current RLS pattern

From the discovery, RLS policies use helper functions (`is_admin`, `app_is_admin_of`, `is_tenant_admin`, `current_tenant_id()`) rather than direct role column checks. This is good — it means role logic can change without updating every policy.

### 4.2 What does NOT need to change

RLS policies do NOT need to call `can_access_feature()` directly. The research is clear: RLS is the data-layer enforcement; entitlements are the product-layer enforcement. They are separate concerns:

- **RLS**: "Can this user read/write this row?" (tenant scoping + role check)
- **Entitlement**: "Is this feature turned on for this tenant?" (package check)

A user might have the `placement_officer` role (RLS allows them to read placement rows) but if the tenant doesn't have the `placements` package, the frontend hides the feature and the API returns 403. RLS doesn't need to know about packages.

### 4.3 What DOES need attention

- **API layer (Edge Functions)**: Must call `can_access_feature()` before serving any feature-gated endpoint. Today, the frontend calls it but the API may not. This is a gap — a savvy user could call the API directly even if the frontend hides the feature.
- **Storage policies**: File uploads (resumes, offer letters, event assets) should check entitlement. Today they check role only.

### 4.4 Proposed API middleware pattern

Every Edge Function that serves a feature-gated endpoint should start with:

```typescript
// Pseudocode for Edge Function entitlement guard
const hasAccess = await supabase.rpc('can_access_feature', {
  p_feature_key: 'placements_enabled',
  p_action: 'access',
}).single();

if (!hasAccess.data) {
  return new Response(JSON.stringify({ error: 'Feature not available in your plan' }), {
    status: 403,
    headers: { 'Content-Type': 'application/json' },
  });
}
```

This should be a shared middleware/helper, not copy-pasted into every function.

---

## 5. Entitlement Drift Detection (operational safety)

### 5.1 The risk

If billing (Stripe/Razorpay) and `tenant_entitlements` diverge — e.g. a customer cancelled in Stripe but the webhook failed and the entitlement stayed active — the customer gets free premium access. This is OWASP A01.

### 5.2 Proposed detection

A scheduled function (cron or Oracle VM per the no-GitHub-Actions rule) that runs daily:

```sql
-- Find active entitlements with no corresponding active billing record
SELECT te.tenant_id, te.package_id, te.status, te.current_period_end
FROM tenant_entitlements te
WHERE te.status = 'active'
  AND te.current_period_end < now()  -- expired but still marked active
  AND te.is_addon = false;
```

Flag these for review. Auto-suspend after a grace period.

### 5.3 Webhook reliability

The Stripe/Razorpay webhook handler must:
1. Handle `customer.subscription.created`, `updated`, `deleted`
2. Handle `cancel_at_period_end: true` in the `updated` event (Stripe sends `updated`, not `deleted`, when cancellation is scheduled)
3. Be idempotent (same event processed twice = same result)
4. Retry with backoff on failure
5. Log every webhook event to an audit table

---

## 6. Summary of changes proposed in Part 2

| Change | Type | Risk |
|---|---|---|
| Add `package_default_roles` table | New table | Low |
| Add `is_slot`, `slot_created_by_package_id`, nullable `user_id` to `tenant_memberships` | Schema change | Medium — needs backfill |
| Add `provision_tenant_package()` function | New function | Low |
| Add `deprovision_tenant_package()` function | New function | Low |
| Add triggers on `tenant_entitlements` | New triggers | Medium — test carefully |
| Remove tier gates from `useFeatureFlag.js`, rely on `can_access_feature()` | Frontend change | Low — RPC already correct |
| Add `featureKey` to nav items in `sidebarNav.js` | Frontend change | Low |
| Extend `can_access_feature()` to return block reason | RPC change | Medium — backward compat |
| Add entitlement guard to Edge Functions | API change | Low — additive |
| Add entitlement drift detection cron | Operational | Low |

---

*End of Part 2. See Part 3 for the phased roadmap, accreditation module design, and rollback notes.*
