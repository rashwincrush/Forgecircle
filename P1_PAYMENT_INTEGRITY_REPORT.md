# P1_PAYMENT_INTEGRITY_REPORT.md

**Generated:** 2026-06-17
**Branch:** `fados-role-workflow-closure-2026-06-17`
**Scope:** P1-A — PlanUpgradePage Payment Integrity
**Status:** FIXED

---

## 1. Discovery

### 1.1 PlanUpgradePage.jsx (Before Fix)

```javascript
const handleUpgrade = async () => {
  setLoading(true);
  // Simulate payment flow
  await new Promise((r) => setTimeout(r, 1500));
  toast.success('Redirecting to payment...');
  setLoading(false);
};
```

**Finding:** The `handleUpgrade` function simulates a payment by waiting 1.5 seconds and showing a success toast. No actual payment processor (Stripe, Razorpay, etc.) is called. The user is led to believe a payment is being processed.

### 1.2 Payment Infrastructure Audit

| Check | Result |
|-------|--------|
| Stripe SDK in package.json | NOT FOUND |
| Razorpay SDK in package.json | NOT FOUND |
| Any payment provider SDK | NOT FOUND |
| Subscription/plan tables in DB | NOT FOUND |
| Plan upgrade RPC | NOT FOUND |
| Backend plan change endpoint | NOT FOUND |
| `payments.js` API | EXISTS — but only for event payment proof submission (manual/mock mode) |

**Verdict:** NO real payment processing infrastructure exists. The `feature/payment-foundation-manual-mock` branch comment in `payments.js` confirms this is intentionally mock-only.

### 1.3 Commercial Strategy Assessment

| Aspect | Finding |
|--------|---------|
| Self-serve payment | NOT IMPLEMENTED |
| Contact-sales/manual invoice | SUPPORTED via support ticket flow |
| Admin plan change | EXISTS — admin can change user role/plan via admin console |

The platform's current commercial strategy is **contact-sales/manual invoice** for plan upgrades, not self-serve payment.

### 1.4 Feature Gate Integrity

| Check | Result |
|-------|--------|
| Feature flags use `useFeatureFlag` hook | YES |
| Feature flags query `get_feature_flags` RPC | YES |
| Feature flags stored in DB | YES |
| User cannot self-enable paid features | VERIFIED — flags are server-side only |

---

## 2. Fix Applied

### 2.1 PlanUpgradePage.jsx — Removed Fake Payment Simulation

**Before:**
- Button label: "Upgrade to Alumni Plus"
- Click: 1.5s delay + "Redirecting to payment..." toast
- Implied: Payment would succeed and plan would upgrade

**After:**
- Clear notice: "Online payment is not yet available. Submit a request and our team will enable your plan."
- Button label: "Request Upgrade"
- Click: Creates a support ticket via `createSupportTicket` RPC with type `payment_issue`
- Shows ticket reference number on success
- Enterprise plan: "Contact Sales" link (unchanged, already safe)

### 2.2 Implementation Details

```javascript
const handleRequestUpgrade = async () => {
  const result = await createSupportTicket({
    ticket_type: 'payment_issue',
    subject: `Upgrade request: ${plan.name}`,
    description: `User ... requested upgrade to ${plan.name}. Reason: ...`,
    page: '/plan-upgrade',
    module: 'billing',
    severity: 'medium',
  });
  // Show confirmation with ticket reference
};
```

**Key safety features:**
- Requires authenticated user (`user?.id` check)
- Uses existing `create_support_ticket` SECURITY DEFINER RPC
- No frontend-only state mutation of plan status
- Admin must review and manually approve via support ticket workflow

---

## 3. Tests Added

| Test | File | Status |
|------|------|--------|
| Renders request form for Plus plan | `PlanUpgradePage.test.jsx` | PASS |
| Shows payment unavailable notice | `PlanUpgradePage.test.jsx` | PASS |
| Submitting creates support ticket | `PlanUpgradePage.test.jsx` | PASS |
| Shows ticket reference on success | `PlanUpgradePage.test.jsx` | PASS |
| Enterprise shows Contact Sales link | `PlanUpgradePage.test.jsx` | PASS |
| Unauthenticated user sees disabled button | `PlanUpgradePage.test.jsx` | PASS |
| No fake payment toast appears | `PlanUpgradePage.test.jsx` | PASS |

---

## 4. Verification

| Check | Result |
|-------|--------|
| Unit tests pass | 78 suites, 722 tests |
| Build passes | YES |
| Lint errors | 0 |
| No fake payment simulation in code | VERIFIED — `setTimeout` + fake toast removed |
| No user-facing claim of instant payment | VERIFIED — replaced with "request" language |
| Admin plan change path protected | VERIFIED — only admin/super_admin can change roles |

---

## 5. ClaimSafety Verdict

| Claim | Before | After |
|-------|--------|-------|
| "Users can upgrade their plan" | CONTRADICTED (fake payment) | SUSTAINED (request-based, admin approval) |
| "Payment processing works" | CONTRADICTED | REMOVED — no such claim |
| "Plan upgrades require admin review" | NOT CLAIMED | SUSTAINED |

**Verdict:** Payment integrity restored. Users cannot be misled into thinking payment succeeded.
