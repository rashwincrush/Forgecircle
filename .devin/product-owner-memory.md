# Product Owner Memory — Alumni-Standalone

**Last updated:** 2026-06-27
**Maintainer:** Ashwin (Product Owner)
**Scope:** Repository-level decisions, rationale, and context for every feature/module so nothing is missed when discussing the product.

---

## Alumni Giving & Contributions — Product Owner Notes

### Why this feature exists
- Alumni Giving is a **unified financial contribution hub** that consolidates:
  - Event payments (event fees)
  - Group/department campaigns
  - Batch gifts, chapter funds, department projects, institution general funds
- It was added because the existing financial logic was fragmented:
  - Event payments lived inside the Events module
  - Group campaigns lived inside the Groups module
  - No unified financial view existed
- **Critical constraint:** ForgeCircle does **not** touch funds. Funds go directly to the institution. ForgeCircle only tracks contribution records, statuses, and verification.

### Business rules locked
- Module name: Alumni Giving
- User action word: **Contribute**
- Record word: **Contribution**
- Admin area: **Giving & Contributions**
- Default contributor eligibility: **approved alumni only**
- High-risk features disabled by default:
  - 80G / tax benefit receipts
  - FCRA / foreign contribution
  - Official contribution receipts
  - Payment gateway integration
- No commission, no public/outside/CSR/foreign donor flows in MVP

### Stakeholders and value
| Stakeholder | Value |
|---|---|
| Institution CFO / Finance Office | Reconciles legacy vs hub amounts, verifies totals |
| Alumni Giving Coordinator | Creates campaigns, links events/groups, verifies queue |
| Database Admin / Tech Lead | Safe data migration via backfill dry-run |
| Alumni | Easy way to contribute to events/groups/institution |
| Super Admin | Oversight, audit exports, analytics |
| Institution Leadership | Fundraising visibility and reports |

### Importance rating (1–10)
- **Overall module:** 7/10 — expected feature for alumni portals, but secondary to directory/events/jobs
- **Backfill Readiness tool:** 8–9/10 for institutions with legacy data; 2–3/10 for institutions without legacy data

### Backfill Readiness tab decision
- **Decision:** Hide the "Backfill Readiness" tab when an institution has **no legacy data** to migrate.
- **Rationale:** Most new institutions do not need this tool. Showing it creates confusion and makes the product look unfinished/over-engineered.
- **Implementation:** Data-driven — tab is automatically hidden if legacy inventory counts are zero.
- **Future option:** If explicit control is needed, add a feature flag `alumni_giving_backfill_enabled` tied to enterprise tier.

### Sales/demo messaging
- Emphasize: **unified contribution tracking + safe migration**
- Do not claim: payment processing, tax receipts, 80G/FCRA compliance, or direct fund handling

---

## How to use this memory
When asked about any feature/module, reference this file first. It contains the product owner intent, constraints, and decisions so the assistant does not need to rediscover or guess why a feature exists or how it should be positioned.

---

## ClaimSafety note
Status: assumed / documented
- Allowed claim: This file documents the product owner's current understanding and decisions.
- Forbidden claim: This file is not a legal, financial, or compliance approval document. Feature implementation must still be validated against actual requirements and regulatory constraints.
- Next action: Review this memory periodically with the product owner and update as decisions change.
