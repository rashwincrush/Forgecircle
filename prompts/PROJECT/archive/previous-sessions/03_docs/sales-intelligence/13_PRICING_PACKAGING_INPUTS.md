# Pricing and Packaging Inputs

## Critical Disclaimer
**No pricing files exist in the repository. No approved pricing strategy is documented. This document extracts inputs for founder decision-making only. Do not use these as final pricing.**

---

## Product Complexity

| Module | Complexity | Implementation Effort | Support Effort |
|--------|-----------|----------------------|----------------|
| Authentication & Approval | Medium | Low (configured) | Low |
| Alumni Directory | Low | Low | Low |
| Jobs Portal | Medium | Medium | Medium |
| Mentorship | Medium | Medium | Low |
| Events | Low | Low | Low |
| Groups | Low | Low | Low |
| Messaging | Medium | Low | Low |
| Admin Dashboard | Medium | Medium | Medium |
| Notifications | Low | Low (config-dependent) | Low |
| Analytics | Medium | Medium (real data migration) | Low |
| AI Features | High | High (config + tuning) | Medium |
| Data Export | Low | Low | Low |

**Overall complexity:** Medium. Core platform is 90% production-ready. Advanced features (AI, analytics real-time, email) require configuration.

---

## Modules

**Core modules (production-ready):**
1. Authentication & User Management
2. Alumni Directory
3. Jobs Portal
4. Mentorship (core workflow)
5. Events
6. Groups
7. Messaging
8. Admin Dashboard

**Configuration-required modules:**
- Email notifications (SendGrid/SMTP)
- Google Calendar integration (mentorship scheduling)
- AI features (Groq API)

**In-development modules:**
- Offer letter candidate view/accept UI
- Real-time analytics (mock data being replaced)
- Data export UI (backend complete)

---

## Implementation Effort Estimate

| Phase | Effort | Notes |
|-------|--------|-------|
| Discovery & scoping | 4-8 hours | Understand institution workflow, data quality, priorities |
| Environment setup | 4-8 hours | Supabase project, Vercel deploy, env vars |
| Data import & cleaning | 8-40 hours | Depends on alumni data quality and volume |
| Configuration & branding | 8-16 hours | Colors, logos, subdomain, email config (optional) |
| Admin onboarding | 4-8 hours | Train admin users on approval queues, exports |
| Alumni cell onboarding | 4-8 hours | Train on event creation, group management |
| Pilot launch | 4-8 hours | Support first 50-100 users |
| Full rollout support | 8-16 hours | Scale to full institution |

**Total estimated implementation:** 40-120 hours depending on scope and data quality.

---

## Support Effort Estimate

| Support Type | Estimated Hours/Month | Notes |
|--------------|----------------------|-------|
| Basic email/chat support | 4-8 | User questions, password resets |
| Admin support | 2-4 | Approval workflow guidance, export help |
| Technical maintenance | 4-8 | Dependency updates, bug fixes |
| Feature configuration | 2-4 | Email provider, calendar, AI setup |
| Training (ongoing) | 2-4 | New staff onboarding |

**Total estimated support:** 14-28 hours/month per active institution.

---

## Buyer Budget Sensitivity

**Indian institution segments:**

| Segment | Typical Annual IT Budget | Price Sensitivity |
|---------|------------------------|-------------------|
| Tier 1 universities (IIT, NIT, IISc) | High | Medium — value-driven |
| State universities | Medium | High — budget-constrained |
| Private universities | Medium-High | Medium — ROI-driven |
| Deemed universities | Medium | High |
| Autonomous colleges | Low-Medium | Very high |
| Affiliated colleges | Low | Very high |

**Insight:** Most Indian institutions are not used to SaaS pricing. They prefer:
- One-time setup fee + annual maintenance
- Per-student or per-alumnus pricing (but capped)
- Free pilot before commitment

---

## Pricing Models Possible

### Model A: Setup + Annual Maintenance
- **Setup fee:** One-time cost for configuration, data import, onboarding
- **Annual maintenance:** Hosting, support, updates
- **Pros:** Familiar to Indian institutions. Predictable for buyer.
- **Cons:** Recurring revenue is lower if maintenance is viewed as optional.

### Model B: SaaS Subscription
- **Annual subscription:** Per-module or per-user
- **Pros:** Predictable recurring revenue.
- **Cons:** Indian institutions resist recurring costs. Budget approval cycles are annual.

### Model C: Pilot Pricing
- **Pilot fee:** Small fixed fee for 3-month pilot with one department/batch
- **Conversion:** Pilot fee credited toward full implementation
- **Pros:** Low risk for buyer. Proof before commitment.
- **Cons:** Revenue delayed. Pilot support effort is similar to full rollout.

### Model D: Department-Level Pilot
- **Per-department annual license:** Low entry point
- **Pros:** Easy to start. Viral expansion potential.
- **Cons:** Admin overhead of managing multiple department licenses.

### Model E: Institution-Wide License
- **One annual fee:** Unlimited users within the institution
- **Pros:** Simple. No user-count disputes.
- **Cons:** Large institutions get disproportionate value. Small colleges may find it expensive.

### Model F: Implementation + Training + Support
- **Implementation package:** Fixed-scope delivery
- **Training package:** On-site or virtual
- **Support retainer:** Monthly or annual
- **Pros:** Consulting-like positioning. Higher perceived value.
- **Cons:** Requires delivery capacity.

---

## Recommended Pricing Claims (Safe Only)

**Safe to say:**
- "Pricing depends on scope: number of users, modules required, data migration needs, and training depth."
- "We offer pilot options to prove value before full commitment."
- "We can scope the smallest possible pilot to fit your budget cycle."

**Unsafe to say:**
- "Starts at Rs. X per year." (No pricing exists.)
- "Cheaper than competitors." (No competitor pricing data.)
- "ROI guaranteed in 90 days." (Unverified.)
- "Free trial for 30 days." (Unless founder has decided this.)

---

## Founder Decision Questions

### 1. Are we selling SaaS or custom implementation?
**Current evidence:** The repo is a codebase, not a multi-tenant SaaS. Each institution likely needs its own Supabase project and Vercel deployment.
**Implication:** Position as "custom implementation with ongoing support" rather than "plug-and-play SaaS."
**Decision needed:** Build multi-tenancy or continue per-institution deployments?

### 2. Is setup fee required?
**Current evidence:** Implementation requires 40-120 hours of work.
**Implication:** A setup fee is justified.
**Decision needed:** What is the minimum viable setup fee? What does it include?

### 3. Is annual hosting/support included?
**Current evidence:** Supabase and Vercel have hosting costs. Support requires ongoing effort.
**Implication:** Annual fee needed for sustainability.
**Decision needed:** What is the annual maintenance fee range? What does it cover?

### 4. What is the pilot offer?
**Current evidence:** Pilot is strongly recommended in positioning.
**Implication:** Need a clear, low-risk pilot package.
**Decision needed:**
- Duration: 30 days? 90 days?
- Scope: One department? One batch? Unlimited users?
- Price: Free? Nominal fee? Fully paid?
- Success criteria: What metrics justify conversion?

### 5. What is non-negotiable?
**Decision needed:**
- Minimum contract length?
- Payment terms (upfront, quarterly, annual)?
- Data ownership terms?
- Support response time SLAs?

### 6. What discount is allowed?
**Decision needed:**
- Early adopter discount for first 3 clients?
- Multi-year discount?
- Non-profit/educational discount?
- Maximum discount percentage without founder approval?

### 7. What payment terms are acceptable?
**Decision needed:**
- Advance payment? 50/50? Net 30?
- Currency: INR only? USD for international?
- Payment method: Bank transfer? Razorpay? Stripe?
- GST handling?

---

## Pricing Packaging Recommendations

### Starter Package (for colleges / small institutions)
- Core modules: Auth, Directory, Events, Groups, Messaging
- Admin dashboard
- CSV import/export
- 3-month pilot
- Email support
- **Pricing:** Setup fee + annual maintenance (to be decided by founder)

### Professional Package (for universities / mid-size institutions)
- All Starter modules
- Jobs Portal
- Mentorship (core workflow)
- Data verification tools
- On-site or virtual onboarding
- 6-month pilot option
- **Pricing:** Higher setup fee + higher annual maintenance

### Enterprise Package (for large universities / multi-campus)
- All Professional modules
- Custom branding discussion
- Priority support
- Dedicated success manager
- Advanced analytics (when real data is live)
- **Pricing:** Custom quote

---

## Pricing-Related Sales Assets Needed

1. **One-page pricing factors brief** (no numbers, just scope drivers)
2. **Pilot proposal template** (scope, timeline, success metrics, conversion path)
3. **Implementation scope worksheet** (modules, users, data volume, training)
4. **Terms of service draft** (data ownership, termination, export rights)
5. **Sample SOW template** (for custom implementation engagements)

**Note:** These are labeled as "needed" — they do not currently exist in the repo and must be created by the founder/legal team.
