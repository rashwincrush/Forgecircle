# Layer 9: Support & Customer Success Layer

**Enterprise Readiness Score Weight:** 7/100
**Primary Personas:** @FounderCOO, @SalesGTM, @ProductManager
**Date:** 2026-06-15
**Scope:** Support portal, ticketing, SLA response times, documentation, CSM, onboarding

---

## 1. Enterprise Support Is a Product Feature

For enterprise buyers, support quality is as important as product functionality. When their CEO can't access a critical report at 2 AM, they need a human who can fix it — not a chatbot that says "check the documentation."

### Support Tier Model

| Tier | Plan Price | Support Channel | Response Time | Resolution Target | Dedicated Contact |
|------|-----------|-------------------|---------------|-------------------|-------------------|
| **Community** | Free | Forum, Discord, Stack Overflow | Best effort | None | No |
| **Standard** | <$100/mo | Email, chatbot | < 24 hours (business days) | 3-5 days | No |
| **Professional** | $100-1K/mo | Email, live chat | < 4 hours (business hours) | 1-2 days | No |
| **Enterprise** | $1K-10K/mo | Email, phone, Slack, Zoom | < 1 hour (24/5) | < 24 hours | No |
| **Mission Critical** | $10K+/mo | All channels + on-site | < 15 minutes (24/7) | < 4 hours | Yes (CSM) |

---

## 2. Ticketing System Requirements

### Core Ticketing Features

| Feature | Why It Matters |
|---------|---------------|
| **Multi-channel intake** | Email, in-app widget, Slack, web form, API — customers use what they prefer |
| **Auto-routing** | Route based on keywords, customer plan, language, previous tickets |
| **SLA timers** | Visible countdown to response/resolution deadlines |
| **Escalation paths** | Auto-escalate if SLA timer hits 80% |
| **Collision detection** | Prevent two agents from working the same ticket |
| **Internal notes** | Agents collaborate without customer seeing |
| **Merge/split** | Group related issues, separate unrelated ones |
| **Macros/templates** | Consistent, fast responses for common issues |
| **Customer history** | View all previous tickets, plan, usage, recent logins |
| **Attachment support** | Screenshots, logs, video recordings |
| **Webhook/API** | Integrate with CRM, Slack, PagerDuty |

### Ticketing SLA Enforcement

```
Ticket Priority Matrix:

Sev 1 — System down / data loss / security breach
  → Response: 15 minutes
  → Update frequency: Every 30 minutes until resolved
  → Resolution: 4 hours
  → Channels: Phone + Slack + Email
  → Who: Senior engineer + manager notified

Sev 2 — Major feature broken / significant workaround
  → Response: 1 hour
  → Update frequency: Every 2 hours
  → Resolution: 24 hours
  → Channels: Email + Slack
  → Who: Engineer on duty

Sev 3 — Minor bug / feature question / how-to
  → Response: 4 hours
  → Update frequency: Daily
  → Resolution: 72 hours
  → Channels: Email
  → Who: Support agent

Sev 4 — Enhancement request / feedback
  → Response: 24 hours
  → Update frequency: Weekly
  → Resolution: Product backlog
  → Channels: Email
  → Who: Support agent → Product manager
```

**Do's:**
- Set clear priority definitions — customers will claim everything is Sev1.
- Require enterprise customers to have 2+ emergency contacts.
- Provide a private Slack/Teams channel for enterprise customers.
- Track "first response time" and "resolution time" as KPIs.
- Publish monthly support quality reports (average response time, CSAT).

**Don'ts:**
- Do NOT promise 24/7 support unless you have 24/7 staffing.
- Do NOT ignore "minor" tickets — they erode trust over time.
- Do NOT close tickets without customer confirmation.
- Do NOT let support agents make up answers — have an escalation path to engineering.

---

## 3. Documentation & Self-Service

### Documentation Hierarchy

```
1. In-app contextual help (tooltips, empty states, inline guides)
   ↓
2. Knowledge base / Help center (searchable, categorized)
   ↓
3. Developer documentation (API reference, SDKs, webhooks)
   ↓
4. Implementation guides (step-by-step setup for admins)
   ↓
5. Video tutorials (5-10 minute walkthroughs)
   ↓
6. Webinars / office hours (live Q&A)
   ↓
7. Certification/training programs (for power users)
```

### Enterprise Documentation Requirements

| Document | Audience | Update Frequency |
|----------|----------|-----------------|
| **Architecture overview** | Customer's IT/Security team | Per major release |
| **Data flow diagram** | Customer's compliance team | Per major change |
| **API changelog** | Customer's developers | Per API release |
| **Security whitepaper** | Customer's CISO | Annually |
| **Pen test summary** | Customer's security team | Per pen test |
| **SOC 2 bridge letter** | Customer's procurement | Quarterly |
| **Migration guides** | Customer's implementation team | Per breaking change |
| **Runbook templates** | Customer's ops team | Per major feature |

**Do's:**
- Host docs on a subdomain: `docs.yourapp.com` or `developers.yourapp.com`.
- Use a docs-as-code approach (Markdown in Git, automated publishing).
- Include code examples in every API doc — no walls of text.
- Version your documentation alongside your product.
- Allow customers to contribute corrections (GitHub PR model).

**Don'ts:**
- Do NOT let documentation drift from reality — it's worse than no docs.
- Do NOT require login to view public documentation.
- Do NOT mix developer docs and end-user docs — separate sites.

---

## 4. Customer Success Management (CSM)

### The CSM Role

A Customer Success Manager is NOT support. They are:
- **Adoption drivers:** Ensure the customer uses features they paid for.
- **Relationship owners:** Quarterly business reviews, expansion conversations.
- **Internal advocates:** Push customer needs into product roadmap.
- **Health monitors:** Track usage, engagement, NPS — predict churn.

### CSM Tools & Metrics

| Metric | Target | How to Track |
|--------|--------|--------------|
| **Product Adoption Score** | > 70% of licensed features used | Feature flag usage aggregation |
| **NPS** | > 50 | Quarterly surveys |
| **CSAT** | > 4.5/5 | Post-ticket surveys |
| **Time to Value (TTV)** | < 30 days | First meaningful outcome achieved |
| **Health Score** | Green (>70) | Composite: usage + logins + support tickets + NPS |
| **Expansion Revenue** | > 20% of ARR | Upsell/cross-sell tracking |
| **Churn Rate** | < 5% annually | Revenue/Logo churn |

### Customer Health Score Model

```javascript
function calculateHealthScore(tenant) {
    const usage = normalize(tenant.weeklyActiveUsers / tenant.licensedUsers);  // 0-100
    const engagement = normalize(tenant.featuresUsed / tenant.featuresLicensed); // 0-100
    const recency = normalize(daysSinceLastLogin(tenant.owner)); // 0-100
    const support = normalize(1 / (1 + tenant.ticketsLast30Days)); // 0-100
    const sentiment = tenant.npsScore || 50; // 0-100
    
    return weightedAverage({
        usage: 0.30,
        engagement: 0.25,
        recency: 0.15,
        support: 0.15,
        sentiment: 0.15
    });
}

// Health buckets
// 0-40: Red (at risk) → Immediate CSM intervention
// 41-70: Yellow (needs attention) → Proactive outreach
// 71-100: Green (healthy) → Quarterly check-in
```

**Do's:**
- Assign a named CSM to every enterprise customer within 48 hours of contract signing.
- Conduct quarterly business reviews (QBRs) with usage data and ROI calculations.
- Create "success plans" — documented goals the customer wants to achieve with your product.
- Celebrate milestones (first 100 users, first report, first integration).

**Don'ts:**
- Do NOT let CSMs handle technical break/fix — that's support.
- Do NOT wait for customers to complain — monitor health scores proactively.
- Do NOT ignore "green" customers — they need less attention, but not zero.

---

## 5. Onboarding & Implementation

### Enterprise Onboarding Phases

| Phase | Duration | Owner | Deliverable |
|-------|----------|-------|-------------|
| **Kickoff** | Week 1 | CSM + Solutions Engineer | Success plan, timeline, stakeholders |
| **Technical Setup** | Week 1-2 | Solutions Engineer | SSO config, data import, integrations |
| **User Training** | Week 2-3 | CSM + Trainer | Admin training, end-user training |
| **Pilot Launch** | Week 3-4 | CSM + Customer | 50 users, feedback collection |
| **Full Rollout** | Week 4-8 | CSM | All users, adoption metrics |
| **Value Validation** | Month 3 | CSM | ROI report, QBR scheduling |

### Implementation Assets

| Asset | Purpose |
|-------|---------|
| **Implementation guide** | Step-by-step technical setup |
| **Data import templates** | CSV/Excel formats for bulk upload |
| **SSO configuration guide** | Per IdP (Okta, Azure AD, Google) |
| **API quickstart** | First API call in 5 minutes |
| **Training videos** | Admin console, end-user basics, advanced features |
| **Change management kit** | Email templates, announcement drafts, FAQ |
| **Sandbox environment** | Safe place to test before production |

**Do's:**
- Offer a dedicated implementation consultant for enterprise deals.
- Provide a sandbox environment that mirrors production.
- Track implementation milestones in a shared project management tool.
- Conduct a "go-live readiness review" before full rollout.

**Don'ts:**
- Do NOT let enterprise customers self-serve implementation — they will fail.
- Do NOT skip pilot phases — they catch integration issues early.
- Do NOT consider onboarding complete when the contract is signed.

---

## 6. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Email support | ✅ | ✅ | ✅ | ✅ |
| Ticketing system | ❌ | ✅ | ✅ | ✅ |
| Knowledge base | ❌ | ⚠️ | ✅ | ✅ |
| API documentation | ❌ | ⚠️ | ✅ | ✅ |
| In-app help | ❌ | ❌ | ✅ | ✅ |
| Live chat | ❌ | ✅ | ✅ | ✅ |
| Phone support | ❌ | ❌ | ⚠️ | ✅ |
| Dedicated CSM | ❌ | ❌ | ❌ | ✅ |
| Quarterly business reviews | ❌ | ❌ | ❌ | ✅ |
| Customer health scoring | ❌ | ❌ | ❌ | ✅ |
| 24/7 support | ❌ | ❌ | ❌ | ✅ |
| Professional services / implementation | ❌ | ❌ | ❌ | ✅ |

---

*Sources: EnterpriseReady.io SLA & Support, Pylon SaaS Help Desk Guide, Freshdesk SLA Documentation, Zscaler SLA Support, JustAfterMidnight SaaS SLA Templates, FADOS V4 FounderCOO + SalesGTM personas.*
