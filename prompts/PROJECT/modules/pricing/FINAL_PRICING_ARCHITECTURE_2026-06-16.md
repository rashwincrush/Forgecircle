# FINAL PRICING ARCHITECTURE — FADOS V4 Alumni Platform
**Council:** @PricingArchitect + @FounderCEO + @FounderCOO + @FounderCFO + @SaaSArchitect + @SecurityAudit + @ClaimSafety + @SalesGTM
**Date:** 2026-06-16
**Status:** RECOMMENDED FOR IMMEDIATE USE
**Scope:** Solo founder, Indian colleges/universities, annual subscription, no code transfer

---

## 1. WHAT THIS PRICING MODEL IS (IN SIMPLE TERMS)

You sell **one platform license** per year. The price depends only on how many alumni records the institution wants to host. **Every production-ready module is included** — no feature gating, no confusing tier comparisons.

However, the platform license **does not absorb unlimited work**. Anything that creates real delivery effort, provider cost, configuration risk, security responsibility, or custom development is priced and billed separately. The client gets hosted access. You keep the code, the IP, and the infrastructure control.

This is a **managed SaaS model**, not a software sale.

---

## 2. COMPARATIVE ANALYSIS: 7 SOURCES COMPARED

| Dimension | Master Pricing | Amrit Template | Complete Package | DeepSeek | ChatGPT | Claude | Perplexity |
|---|---|---|---|---|---|---|---|
| **5K Platform (ex-GST)** | Rs 2,00,000 | Rs 2,00,000 | Rs 1,50,000–Rs 2,75,000* | Rs 1,50,000 | Rs 1,50,000 | Rs 1,50,000 | Rs 2,49,000 |
| **10K Platform (ex-GST)** | Rs 3,50,000 | Rs 3,50,000 | Rs 3,50,000–Rs 4,50,000* | Rs 2,50,000 | Rs 2,50,000 | Rs 2,50,000 | Rs 4,99,000 |
| **25K Platform (ex-GST)** | Rs 6,25,000 | Rs 6,25,000 | Rs 6,25,000–Rs 8,75,000* | Rs 4,00,000 | Rs 4,00,000 | Rs 4,50,000 | Rs 8,99,000 |
| **Onboarding 5K** | Rs 50,000 | Rs 50,000 | Rs 50,000 | Rs 40,000 | Rs 50,000 | Rs 15,000–Rs 25,000 | Rs 75,000 |
| **Onboarding 10K** | Rs 1,00,000 | Rs 1,00,000 | Rs 1,25,000 | Rs 60,000 | Rs 1,00,000 | Rs 30,000–Rs 40,000 | Rs 1,25,000 |
| **Base Infra 5K** | Rs 58,500 | Rs 1,62,000 | "Included" | Rs 60,000 | Rs 75,000 | Rs 45,000 | Rs 1,25,000 |
| **Enterprise Security** | Rs 1,26,000 | Rs 2,82,000 | Rs 7,50,000 | N/A | Rs 75,000–Rs 6,00,000 | N/A | N/A |
| **Discovery Basic** | Rs 25,000 | Rs 15,000 | Free–Rs 15,000 | Free (2 calls) | Free–Rs 15,000 | Rs 10,000–Rs 15,000 | Rs 15,000–Rs 50,000 |
| **Support Tiers** | Rs 50K/Rs 1L/Rs 2L | Rs 50K/Rs 1L/Rs 2L | Rs 25K–Rs 5L/yr | Day blocks | Rs 50K–Rs 4L/yr | N/A | N/A |
| **Hourly Dev Rate** | Rs 2,000 | Rs 2,500–Rs 5,000 | Rs 3,500–Rs 5,000 | Rs 1,500–Rs 2,500 | Rs 2,500–Rs 5,000 | Rs 2,500–Rs 6,000 | N/A |

*Complete Package uses ranges, not caps.

---

## 3. GAP & RISK ANALYSIS

### What Is TOO LOW (Founder Risk)

| Item | Offending Source | Risk |
|---|---|---|
| **Platform 5K at Rs 1.5L** | ChatGPT, Claude, DeepSeek | At Rs 1.5L for full platform, you need ~4 customers just to cover a modest founder salary. Indian ERPs charge Rs 20K–Rs 4L, but they are not AI-powered, multi-module alumni platforms. AlmaShines charges ~Rs 10L for 3K members. Rs 1.5L undervalues the product. |
| **Onboarding 5K at Rs 15K–Rs 25K** | Claude | Rs 25K for workspace setup, branding, data import, admin training, and launch support is less than 2 days of founder time at consultant rates. You will lose money on every small college. |
| **Hourly dev at Rs 1,500–Rs 2,500** | DeepSeek | This is intern/freelancer rate in India, not a solo founder delivering custom development on a proprietary platform. It signals desperation and attracts scope-creep clients. |
| **Base infra at Rs 58,500** | Master Pricing | This is essentially raw provider cost (Supabase + Vercel + domain). It leaves **zero margin** for your time managing uptime, backups, SSL renewals, DNS, and incident response. |
| **Multi-year platform discount 15%** | Master Pricing | Locking in a 15% discount on the core product for 5 years, as a pre-revenue solo founder, is dangerous. Your costs and the product's value will rise; the contract price will not. |

### What Is TOO HIGH (Sales Friction)

| Item | Offending Source | Risk |
|---|---|---|
| **Platform 5K at Rs 2.49L** | Perplexity | While defensible against Western competitors, this is high for a first sale to a mid-tier Indian private college with no brand recognition yet. |
| **Enterprise Security at Rs 7.5L/yr** | Complete Package | A Rs 7.5L annual security add-on is more than most Indian colleges pay for their entire ERP. It will kill 100% of deals below university level. |
| **Infra 5K at Rs 1.25L** | Perplexity | For a 5K-alumni college, Rs 1.25L for infrastructure alone is hard to justify unless it includes extensive managed services. |
| **Onboarding 5K at Rs 75K** | Perplexity | Combined with a Rs 2.5L platform, first-year friction becomes too high for a cold outbound sale. |

### What Is RISKY (Contract / Scope / Claim Safety)

| Item | Source | Risk |
|---|---|---|
| **"Unlimited email credits"** | Master, Alumni-Based | Resend and other providers charge by volume. 25K alumni x 4 emails/month = 1.2M emails/year. At Resend rates, this could cost Rs 50K–Rs 1L/year in pass-through fees. "Unlimited" is an unbounded liability. |
| **"All features included" without caveats** | Multiple | WhatsApp, SMS, SSO, ERP, LMS, and white-label mobile app are listed as included or implied, but several are **not production-ready** (per Solo Founder doc: FCM, WhatsApp, SSO, white-label app are not built). This invites disputes. |
| **Feature-gated 3-tier model (Starter/Growth/Professional)** | Solo Founder Strategy | Contradicts your explicit instruction. It also creates engineering complexity (feature flags, tier enforcement) and sales confusion. |
| **No-source-code clause missing** | Master Pricing | The Master doc does not explicitly include the IP clause. Amrit and ChatGPT/Claude do. This was the exact AMET failure point. |
| **Including Razorpay in "platform"** | Master, Amrit | Razorpay has its own KYC, transaction fees, and chargeback risk. Bundling it into platform without clarifying pass-through costs is risky. |
| **Security audits/pen-tests priced at Rs 30K–Rs 60K** | Master, Amrit | A genuine third-party penetration test by a reputable Indian firm typically costs Rs 75K–Rs 2.5L. Pricing it at Rs 30K–Rs 60K means either (a) you are doing it yourself (not a true pen-test) or (b) you are promising something you cannot deliver. **Claim safety violation.** |

### What Is CONFUSING

| Item | Source | Problem |
|---|---|---|
| **Two different platform tables** | Master vs. Complete Package | Master uses fixed caps (5K, 10K, 15K...). Complete uses ranges (2,001–5,000 at Rs 55/alumni). Ranges create negotiation friction on every boundary. Fixed caps are cleaner. |
| **Infrastructure: included vs. separate vs. bundled** | All docs | Some docs say infra is "included." Some say "separate." Some list micro-line-items (domain Rs 1,500). Clients don't care about domain costs; they care whether the site stays up. Present infrastructure as **managed hosting** with one price. |
| **Discovery fees ranging from free to Rs 1L** | All docs | The spectrum is too wide. A prospect doesn't know whether discovery is free or Rs 1L until they talk to you. Standardize: intro is free; technical discovery is paid and credited. |
| **Too many tiers (5–7 bands)** | Master / Complete | For a solo founder, 5–7 price points create decision paralysis. Anchor on 3–4 core bands for initial sales, with custom quotes above 50K. |

### What Is MISSING

| Item | Why It Matters |
|---|---|
| **Clear "Pilot / Pocket" tier below 5K** | Many Indian affiliated colleges have <2,000 alumni. A Rs 2.36L floor blocks a large market segment. |
| **Overage / upgrade rule** | What happens when 5K alumni become 6K? The rule must be in the contract. |
| **Definition of "alumni record"** | Active vs. dormant vs. total registered? This will blow up at renewal if undefined. |
| **Provider pass-through cost separation** | WhatsApp API fees, SMS fees, Resend overage, Razorpay transaction fees — these must be the client's responsibility, not absorbed silently. |
| **Change Request (CR) process** | Without a formal CR -> quote -> approve -> pay -> deliver loop, every "small request" becomes free work. |
| **Data export on termination fee & timeline** | Amrit has Rs 25K. Others don't mention it. It must be standard. |
| **Acceptance / UAT sign-off template** | The AMET "certificate" problem. You need a written go-live acceptance document. |
| **Hypercare / support day cap** | "Post-launch support" is vague. Use **support day blocks** — concrete, measurable, founder-protective. |
| **Reference rights clause** | You need explicit permission to use their logo/name as a customer reference. |

---

## 4. FINAL RECOMMENDED PRICING STRUCTURE

### LAYER 1: ANNUAL PLATFORM LICENSE (Mandatory)
**All production-ready modules included. No feature gating. Hosted access only. No code transfer.**

| Alumni Cap | Annual (ex-GST) | Founder's Rate* (ex-GST) | +18% GST (Standard) | Total Payable (Standard) | Per-Alumni/Year |
|---|---|---|---|---|---|
| **2,500** | Rs 1,25,000 | Rs 1,06,250 | Rs 22,500 | **Rs 1,47,500** | Rs 50 |
| **5,000** | Rs 2,00,000 | Rs 1,70,000 | Rs 36,000 | **Rs 2,36,000** | Rs 40 |
| **10,000** | Rs 3,50,000 | Rs 2,97,500 | Rs 63,000 | **Rs 4,13,000** | Rs 35 |
| **25,000** | Rs 6,25,000 | Rs 5,31,250 | Rs 1,12,500 | **Rs 7,37,500** | Rs 25 |
| **50,000** | Rs 10,00,000 | Rs 8,50,000 | Rs 1,80,000 | **Rs 11,80,000** | Rs 20 |
| **1,00,000** | Rs 15,00,000 | Rs 12,75,000 | Rs 2,70,000 | **Rs 17,70,000** | Rs 15 |

**Founder's Rate:** 15% discount for your first 10 paying customers. Use this to gain traction without destroying perceived value. Do not advertise it publicly; use it as a "first-adopter incentive" during negotiation.

**What's Included:**
- Alumni Directory, Events (RSVP, paid tickets), Job Portal, Mentorship, Groups/Chapters, Messaging, News/Announcements
- Admin Console, Role-Based Access, Privacy Controls
- AI Profile Genie, AI Career Fit, AI Job Assistant, AI Mentor Match, Smart Digest *(if already implemented and configured for the tenant)*
- Alumni Giving Hub *(if Razorpay is configured and live for the tenant — see Layer 7)*
- In-app notifications, Telegram Bot *(if configured)*, Email notifications via Resend *(up to 50,000 emails/month; overages are client responsibility)*
- Mobile-responsive PWA
- Unlimited admin seats, unlimited events/jobs/groups/news *(within fair-use limits of hosting tier)*
- Standard product updates and bug fixes

**What's NOT Included:**
- Source code, IP transfer, database schema access, deployment scripts, infrastructure credentials
- WhatsApp Business API, SMS Gateway, FCM Push Notifications *(not production-ready for all tenants)*
- White-label mobile app *(not built)*
- SSO, ERP, LMS, CRM integrations *(separate — see Layer 7)*
- Advanced security, DDoS, WAF, pen-testing *(separate — see Layer 5)*
- Custom domains beyond standard subdomain setup *(separate — see Layer 4)*
- Data migration beyond one standard CSV import *(separate — see Layer 8)*
- Any work beyond hosted access

**Overage Rule:**
If the client exceeds their cap during the year:
1. **Option A (Recommended):** Purchase an overage block of 1,000 alumni at Rs 50/alumni = Rs 50,000 + GST (one-time for the remainder of the year).
2. **Option B:** Upgrade to the next tier and pay the prorated difference for the remaining months.
3. **Option C:** Wait until renewal and upgrade then.
*The contract must define whether exceeding the cap by >5% triggers read-only mode or suspension after 30 days notice.*

**Definition of "Alumni Record":**
An alumni record = any user account registered with the "Alumni" role that is not in "Rejected" or "Deleted" status. Active + Pending + Approved all count. Deactivated or soft-deleted records do not count. The institution may request an annual count reconciliation 30 days before renewal.

---

### LAYER 2: MANDATORY ONBOARDING / IMPLEMENTATION (One-Time)
**This is not optional. Every client pays it. It scales with alumni count because larger institutions create more setup work.**

| Alumni Cap | Price (ex-GST) | +18% GST | Total | Timeline | Hypercare Days |
|---|---|---|---|---|---|
| **2,500** | Rs 35,000 | Rs 6,300 | **Rs 41,300** | 3–5 days | 3 |
| **5,000** | Rs 50,000 | Rs 9,000 | **Rs 59,000** | 5–7 days | 5 |
| **10,000** | Rs 1,00,000 | Rs 18,000 | **Rs 1,18,000** | 7–10 days | 10 |
| **25,000** | Rs 1,75,000 | Rs 31,500 | **Rs 2,06,500** | 2–3 weeks | 15 |
| **50,000** | Rs 2,75,000 | Rs 49,500 | **Rs 3,24,500** | 3–4 weeks | 20 |
| **1,00,000** | Rs 4,50,000 | Rs 81,000 | **Rs 5,31,000** | 4–6 weeks | 30 |

**Included in Onboarding:**
- Institution workspace creation and subdomain configuration (e.g., `college-name.yourplatform.in`)
- Branding: logo upload, primary/secondary colors using your standard template
- Role configuration: Alumni, Student, Employer, Admin
- One standard data import: CSV or Excel, up to the purchased alumni cap, using your provided template
- Basic data formatting and validation (you fix formatting; you do NOT clean duplicates or legacy mess for free)
- Admin training: 2 live online sessions (60 min each) for 5K–10K; 4 sessions for 25K+; 6 sessions for 50K+
- Email configuration: basic Resend setup for transactional emails (domain/DNS changes must be provided by client)
- Launch checklist execution and soft-launch support
- Hypercare period (see table above): direct WhatsApp/phone, same-business-day response for critical issues

**NOT Included in Onboarding:**
- Custom branding beyond template (CSS changes, custom landing pages)
- Complex data migration, legacy system imports, deduplication
- Custom domain setup beyond subdomain *(see Layer 4)*
- WhatsApp, SMS, SSO, ERP, LMS setup *(see Layer 7)*
- FCM push notifications *(not production-ready)*
- Custom workflows, fields, or reports
- On-site training (travel extra)

**Payment:** 50% on contract signing, 50% before go-live.

---

### LAYER 3: ANNUAL SUPPORT & MAINTENANCE
**Basic support is included in the platform license. Upgrades are optional.**

**Included in Platform (Free):**
- Email support via ticket system
- 48-hour response time during business days (Mon–Fri, 10am–6pm IST)
- Bug fixes for standard platform functionality
- Standard security patches and product updates
- Knowledge base access
- Up to 10 support tickets per month (fair use)

**Paid Support Tiers (Annual, ex-GST):**

| Tier | Price (ex-GST) | +18% GST | Total | Response Time | Channels | What's Included |
|---|---|---|---|---|---|---|
| **Standard** | Rs 50,000 | Rs 9,000 | **Rs 59,000** | 24h business hours | Email + WhatsApp | Priority bug fixes, "how-to" guidance, monthly check-in call |
| **Priority** | Rs 1,00,000 | Rs 18,000 | **Rs 1,18,000** | 8h business hours | Email + WhatsApp + Phone | Everything in Standard + dedicated contact, quarterly review |
| **Enterprise** | Rs 2,00,000 | Rs 36,000 | **Rs 2,36,000** | 4h business hours (1h for P1 critical) | All channels + escalation line | Everything in Priority + SLA document, proactive monitoring alerts |

**Support Day Blocks (Ad-Hoc, for Solo Founder Protection):**
Instead of selling unlimited hours, sell concrete blocks of your time. This is your strongest protection against support scope creep.

| Block | Price (ex-GST) | +18% GST | Total | Validity |
|---|---|---|---|---|
| **5 Support Days** (40 hours) | Rs 50,000 | Rs 9,000 | **Rs 59,000** | 12 months |
| **10 Support Days** (80 hours) | Rs 90,000 | Rs 16,200 | **Rs 1,06,200** | 12 months |
| **20 Support Days** (160 hours) | Rs 1,60,000 | Rs 28,800 | **Rs 1,88,800** | 12 months |

**What Support Days Cover:**
- Admin assistance and configuration help
- Minor troubleshooting (not custom development)
- Extra training sessions (1 session ≈ 1 day)
- Data import issue resolution (if caused by your import process)
- UAT clarification and bug triage

**What Support Days Do NOT Cover:**
- Custom development, new features, new modules
- Additional data imports after onboarding
- Creating events/jobs/news on their behalf
- Integration development or third-party API fixes
- Design changes or branding rework

**Payment:** Annual support tiers = 100% advance. Day blocks = 100% advance.

---

### LAYER 4: MANAGED INFRASTRUCTURE (Required or Strongly Recommended)
**Clients do not care about your Supabase bill. They care that the platform is online. Charge for the outcome, not the line items.**

| Alumni Cap | Basic Managed Hosting (ex-GST) | +18% GST | Total | Notes |
|---|---|---|---|---|
| **2,500** | Rs 35,000 | Rs 6,300 | **Rs 41,300** | Suitable for pilot deployments |
| **5,000** | Rs 50,000 | Rs 9,000 | **Rs 59,000** | Recommended minimum for production |
| **10,000** | Rs 75,000 | Rs 13,500 | **Rs 88,500** | Standard production tier |
| **25,000** | Rs 1,25,000 | Rs 22,500 | **Rs 1,47,500** | Required for 25K+ |
| **50,000** | Rs 2,00,000 | Rs 36,000 | **Rs 2,36,000** | Required for 50K+ |
| **1,00,000** | Rs 3,50,000 | Rs 63,000 | **Rs 4,13,000** | Required for 100K+ |

**Basic Managed Hosting Includes:**
- Supabase database hosting, auth, and storage (appropriate tier for alumni count)
- Vercel frontend hosting (appropriate tier)
- Custom domain configuration and DNS management *(one standard domain)*
- SSL certificate provisioning and renewal
- Cloudflare CDN and basic caching
- Daily automated backups with 30-day retention
- Standard uptime monitoring and alerting
- Resend email infrastructure (basic tier)
- Telegram bot hosting *(if configured)*
- Incident response and triage (business hours)
- Provider coordination and configuration management

**What It Does NOT Include:**
- DDoS protection, bot mitigation, WAF rules *(see Layer 5)*
- Advanced observability / SIEM *(see Layer 5)*
- Penetration testing or third-party security audits *(see Layer 5)*
- Multiple custom domains or dedicated IP addresses
- Provider overage fees (e.g., Supabase egress overages, Resend overages)

**Provider Overage Policy:**
If the client's usage causes provider overage charges (e.g., excessive database egress, email volume beyond Resend tier), the client is billed separately for the actual provider overage, plus a 20% management fee.

**Multi-Year Infra Pricing:**
- 3-Year Commitment: 10% discount on total infrastructure fee. Price locked.
- 5-Year Commitment: 15% discount on total infrastructure fee. Price locked.

**Payment:** 100% annual advance.

---

### LAYER 5: ENTERPRISE SECURITY PACK (Optional)
**Do not claim "enterprise-grade security" unless this pack is purchased and the deliverables are completed.**

| Component | Annual (ex-GST) | Notes |
|---|---|---|
| **Enterprise Security Pack** | **Rs 1,50,000** | Flat rate for any alumni tier. Recommended for 25K+; optional below. |

**What's Included:**
- Cloudflare Business plan configuration and ongoing rule management
- Web Application Firewall (WAF) rule setup and tuning
- DDoS protection configuration and incident response
- Bot fight mode / bot management configuration
- Quarterly security self-assessment and gap report *(not a third-party audit)*
- Annual basic penetration test by a verified third-party vendor *(scope: web app + API; report shared with client)*
- Security hardening checklist execution (RLS review, input validation audit, rate limiting verification)
- Incident response playbook and documented escalation path
- 99.9% uptime SLA commitment *(credit for breach = 1 day of infrastructure fee per hour of downtime beyond SLA, capped at 10% of annual infra fee)*

**What Is NOT Included:**
- 24/7 SOC / Security Operations Center monitoring *(a solo founder cannot deliver this)*
- Compliance certification (ISO 27001, SOC 2, NAAC)
- GDPR/DPDP Act legal representation or audit certification
- Guaranteed zero-vulnerability claims

**Claim-Safety Note:**
This pack provides **security hardening and management**, not **compliance certification**. Always describe it as "security hardening, monitoring configuration, and annual penetration testing support." Never describe it as "your data is 100% secure" or "enterprise-grade compliant."

**Multi-Year Security Pricing:**
- 3-Year: Rs 4,05,000 (10% discount) + GST
- 5-Year: Rs 6,37,500 (15% discount) + GST

---

### LAYER 6: COMMUNICATION SERVICES
**Email is standard up to a limit. WhatsApp and SMS are never default. Provider usage is always separate.**

| Service | Status | Setup Fee (ex-GST) | Annual Maintenance (ex-GST) | Provider Usage |
|---|---|---|---|---|
| **Resend Email (Basic)** | Included in Basic Hosting | Included | Included | Up to 50,000 emails/mo included. Overages billed to client at cost + 20%. |
| **Resend (Custom Domain)** | Optional | Rs 15,000 | Included in hosting | If client wants to send from `@college.edu.in`, DNS setup is charged separately. |
| **Telegram Bot** | Included if configured | Included | Included | Telegram is free. Bot hosting is included in Basic Hosting. |
| **WhatsApp Business API** | Not default. Separate. | Rs 50,000 | Rs 25,000 | **Meta conversation fees are client responsibility.** You charge only for configuration + maintenance. |
| **SMS Gateway** | Not default. Separate. | Rs 25,000 | Rs 10,000 | **SMS provider fees (MSG91, Twilio, etc.) are client responsibility.** |
| **FCM Push Notifications** | Not production-ready for all tenants. | Rs 35,000 | Rs 15,000 | Only available after production validation for the tenant. |

**Important Rule:**
For WhatsApp and SMS, the client must create and own their own Meta / provider account. You configure the integration. They pay the provider directly (or you bill pass-through with 0% markup + management fee). **Never absorb Meta's per-conversation charges into your fixed fee.**

---

### LAYER 7: INTEGRATIONS
**All integrations are billed separately. No custom integration estimate without paid discovery.**

#### 7.1 Standard Integrations (No Discovery Required — Scope Is Known)

| Integration | Setup (ex-GST) | Annual Maint. (ex-GST) | Provider Fees | Notes |
|---|---|---|---|---|
| **Razorpay (Payments)** | Rs 35,000 | Rs 15,000 | Razorpay TDR (typically 2%) paid by client | For events and alumni giving. Client must complete Razorpay KYC themselves. |
| **Resend (Custom Domain)** | Rs 15,000 | Included | Resend plan paid by you up to limit | See Layer 6. |
| **Google Workspace SSO** | Rs 40,000 | Rs 15,000 | Google Workspace license paid by client | OAuth 2.0 login. |
| **Telegram Bot** | Included | Included | N/A | Already configured in platform. |

#### 7.2 Integrations Requiring Discovery

| Integration | Discovery Fee (ex-GST) | Build Estimate (ex-GST) | Annual Maint. (ex-GST) | Provider Fees |
|---|---|---|---|---|
| **Microsoft Entra ID (Azure AD)** | Rs 25,000 | Rs 75,000 | Rs 25,000 | Client's M365 license |
| **SAML 2.0 (Custom IdP)** | Rs 35,000 | Rs 1,00,000–Rs 1,50,000 | Rs 25,000 | — |
| **WhatsApp Business API** | Rs 25,000 | Rs 50,000 | Rs 25,000 | Meta conversation fees (client) |
| **SMS Gateway** | Rs 15,000 | Rs 25,000 | Rs 10,000 | SMS provider fees (client) |
| **ERP Integration** | Rs 50,000 | Rs 75,000–Rs 2,00,000 | Rs 30,000–Rs 50,000 | — |
| **LMS Integration** | Rs 35,000 | Rs 50,000–Rs 1,50,000 | Rs 25,000–Rs 40,000 | — |
| **CRM Integration** | Rs 35,000 | Rs 75,000–Rs 1,50,000 | Rs 25,000–Rs 40,000 | — |
| **REST API Access (Client Dev Team)** | Rs 25,000 | Rs 50,000 | Rs 25,000 | — |
| **Custom Data Sync / Webhooks** | Rs 50,000 | Rs 75,000–Rs 1,50,000 | Rs 25,000–Rs 40,000 | — |

**Discovery Credit Rule:**
- If the client proceeds with the integration within 60 days of discovery, 50% of the discovery fee is credited against the build fee.
- If they do not proceed, the discovery fee is non-refundable.
- **Never give a fixed build quote without paid discovery**, unless the integration is in the "Standard" table above.

**Integration Maintenance Includes:**
- API endpoint health checks
- Authentication credential rotation assistance (annual)
- Breaking-change updates from third-party providers *(effort-limited to 4 hours/year; beyond that, billed as customization)*
- Documentation updates

---

### LAYER 8: DATA SERVICES
**One clean import is included in onboarding. Everything else is paid.**

| Service | Price Range (ex-GST) | Notes |
|---|---|---|
| **First Standard Import** | Included in Onboarding | CSV/Excel using your template, up to alumni cap |
| **Data Audit (Quality Check)** | Rs 15,000 – Rs 25,000 | You review their file and provide a cleanup plan. Does not include actual cleaning. |
| **Data Cleaning & Deduplication** | Rs 25,000 – Rs 50,000 | Remove duplicates, fix formats, standardize fields |
| **Additional Import Cycle** | Rs 15,000 – Rs 25,000 | After the first included import |
| **Complex / Legacy Migration** | Rs 50,000 – Rs 2,00,000 | Old ERP, messy databases, custom field mapping |
| **Data Validation Report** | Rs 15,000 | Post-import verification report |
| **Data Export (Annual Backup)** | Rs 15,000 | Standard format export |
| **Data Export (Termination / Exit)** | Rs 25,000 | Full export when contract ends. 30-day timeline. |
| **Custom Export Format** | Rs 25,000 – Rs 75,000 | Non-standard schema or integration mapping |

---

### LAYER 9: CUSTOMIZATION & CHANGE REQUESTS
**Any change beyond the standard product/template is a paid Change Request (CR).**

#### Hourly & Day Rates

| Work Type | Hourly Rate (ex-GST) | Minimum | Day Rate (ex-GST) |
|---|---|---|---|
| **Configuration / Admin Work** | Rs 3,000/hour | 4 hours | Rs 25,000/day |
| **Custom Development** | Rs 4,000/hour | 8 hours | Rs 25,000/day |
| **Architecture / Security Consulting** | Rs 5,000/hour | 4 hours | Rs 35,000/day |
| **Emergency / After-Hours Work** | 2x normal rate | 4 hours | Rs 50,000/day |

#### Fixed-Price Typical Ranges

| Customization | Typical Range (ex-GST) | Timeline |
|---|---|---|
| **Small text/content change** | Rs 5,000 – Rs 10,000 | 1–2 days |
| **Small UI tweak (within existing component)** | Rs 10,000 – Rs 25,000 | 2–3 days |
| **Custom email template** | Rs 10,000 – Rs 20,000 | 1–2 days |
| **New custom field / form** | Rs 15,000 – Rs 35,000 | 2–4 days |
| **Custom report or dashboard** | Rs 25,000 – Rs 75,000 | 3–7 days |
| **Workflow automation (simple)** | Rs 50,000 – Rs 1,00,000 | 1–2 weeks |
| **Workflow automation (complex)** | Rs 1,00,000 – Rs 2,00,000 | 2–4 weeks |
| **Custom landing page** | Rs 25,000 – Rs 75,000 | 3–5 days |
| **Custom module / mini-feature** | Rs 2,00,000 – Rs 5,00,000 | 4–8 weeks |
| **Major feature / module** | Rs 5,00,000+ | Quoted after discovery |

#### Change Request (CR) Process
1. **Client Request** → Written request (email/ticket)
2. **Scope Definition** → You respond with scope and estimate within 3 business days
3. **Quote & Timeline** → Fixed price or hourly estimate with ceiling
4. **Client Approval** → Written approval required
5. **Advance Payment** → 50% advance before work begins
6. **Delivery** → Development and testing
7. **UAT** → Client tests and signs off
8. **Final Payment** → 50% balance before deployment to production

**No work begins without written approval and advance payment.**

---

### LAYER 10: MULTI-YEAR PRICING LOGIC

**Platform License:**
| Term | Discount | Logic |
|---|---|---|
| 1-Year | 0% | Standard rate. Renews annually with max 8% escalation. |
| 3-Year Lock | 5% | Price locked for 3 years. Escalation protection for client. |
| 5-Year Lock | 10% | Price locked for 5 years. Only for established relationships or large universities. |

**Infrastructure & Security:**
| Term | Discount | Logic |
|---|---|---|
| 1-Year | 0% | Standard rate. |
| 3-Year Lock | 10% | Applied to infra + security total. |
| 5-Year Lock | 15% | Applied to infra + security total. |

**Payment Rules:**
- **100% Upfront (Annual):** Standard. Preferred.
- **Quarterly:** Platform only. 10% premium on platform fee.
- **Monthly:** Not recommended for solo founder. If required, 20% premium + 6-month minimum commitment.

**Renewal Rules:**
- Renewal invoice due **30 days before anniversary**.
- If payment not received by anniversary date: account moves to read-only mode after 7-day grace period.
- If payment not received within 30 days of anniversary: account suspended after written notice.
- Re-activation fee: Rs 10,000 + all arrears.

---

### LAYER 11: GST & PAYMENT TERMS

**GST:**
- 18% GST is applied to **all** prices listed above.
- Always show: **Price (ex-GST) + GST @ 18% = Total Payable**.
- GST invoice must be issued for every payment.

**Payment Terms by Service:**

| Service | Payment Term | Notes |
|---|---|---|
| **Annual Platform License** | 100% upfront before go-live | Non-negotiable for solo founder. |
| **Onboarding** | 50% on contract signing, 50% before go-live | Go-live = first login for end users. |
| **Managed Infrastructure** | 100% annual advance | Due with platform license. |
| **Enterprise Security** | 100% annual advance | Due with infrastructure. |
| **Discovery** | 100% advance before discovery begins | Non-refundable. Creditable if they proceed. |
| **Customization** | 50% advance, 50% before delivery | No delivery to production without final payment. |
| **Integration** | 50% advance, 30% on UAT sign-off, 20% on go-live | UAT = their testing environment. |
| **Support Tier** | 100% annual advance | Due at renewal. |
| **Support Day Blocks** | 100% advance | Valid for 12 months. |
| **Data Services** | 100% advance before work begins | Except first import (included in onboarding). |

**Late Payment:**
- 1.5% per month interest on overdue amounts.
- 7-day grace period after due date.
- After grace period: read-only mode.
- After 30 days overdue: suspension.
- After 60 days overdue: termination + data export fee (Rs 25,000) applies.

---

### LAYER 12: CONTRACT & PREREQUISITE CHECKLIST

**Before you take even Rs 1 from a new client, these must exist:**

#### Legal Documents (Must Be Ready)
- [ ] **Master Service Agreement (MSA)** or Standard SaaS Agreement
  - IP clause: "ForgeCircle owns all code, IP, and platform technology. Client receives hosted access only. No source code transfer."
  - Data clause: "Client owns their data. ForgeCircle owns the platform."
  - Termination clause: 30-day notice. No refunds for prepaid periods.
  - Auto-renewal clause: Unless cancelled 30 days before anniversary.
  - Late payment clause: 1.5% per month interest. Read-only after 7 days. Suspension after 30 days.
  - Liability cap: Maximum liability = 12 months of fees actually paid.
  - Reference rights: "ForgeCircle may use Client's name and logo as a customer reference."
  - Dispute resolution: Arbitration in Chennai (your home ground), under Indian law.
- [ ] **Statement of Work (SOW) Template** — per engagement (onboarding, discovery, integration, customization)
- [ ] **Data Processing Agreement (DPA)** or Privacy Terms — DPDP Act compliance
- [ ] **Service Level Agreement (SLA)** — Only if Enterprise Security Pack is purchased
- [ ] **Acceptance / UAT Sign-Off Template** — Written go-live sign-off. This prevents the AMET "certificate" problem.
- [ ] **Change Request (CR) Form** — Standardized scope change document

#### Financial & Billing (Must Be Ready)
- [ ] **GST Registration** active and valid
- [ ] **Current Bank Account** for business (not personal account)
- [ ] **Invoicing System** ready (Zoho Invoice, Razorpay, or QuickBooks)
- [ ] **GST-compliant invoice template** with HSN code for software services
- [ ] **Payment gateway** active for receiving online payments (Razorpay / Stripe)
- [ ] **Payment terms document** standardized and signed with every client

#### Product & Demo (Must Be Ready)
- [ ] **Clean demo environment** with fake data (no real client data)
- [ ] **Demo admin account** + **Demo alumni account** + **Demo employer account**
- [ ] **Demo script** rehearsed and documented
- [ ] **Mobile demo flow** tested
- [ ] **Known limitations list** — Be honest about what is not ready (WhatsApp, SSO, white-label app, etc.)
- [ ] **Data import template** (CSV/XLS) with required columns, sent to client before onboarding

#### Operational Readiness (Must Be Ready)
- [ ] **Support ticket system** (Freshdesk free tier, or shared inbox with triage process)
- [ ] **Support email**: support@yourdomain.in
- [ ] **WhatsApp Business** number for customer communication
- [ ] **CRM** for lead tracking (HubSpot Free or Zoho CRM)
- [ ] **Time tracking** for every hour per client (Toggl / Clockify)
- [ ] **Project management** for client deliverables (Notion / Trello)
- [ ] **File storage** for contracts, SOWs, and client docs (Google Drive / Dropbox)

---

## 5. ONE-PAGE PRICE CARD (Quick Reference)

Use this table for quick lookups during sales calls.

| Alumni Cap | Platform (ex-GST) | Onboarding (ex-GST) | Infra (ex-GST) | Security (ex-GST) | Year 1 Total (ex-GST) | +18% GST | Year 1 Grand Total |
|---|---|---|---|---|---|---|---|
| **2,500** | Rs 1,25,000 | Rs 35,000 | Rs 35,000 | Optional | Rs 1,95,000 | Rs 35,100 | **Rs 2,30,100** |
| **5,000** | Rs 2,00,000 | Rs 50,000 | Rs 50,000 | Optional | Rs 3,00,000 | Rs 54,000 | **Rs 3,54,000** |
| **10,000** | Rs 3,50,000 | Rs 1,00,000 | Rs 75,000 | Optional | Rs 5,25,000 | Rs 94,500 | **Rs 6,19,500** |
| **25,000** | Rs 6,25,000 | Rs 1,75,000 | Rs 1,25,000 | Rs 1,50,000 | Rs 10,75,000 | Rs 1,93,500 | **Rs 12,68,500** |
| **50,000** | Rs 10,00,000 | Rs 2,75,000 | Rs 2,00,000 | Rs 1,50,000 | Rs 16,25,000 | Rs 2,92,500 | **Rs 19,17,500** |
| **1,00,000** | Rs 15,00,000 | Rs 4,50,000 | Rs 3,50,000 | Rs 1,50,000 | Rs 24,50,000 | Rs 4,41,000 | **Rs 28,91,000** |

*Year 1 Total = Platform + Onboarding + Infra + Security (if selected).*
*Support tiers, integrations, and customizations are additional and quoted separately.*

---

## 6. PROPOSAL-READY PACKAGE STRUCTURE

Use these three packages in proposals. They give clients clear choices without overwhelming them.

### PACKAGE A: Essential (Small College, 5,000 Alumni)

| Component | Price (ex-GST) | +18% GST | Total |
|---|---|---|---|
| **Platform License (5,000)** | Rs 2,00,000 | Rs 36,000 | Rs 2,36,000 |
| **Onboarding (5,000)** | Rs 50,000 | Rs 9,000 | Rs 59,000 |
| **Basic Managed Hosting** | Rs 50,000 | Rs 9,000 | Rs 59,000 |
| **Standard Support** | Included | — | — |
| **TOTAL YEAR 1** | **Rs 3,00,000** | **Rs 54,000** | **Rs 3,54,000** |

**Renewal Year 2+:** Rs 2,50,000 + GST = Rs 2,95,000 (platform + infra only)

**Includes:** All platform modules, subdomain hosting, one standard data import, 2 admin trainings, 5-day hypercare, email support.
**Does NOT include:** Custom domain, WhatsApp, SSO, ERP, advanced security, priority support.

---

### PACKAGE B: Professional (Mid-Size College, 10,000 Alumni)

| Component | Price (ex-GST) | +18% GST | Total |
|---|---|---|---|
| **Platform License (10,000)** | Rs 3,50,000 | Rs 63,000 | Rs 4,13,000 |
| **Onboarding (10,000)** | Rs 1,00,000 | Rs 18,000 | Rs 1,18,000 |
| **Basic Managed Hosting** | Rs 75,000 | Rs 13,500 | Rs 88,500 |
| **Priority Support** | Rs 1,00,000 | Rs 18,000 | Rs 1,18,000 |
| **Razorpay Integration** | Rs 35,000 | Rs 6,300 | Rs 41,300 |
| **TOTAL YEAR 1** | **Rs 6,60,000** | **Rs 1,18,800** | **Rs 7,78,800** |

**Renewal Year 2+:** Rs 5,25,000 + GST = Rs 6,19,500 (platform + infra + support + Razorpay maintenance)

**Includes:** Everything in Essential + data cleaning, 4 admin trainings, 10-day hypercare, priority support, Razorpay for events/giving.
**Does NOT include:** Custom domain, WhatsApp, SSO, ERP, advanced security.

---

### PACKAGE C: Enterprise (Large University, 25,000 Alumni)

| Component | Price (ex-GST) | +18% GST | Total |
|---|---|---|---|
| **Platform License (25,000)** | Rs 6,25,000 | Rs 1,12,500 | Rs 7,37,500 |
| **Onboarding (25,000)** | Rs 1,75,000 | Rs 31,500 | Rs 2,06,500 |
| **Basic Managed Hosting** | Rs 1,25,000 | Rs 22,500 | Rs 1,47,500 |
| **Enterprise Security Pack** | Rs 1,50,000 | Rs 27,000 | Rs 1,77,000 |
| **Priority Support** | Rs 1,00,000 | Rs 18,000 | Rs 1,18,000 |
| **Razorpay Integration** | Rs 35,000 | Rs 6,300 | Rs 41,300 |
| **Google SSO** | Rs 40,000 | Rs 7,200 | Rs 47,200 |
| **WhatsApp Business API** | Rs 50,000 | Rs 9,000 | Rs 59,000 |
| **TOTAL YEAR 1** | **Rs 13,00,000** | **Rs 2,34,000** | **Rs 15,34,000** |

**Renewal Year 2+:** Rs 10,35,000 + GST = Rs 12,21,300 (platform + infra + security + support + integrations maintenance)

**Includes:** Everything in Professional + complex migration support, 6 admin trainings, 15-day hypercare, enterprise security (WAF, DDoS, pen-test), Google SSO, WhatsApp configuration.
**Does NOT include:** ERP/LMS integration (requires discovery), custom domain (separate), custom development.

---

## 7. SALES & PRICING CHECKLIST (Before Quoting Any Client)

Use this checklist before you send a quote or proposal.

### Pre-Quote Discovery
- [ ] Alumni count confirmed (ask for their official alumni database count)
- [ ] Decision-maker identified (who signs the cheque?)
- [ ] Budget range confirmed (is Rs 3L–Rs 8L first-year realistic for them?)
- [ ] Current system understood (Excel, WhatsApp group, old software, nothing?)
- [ ] Data quality assessed (do they have a clean CSV or a mess?)
- [ ] Integration needs identified (Razorpay? SSO? ERP? WhatsApp?)
- [ ] Customization needs identified (branding only, or workflow changes?)
- [ ] Timeline confirmed (when do they want to go live?)
- [ ] Discovery fee collected (if custom scope requires paid discovery)

### Quote Preparation
- [ ] Correct alumni cap selected from platform table
- [ ] Onboarding fee matched to alumni cap
- [ ] Infrastructure fee included (mandatory)
- [ ] Security pack added if 25K+ or if client requested
- [ ] Support tier selected (default to "Included" unless they need faster response)
- [ ] Integrations listed separately with setup + maintenance
- [ ] Data services estimated (cleaning? legacy migration?)
- [ ] Customizations scoped (if any) and quoted separately
- [ ] GST calculated at 18% on all line items
- [ ] Total Year 1 and Renewal Year 2+ shown clearly
- [ ] Multi-year option shown (3-year / 5-year) if client asked for commitment pricing

### Quote Validation (Self-Check)
- [ ] Is the platform fee lower than the "too low" threshold? (Do not go below Founder's Rate for first 10)
- [ ] Is the onboarding fee realistic for the work involved?
- [ ] Did I include the infrastructure fee, or did I accidentally absorb it?
- [ ] Did I separate provider pass-through costs (WhatsApp Meta fees, SMS fees, Razorpay TDR)?
- [ ] Did I add "subject to signed SOW" for any custom work?
- [ ] Did I include the "no source code" disclaimer?
- [ ] Is the quote valid for 30 days maximum?

### Before Contract
- [ ] MSA / SaaS Agreement sent
- [ ] SOW for Onboarding sent (scope, timeline, payment milestones)
- [ ] Payment terms agreed in writing
- [ ] IP / source-code clause explicitly acknowledged by client
- [ ] Data export on termination fee and timeline included
- [ ] Auto-renewal and cancellation terms included
- [ ] Reference rights clause included
- [ ] UAT / Acceptance sign-off template attached

### Before Work Begins
- [ ] Signed contract received (both parties)
- [ ] Signed SOW received (both parties)
- [ ] Advance payment received in bank (not UPI to personal)
- [ ] GST invoice issued for advance
- [ ] Project kickoff call scheduled
- [ ] Client single point of contact identified
- [ ] Your time tracking started for this client
- [ ] Their workspace created in demo environment (after payment)

---

## 8. FINAL RECOMMENDATION: WHICH NUMBERS TO USE

**Use the exact numbers in this document.** They are calibrated to be:
- **Higher than the "too low" sources** (ChatGPT, DeepSeek, Claude) to protect your founder time and margin.
- **Lower than the "too high" sources** (Perplexity, Complete Package) to keep sales friction manageable for Indian colleges.
- **Close to your proven Master/Amrit pricing** (which you already used with AMET) but with critical corrections:
  - Fixed cap tiers instead of confusing ranges.
  - Mandatory onboarding that scales with alumni count.
  - Infrastructure as a managed service with margin, not raw cost passthrough.
  - Security as a separate, claim-safe optional pack.
  - Discovery standardized and credited.
  - Support day blocks to protect your time.
  - Explicit "no source code" and "no unlimited email" clauses.
  - Change Request process formalized.

**Anchor your pitch at the 5,000 and 10,000 alumni tiers.** These represent the sweet spot for Indian private colleges:
- **5K first year:** Rs 3,54,000 all-in (platform + onboarding + hosting + GST). Renewal: Rs 2,95,000.
- **10K first year:** Rs 7,78,800 all-in with priority support and Razorpay (professional package). Renewal: Rs 6,19,500.

**For your first 10 customers, use the Founder's Rate (15% off platform fee).** This gives you:
- 5K @ Rs 1,70,000 + GST = Rs 2,00,600 platform (vs standard Rs 2,36,000)
- 10K @ Rs 2,97,500 + GST = Rs 3,51,050 platform (vs standard Rs 4,13,000)

This is aggressive enough to win early deals, but not so low that you cannot survive.

**Do NOT offer the 3-tier feature-gated model (Starter/Growth/Professional).** It contradicts your all-features strategy, creates engineering debt, and confuses buyers.

**Do NOT absorb WhatsApp Meta fees, SMS provider fees, or Resend overages into your fixed price.** Always bill pass-through separately.

**Do NOT start work without signed contract, signed SOW, and advance payment.** This rule alone prevents 90% of the AMET-style problems.

---

*Document Version: 1.0*
*Generated: 2026-06-16*
*Status: Ready for use in proposals, contracts, and sales conversations*
