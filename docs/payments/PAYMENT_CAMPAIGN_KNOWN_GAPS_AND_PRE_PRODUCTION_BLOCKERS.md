# Payment + Campaign Known Gaps and Pre-Production Blockers

## Metadata
- **Branch:** `feature/campaign-security-compliance-gate`
- **Date:** 2026-06-09
- **Scope:** Provider-free Event Payments (Phase 1-2C) + Group Campaigns (Phase 3A-3C)
- **Status:** All phases complete with PASS verdicts

---

## 1. Self-Verify Audit Rollback (P0 Blocker)

**Issue:** `verify_event_payment`, `verify_campaign_contribution`, and `confirm_campaign_contribution` use `RAISE EXCEPTION` to block self-verification. Because this occurs inside the same transaction as the audit `INSERT` into `activity_events`, PostgreSQL rolls back the audit row. The blocked attempt is therefore not persisted.

**Impact:** Security team cannot detect or audit self-verification attempts.

**Mitigation for Demo:** Documented and accepted for current scope. Frontend does not expose self-verify controls.

**Pre-Production Fix Required:**
- Option A: Move audit `INSERT` before the self-verify check and use a separate transaction or autonomous transaction.
- Option B: Use `RAISE WARNING` instead of `RAISE EXCEPTION`, then return the row unchanged.
- Option C: Add a dedicated `security_audit_log` table with autonomous inserts.

**Owner:** @SupabaseRLSArchitect + @PaymentSecurityArchitect

---

## 2. Rate-Limit Cleanup Scheduling (P1 Blocker)

**Issue:** `payment_rate_limits` table stores per-user rate-limit entries with no automatic TTL cleanup. The `cleanup_payment_rate_limits()` RPC exists but must be called manually or via an external scheduler.

**Impact:** Table grows indefinitely. No production automation.

**Mitigation for Demo:** Table is small during demo. Manual cleanup acceptable.

**Pre-Production Fix Required:**
- Schedule `cleanup_payment_rate_limits()` via `pg_cron`, `pg_timetable`, or an external cron job.
- Alternatively, add a `pg_cron` extension job in a migration:
  ```sql
  SELECT cron.schedule('cleanup-payment-rate-limits', '0 0 * * *', 'SELECT public.cleanup_payment_rate_limits()');
  ```

**Owner:** @DatabaseRLS

---

## 3. Proof Upload Not Built (P2 Gap)

**Issue:** Users can only submit a text `proof_reference` (UTR/note). There is no file upload mechanism for payment proof images, PDFs, or screenshots.

**Impact:** Admins must trust text references without visual proof. Manual verification burden higher.

**Mitigation for Demo:** Text reference is sufficient for MVP demonstration.

**Pre-Production Fix Required:**
- Add Supabase Storage bucket `payment-proofs` with RLS.
- Allow users to upload proof images.
- Store `proof_upload_url` in `event_payment_records` / `campaign_contributions`.
- Scan uploads for malware.
- Retention policy for proof uploads.

**Owner:** @ProductManager + @SaaSArchitect

---

## 4. PDF Receipts Not Built (P2 Gap)

**Issue:** No PDF receipt generation exists. Users do not receive downloadable receipts for confirmed payments.

**Impact:** Users may request receipts for their records. No automated compliance documentation.

**Mitigation for Demo:** Not required for MVP. Compliance disclaimer states "no official donation receipt."

**Pre-Production Fix Required:**
- Add PDF generation service (e.g., `puppeteer` + HTML template, or `react-pdf`).
- Receipt must include: amount, date, campaign/event name, transaction ID, disclaimer.
- Receipt must NOT claim 80G, FCRA, or tax benefit unless legally approved.

**Owner:** @ProductManager

---

## 5. Provider Integration Not Built (Expected Gap)

**Issue:** No Razorpay, Stripe, PayPal, or any other payment provider integration exists.

**Impact:** All payments are manual or mock-only. No real-money processing.

**Status:** This is **by design** for Phase 1-3. Provider integration is explicitly out of scope.

**Pre-Production Decision Required:**
- Choose provider (e.g., Razorpay for India, Stripe for international).
- Legal review for 80G / FCRA compliance before enabling.
- PCI-DSS / payment data security audit.
- Provider webhook handling, idempotency, and retry logic.

**Owner:** @FounderCEO + @SaaSArchitect + @ComplianceRiskReviewer

---

## 6. 80G / FCRA / Foreign Donations / Tax Benefits Disabled (Expected Gap)

**Issue:** Feature flags default to `false`. No UI claims these are available. No backend logic supports them.

**Status:** This is **by design** and legally correct for the current phase.

**Pre-Production Decision Required:**
- Institution must obtain 80G registration before enabling tax receipts.
- FCRA registration required before accepting foreign donations.
- Legal counsel must approve all compliance copy before claiming any tax benefit.

**Owner:** @FounderCEO + @ComplianceRiskReviewer

---

## 7. Production Flags Must Remain Disabled (P0 Blocker)

**Issue:** `provider_payments_enabled`, `foreign_donations_enabled`, `tax_benefit_enabled`, `80g_enabled`, `fcra_enabled` must all remain `false` in production until legal approval.

**Mitigation:** Migration 05 seeds all as `false`. Frontend feature flags respect these values.

**Pre-Production Check Required:**
- Run: `SELECT key, enabled FROM public.feature_flags WHERE key LIKE '%_enabled';`
- Confirm: only `event_payments_enabled` and possibly `group_campaigns_enabled` are `true` (if institution approves).
- All provider/tax/foreign flags must be `false`.

**Owner:** @QAEngineer + @ComplianceRiskReviewer

---

## 8. Need Full Product UAT Before Enterprise Claim (P1 Blocker)

**Issue:** While individual phases have passed, no end-to-end persona-based UAT has been run on the complete payment + campaign flow.

**Recommended UAT Scenarios:**
1. Alumni registers for paid event → submits manual payment → admin verifies → alumni sees confirmed status.
2. Group admin creates campaign → platform admin approves → alumni contributes → group admin verifies → platform admin confirms.
3. Cross-group BOLA test: Group admin A cannot see Group B campaigns or contributions.
4. Self-verify abuse test: Campaign creator cannot self-review.
5. Feature flag gating test: Campaigns tab hidden when `group_campaigns_enabled=false`.

**Owner:** @QAEngineer + @ProductManager

---

## 9. Campaign Contribution Queue is Placeholder (P2 Gap)

**Issue:** `CampaignContributionQueue.jsx` is a placeholder that redirects admins to CampaignDetail for contribution verification.

**Impact:** No unified admin view for all campaign contributions across all campaigns.

**Mitigation for Demo:** CampaignDetail already has full verify/confirm UI. Sufficient for MVP.

**Pre-Production Fix Required:**
- Build a unified contribution queue in `/admin/campaign-contributions`.
- Filter by campaign, status, group, date range.
- Bulk actions (verify selected, confirm selected).

**Owner:** @ProductManager

---

## 10. Campaign Edit UI for Non-Draft Campaigns (P3 Gap)

**Issue:** Once a campaign is approved (status != draft), the creator cannot edit it from the frontend. Backend RLS allows draft edits only.

**Impact:** Campaign metadata errors (typos, wrong dates) cannot be fixed without admin intervention.

**Mitigation for Demo:** Create a new campaign if needed. Low impact for demo.

**Pre-Production Fix Required:**
- Add edit modal for active/paused campaigns.
- Changes to goal amount, dates, description should require re-review (trigger `review_campaign` with `pause` then `resume`).
- Or allow only cosmetic edits (description, dates) without re-review.

**Owner:** @ProductManager

---

## Summary Table

| # | Gap | Severity | Demo OK? | Pre-Production Fix Required |
|---|-----|----------|----------|---------------------------|
| 1 | Self-verify audit rollback | P0 | Yes (not exposed) | YES |
| 2 | Rate-limit cleanup scheduling | P1 | Yes | YES |
| 3 | Proof upload | P2 | Yes | Recommended |
| 4 | PDF receipts | P2 | Yes | Recommended |
| 5 | Provider integration | Expected | Yes | Decision required |
| 6 | 80G/FCRA/foreign/tax | Expected | Yes | Legal approval required |
| 7 | Production flags | P0 | Yes | Verification checklist |
| 8 | Full persona UAT | P1 | No | YES |
| 9 | Unified contribution queue | P2 | Yes | Recommended |
| 10 | Campaign edit for non-draft | P3 | Yes | Optional |

---

*Generated: 2026-06-09*
*FADOS V4 — @QAEngineer + @ComplianceRiskReviewer + @PaymentSecurityArchitect + @ProductArchitect*
