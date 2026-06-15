# Layer 7: Security Certification & Formal Assessment Layer

**Enterprise Readiness Score Weight:** 14/100 (non-negotiable for enterprise sales)
**Primary Personas:** @SecurityAudit, @ComplianceRiskReviewer, @FounderCEO
**Date:** 2026-06-15
**Scope:** SOC 2, ISO 27001, GDPR, HIPAA, PCI DSS, penetration testing, OWASP ASVS, formal security audits

---

## 1. The Certification Landscape

Enterprise procurement teams have a checklist. If your vendor security questionnaire (VSQ) doesn't have the right boxes checked, you're out before the technical evaluation begins.

### Certification Comparison Matrix

| Standard | Focus | Mandatory? | Public? | Timeline | Cost (USD) | Best For |
|----------|-------|-----------|---------|----------|-----------|----------|
| **SOC 2 Type I** | Security controls (design) | No | No (confidential) | 4-12 weeks | $5K-25K | Early enterprise sales |
| **SOC 2 Type II** | Security controls (operating effectiveness) | No | No (confidential) | 6-12 months | $20K-50K+ | Mid-market to enterprise |
| **ISO 27001** | Info security management system | No | Yes (certificate) | 6-18 months | $15K-100K+ | Global enterprises |
| **GDPR** | EU personal data protection | Yes (if EU customers) | No | Continuous | Legal + tech | Any SaaS with EU users |
| **HIPAA** | US healthcare data (PHI) | Yes (if healthcare) | No | Continuous | $50K-500K+ | HealthTech, insurance |
| **PCI DSS** | Payment card data | Yes (if processing cards) | No | Continuous | $30K-200K+ | E-commerce, fintech |
| **FedRAMP** | US government cloud | Yes (for gov contracts) | Yes | 12-24 months | $300K-1M+ | Government contractors |
| **CCPA/CPRA** | California privacy | Yes (if CA customers) | No | Continuous | Legal + tech | Any SaaS with CA users |

---

## 2. SOC 2: The Enterprise Entry Ticket

### What Is SOC 2?

SOC 2 (Service Organization Control 2) is an **attestation** — not a certification — that your controls protect customer data. It's issued by a CPA firm after audit.

**Trust Services Criteria (TSC):**
| Criteria | Focus | Required? |
|----------|-------|-----------|
| **Security** (Common Criteria) | Protection against unauthorized access | **Yes — mandatory** |
| **Availability** | System availability, monitoring, recovery | Optional |
| **Confidentiality** | Confidential data protection | Optional |
| **Privacy** | Personal information handling | Optional |
| **Processing Integrity** | Complete, valid, timely processing | Optional |

Most SaaS companies pursue **Security + Availability** for their first SOC 2.

### SOC 2 Type I vs. Type II

| Aspect | Type I | Type II |
|--------|--------|---------|
| **What it proves** | Controls are *designed* correctly | Controls *operate effectively* over time |
| **Observation period** | None (point-in-time) | 3-12 months minimum |
| **Credibility** | Low — "we designed it right" | High — "we've been doing it right for months" |
| **Enterprise acceptance** | Clears early due diligence | Required for procurement |
| **Cost** | $5K-25K | $20K-50K+ |
| **Timeline** | 4-12 weeks | 6-12 months |

### The SOC 2 Implementation Roadmap

**Month 1-2: Gap Analysis**
- Engage a compliance platform (Vanta, Secureframe, Drata, Sprinto, or a consultant).
- Map your current controls to SOC 2 requirements.
- Identify gaps (policies, evidence, monitoring).

**Month 2-4: Control Implementation**
- Write missing policies: Acceptable Use, Access Control, Incident Response, Data Retention, Vendor Management, Business Continuity.
- Implement technical controls: MFA everywhere, least-privilege access, automated offboarding, encryption at rest/transit, vulnerability scanning.
- Set up evidence collection: screenshot dashboards, export access logs, document change approvals.

**Month 4-6: Type I Audit**
- Auditor reviews control design.
- Issues Type I report.
- Use for early sales while Type II observation runs.

**Month 6-12: Type II Observation Period**
- Live the controls daily.
- Collect evidence continuously (not last-minute scrambling).
- Respond to exceptions immediately.

**Month 12+: Type II Audit & Renewal**
- Auditor tests operating effectiveness.
- Receive Type II report.
- Renew annually.

### Common SOC 2 Control Families

| Control Family | Example Controls |
|----------------|-----------------|
| **Access Control** | MFA, RBAC, quarterly access reviews, principle of least privilege |
| **System Operations** | Change management, deployment approvals, environment separation |
| **Risk Management** | Vendor risk assessments, annual risk analysis, business continuity testing |
| **Monitoring** | Log aggregation, alerting, intrusion detection, SIEM |
| **Encryption** | AES-256 at rest, TLS 1.3 in transit, key rotation, HSM for signing keys |
| **HR / Hiring** | Background checks, security training, NDAs, termination procedures |
| **Physical Security** | Office access control, visitor logs, workstation security |

**Do's:**
- Start with a compliance platform — they automate 70% of the work.
- Document everything. If it's not documented, the auditor assumes it doesn't exist.
- Run the Type II observation period during your busiest season — proves controls under stress.
- Get board/CEO sign-off on policies — auditors will ask.

**Don'ts:**
- Do NOT treat SOC 2 as a one-time project — it's an annual commitment.
- Do NOT create policies you don't follow — auditors test operating effectiveness.
- Do NOT wait until you have an enterprise deal to start — it takes 6-12 months.

---

## 3. ISO 27001: The Global Standard

### What Is ISO 27001?

An internationally recognized **certification** for Information Security Management Systems (ISMS). Unlike SOC 2 (an attestation), ISO 27001 is a certificate you can display.

**Annex A Controls (114 controls in ISO 27001:2022):**
- Organizational controls (governance, policies, roles)
- People controls (screening, training, termination)
- Physical controls (perimeter, equipment, storage)
- Technological controls (crypto, logging, vulnerability management)

**ISO 27001 vs. SOC 2:**
| Factor | ISO 27001 | SOC 2 |
|--------|-----------|-------|
| Recognition | Global | Primarily US |
| Output | Public certificate | Confidential report |
| Scope | Broad ISMS | Specific to service organization |
| Cost | Higher ($30K-100K+) | Lower ($20K-50K) |
| Maintenance | 3-year cycle with surveillance audits | Annual renewal |

**Do's:**
- If you sell globally (EU, Asia, Middle East), ISO 27001 carries more weight than SOC 2 alone.
- Combine ISO 27001 and SOC 2 audits where possible — overlap is significant.

**Don'ts:**
- Do NOT get ISO 27001 just for the logo — maintain the ISMS or certification lapses.

---

## 4. GDPR / CCPA: Privacy Compliance

### GDPR (EU)

**Key Requirements:**
1. **Lawful Basis:** You must have a legal reason to process personal data (consent, contract, legal obligation, legitimate interest).
2. **Data Minimization:** Collect only what you need.
3. **Purpose Limitation:** Use data only for stated purposes.
4. **Storage Limitation:** Delete when no longer needed.
5. **Security:** Appropriate technical and organizational measures.
6. **Transparency:** Privacy policy, cookie notices, data processing agreements (DPAs).
7. **Individual Rights:** Right to access, rectification, erasure ("right to be forgotten"), portability, objection.
8. **Breach Notification:** Notify supervisory authority within 72 hours of discovery.
9. **DPO:** Data Protection Officer required if core activity involves large-scale monitoring or sensitive data.
10. **Cross-border Transfers:** SCCs (Standard Contractual Clauses) for data leaving EU.

**Technical Implementation:**
- Data mapping: What PII do you store, where, why, for how long?
- Consent management: Granular opt-in, easy opt-out.
- Automated data deletion workflows.
- Encryption of PII at rest and in transit.
- Pseudonymization / anonymization where possible.
- Privacy by design and default.

### CCPA/CPRA (California)

- Right to know what personal information is collected.
- Right to delete personal information.
- Right to opt-out of sale/sharing of personal information.
- Right to non-discrimination for exercising rights.
- "Do Not Sell My Personal Information" link required.

**Do's:**
- Have a privacy policy that actually describes your data practices.
- Implement automated data export and deletion workflows.
- Sign DPAs with every enterprise customer.
- Document your lawful basis for every data processing activity.

**Don'ts:**
- Do NOT rely on "we're a small startup" — GDPR applies based on user location, not company size.
- Do NOT bury opt-out links — they must be as prominent as opt-in.
- Do NOT forget to update subprocessors list when adding new vendors.

---

## 5. Penetration Testing & Vulnerability Management

### Penetration Testing Types

| Type | Frequency | Scope | Cost |
|------|-----------|-------|------|
| **External Network** | Annually | Public-facing infrastructure | $5K-15K |
| **Web Application** | Annually + major releases | Your SaaS application | $10K-40K |
| **API** | Annually + major releases | REST/GraphQL endpoints | $5K-20K |
| **Mobile** | Annually | iOS/Android apps | $10K-30K |
| **Social Engineering** | Annually | Phishing, pretexting | $3K-10K |
| **Red Team** | Every 2 years | Full-spectrum attack simulation | $50K-200K |

### OWASP ASVS (Application Security Verification Standard)

ASVS defines what a secure application must do. Version 5.0 (May 2025) has ~350 requirements across 17 chapters.

**Levels:**
| Level | Description | Appropriate For |
|-------|-------------|---------------|
| **L1** | Opportunistic — basic protection against easily discoverable vulnerabilities | Low-risk internal apps |
| **L2** | Standard — most applications handling sensitive data | **Most SaaS products** |
| **L3** | Advanced — high-value, high-assurance, critical infrastructure | Banking, healthcare, defense |

**Key ASVS Level 2 Requirements:**
- V1: Architecture, design, and threat modeling
- V2: Authentication (secure password storage, MFA, session management)
- V3: Session management (secure tokens, expiration, rotation)
- V4: Access control (RBAC, authorization checks, insecure direct object reference prevention)
- V5: Validation, sanitization, and encoding (input validation, output encoding, SQL injection prevention)
- V6: Stored cryptography (key management, algorithm selection)
- V7: Error handling and logging (no information leakage, secure logging)
- V8: Data protection (encryption, sensitive data handling)
- V9: Communications (TLS, certificate pinning)
- V10: Malicious code (dependency scanning, supply chain)
- V11: Business logic (anti-automation, rate limiting, integrity checks)
- V12: File and resources (upload validation, path traversal prevention)
- V13: API and web service (authentication, input validation, rate limiting)
- V14: Configuration (secure defaults, unnecessary features disabled)

**Do's:**
- Conduct annual penetration tests by an independent third party.
- Fix all Critical and High findings within 30 days.
- Perform vulnerability scanning weekly (automated) + quarterly (manual).
- Include ASVS Level 2 in your security requirements for every new feature.
- Maintain a vulnerability disclosure program (bug bounty or responsible disclosure).

**Don'ts:**
- Do NOT skip pen testing because "we use a secure framework" — frameworks have vulnerabilities too.
- Do NOT ignore Medium findings — they chain together into High exploits.
- Do NOT let developers mark their own bugs as "not exploitable."
- Do NOT publish pen test reports publicly — share under NDA only.

---

## 6. Security Questionnaire Automation

Enterprise customers send vendor security questionnaires (VSQs) like:
- VSAQ (Google)
- CAIQ (Cloud Security Alliance)
- SIG (Shared Assessments)
- Custom Excel with 200+ questions

**Automation Strategy:**
1. Build a "security answers" knowledge base.
2. Map each question to evidence (policy doc, screenshot, pen test report, SOC 2 control).
3. Use AI or compliance platforms to auto-fill responses.
4. Have a security engineer review before sending.

**Do's:**
- Maintain answers in a shared repository (Notion, Confluence, custom app).
- Update answers quarterly as controls evolve.
- Pre-emptively publish a security whitepaper to reduce questionnaire volume.

**Don'ts:**
- Do NOT copy-paste old answers without verifying they're still accurate.
- Do NOT make claims you can't back with evidence.

---

## 7. Maturity Checklist

| Capability | Stage 1 | Stage 2 | Stage 3 | Stage 4 |
|-----------|---------|---------|---------|---------|
| Security policy documentation | ❌ | ⚠️ | ✅ | ✅ |
| Vulnerability scanning (automated) | ❌ | ✅ | ✅ | ✅ |
| Annual penetration testing | ❌ | ❌ | ✅ | ✅ |
| SOC 2 Type I | ❌ | ❌ | ✅ | ✅ |
| SOC 2 Type II | ❌ | ❌ | ❌ | ✅ |
| ISO 27001 certified | ❌ | ❌ | ❌ | ✅ |
| GDPR compliance program | ❌ | ⚠️ | ✅ | ✅ |
| Privacy policy + DPA | ❌ | ✅ | ✅ | ✅ |
| Bug bounty / disclosure program | ❌ | ❌ | ⚠️ | ✅ |
| Vendor risk management | ❌ | ❌ | ✅ | ✅ |
| Employee security training | ❌ | ✅ | ✅ | ✅ |
| Incident response plan tested | ❌ | ❌ | ⚠️ | ✅ |

---

*Sources: Promise Legal SOC 2 Roadmap, Sprinto Compliance Standards, OWASP ASVS 5.0, Astra Security Pen Testing, Security Boulevard SSO Compliance, FADOS V4 SecurityAudit + ComplianceRiskReviewer personas.*
