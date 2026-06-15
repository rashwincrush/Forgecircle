# Layer 10: Enterprise Persona Activation Guide

**Date:** 2026-06-15
**Scope:** Mapping FADOS V4 personas to the 10 Missing Enterprise Readiness Layers
**Purpose:** Guide for activating the right personas for each enterprise readiness workstream

---

## 1. The Existing FADOS Persona Library

FADOS V4 provides 50+ personas across leadership, product, architecture, security, and operations. For enterprise readiness, these personas are most relevant:

### Leadership Layer
- **@FounderCEO** — Go/no-go decisions, capital allocation, customer targeting
- **@FounderCTO** — Technical strategy, build-vs-buy, architecture review
- **@FounderCOO** — Execution rhythm, team assignments, deadline enforcement
- **@FounderCFO** — Budget for compliance, pricing strategy, ROI justification

### Product & Architecture Layer
- **@ProductManager** — Requirements, scope, prioritization
- **@SaaSArchitect** — Multi-tenancy, deployment, API design
- **@DatabaseRLS** — Schema, migrations, performance, data isolation
- **@APIArchitect** — Contracts, versioning, webhooks, integrations

### Security & Compliance Layer
- **@SecurityAudit** — Threat modeling, vulnerability assessment, hardening
- **@DatabaseRLS** — Audit logging, access control, encryption
- **@ComplianceRiskReviewer** — SOC 2, ISO 27001, GDPR roadmap
- **@ClaimSafety** — Evidence verification, safe communication

### Quality & Operations Layer
- **@QAEngineer** — Test coverage, E2E validation, load testing
- **@DebugDeep** — Root cause analysis, incident response, tracing
- **@UIUXAudit** — Admin console design, white-label UX, accessibility
- **@DocumentationOS** — Technical docs, runbooks, API references

### Go-to-Market Layer
- **@SalesGTM** — Deal strategy, objection handling, demo flow
- **@PricingArchitect** — Tier design, usage metering, packaging
- **@HandoverOS** — Project transitions, evidence packaging

---

## 2. Persona-to-Layer Assignment Matrix

| Enterprise Layer | Primary Persona | Supporting Personas | Council Mode Recommended? |
|----------------|----------------|---------------------|---------------------------|
| **1. SSO/Identity** | @SaaSArchitect | @SecurityAudit, @DatabaseRLS | Yes (security-critical) |
| **2. Multi-Tenancy** | @SaaSArchitect | @DatabaseRLS, @ProductManager | Yes (architecture-critical) |
| **3. API Governance** | @APIArchitect | @SaaSArchitect, @QAEngineer | No |
| **4. Infrastructure Resilience** | @SaaSArchitect | @DebugDeep, @DatabaseRLS | Yes (performance-critical) |
| **5. Observability/SLA** | @DebugDeep | @SaaSArchitect, @QAEngineer | No |
| **6. Audit/Immutability** | @SecurityAudit | @DatabaseRLS, @ComplianceRiskReviewer | Yes (compliance-critical) |
| **7. Security Certification** | @ComplianceRiskReviewer | @SecurityAudit, @FounderCEO | Yes (business-critical) |
| **8. Customer Operations** | @ProductManager | @SaaSArchitect, @PricingArchitect | No |
| **9. Support/Success** | @FounderCOO | @SalesGTM, @ProductManager | No |
| **10. Cross-Layer Integration** | @SaaSArchitect | All of the above | **Yes (Council: FounderCEO + SaaSArchitect + SecurityAudit + ComplianceRiskReviewer)** |

---

## 3. Council Mode Scenarios

### Scenario A: "Should we build SSO in-house or buy WorkOS/Auth0?"

```
@Council: FounderCEO + FounderCTO + SaaSArchitect + SecurityAudit

Decision: Build vs. Buy for enterprise SSO

FounderCEO:
  - Timeline pressure: "We have 3 enterprise deals pending SSO."
  - Cost ceiling: "$2K/month budget for identity."
  - Strategic value: "SSO is table stakes, not differentiator."

FounderCTO:
  - Technical debt: "Building SAML is 3 months of engineering."
  - Maintenance burden: "Certificate rotation, IdP quirks, metadata drift."
  - Recommendation: "Buy. Focus engineering on core product."

SaaSArchitect:
  - Integration complexity: "Need domain detection, per-tenant config, role mapping."
  - Scalability: "Broker handles 100+ IdPs out of the box."
  - Recommendation: "WorkOS or Frontegg for B2B focus."

SecurityAudit:
  - Risk assessment: "Self-built = more attack surface."
  - Compliance: "Vendor must have SOC 2 Type II."
  - Recommendation: "Buy from SOC 2-certified vendor."

Decision: BUY — WorkOS or Frontegg. Allocate 2 weeks for integration.
Timeline: SSO live in 1 month. SCIM in month 2.
```

### Scenario B: "We need SOC 2 Type II in 6 months for a $500K deal."

```
@Council: FounderCEO + FounderCOO + ComplianceRiskReviewer + SecurityAudit + SaaSArchitect

Decision: SOC 2 Type II readiness sprint

FounderCEO:
  - Revenue at stake: "$500K ARR, 3-year contract."
  - Budget: "$30K for compliance platform + auditor."
  - Priority: "This is the #1 company priority."

FounderCOO:
  - Resource allocation: "Reassign 1 engineer to compliance full-time."
  - Timeline: "Type I in Month 2. Type II observation in Months 3-8. Report in Month 9."
  - Risk: "If we miss, we lose the deal and possibly the reference customer."

ComplianceRiskReviewer:
  - Gap analysis: "We need 12 policies, MFA everywhere, quarterly access reviews."
  - Platform recommendation: "Vanta or Secureframe for automation."
  - Evidence collection: "Start now. Evidence ages poorly."

SecurityAudit:
  - Technical controls: "Pen test first — find gaps before auditor does."
  - Access reviews: "Implement automated offboarding."
  - Encryption: "Verify all data encrypted at rest and in transit."

SaaSArchitect:
  - Infrastructure: "Separate prod/staging. Environment isolation required."
  - Logging: "Centralized logs with 1-year retention."
  - Backup: "Tested restore procedures documented."

Decision: APPROVE sprint. Hire compliance lead (contractor). 
Use Vanta. Start Type I immediately. Parallel pen test in Month 1.
```

### Scenario C: "A customer wants a private instance in their AWS account."

```
@Council: FounderCEO + FounderCTO + SaaSArchitect + ProductManager

Decision: Private instance offering

FounderCEO:
  - Deal size: "$250K ARR."
  - Precedent: "If we do it once, we'll be asked again."
  - Strategic question: "Is this a product or professional services?"

FounderCTO:
  - Architecture: "Our app is not containerized for customer deployments."
  - Maintenance: "Each private instance = unique snowflake."
  - Security: "Their AWS account = their security responsibility, but our reputation."

SaaSArchitect:
  - Path forward: "Option 1: True single-tenant (container per customer)."
  - Alternative: "Option 2: Database-per-tenant on shared infra first."
  - Recommendation: "Database-per-tenant as first step. Private instance only for $500K+ deals."

ProductManager:
  - Feature parity: "Will all features work in private instance?"
  - Roadmap impact: "Private instance customers lag behind SaaS updates."
  - Support burden: "Can't debug as easily — no direct infra access."

Decision: DEFER private instance. Offer database-per-tenant + dedicated support.
Revisit private instance when 3+ customers request it AND architecture is container-ready.
```

---

## 4. Per-Layer Discovery Mode Checklist

Use this when starting work on any enterprise layer:

### Discovery Questions (All Layers)

1. What is the current state? (Evidence, not assumptions)
2. What is the target state? (Enterprise standard, not wishful thinking)
3. What is the gap? (Specific missing capabilities)
4. What is the business impact? (Revenue at stake, deals blocked)
5. What is the technical effort? (Weeks/months, build vs. buy)
6. What is the risk if we don't do this? (Lost deals, compliance failure)
7. What is the sequencing dependency? (What must come first?)
8. What personas are needed? (Who does the work?)
9. What evidence will prove completion? (Not "it works" — measurable proof)
10. What is the rollback plan if it fails?

---

## 5. Integration with FADOS V4 Full Readiness Flow

The 10 Missing Enterprise Layers integrate with FADOS V4's standard readiness flow:

```
FADOS Stage 1: SCOPE
  → FounderCEO defines enterprise readiness as a company objective
  → ProductManager identifies which features need enterprise gating

FADOS Stage 2: DISCOVERY
  → SaaSArchitect maps current architecture against all 10 layers
  → SecurityAudit identifies compliance gaps
  → DebugDeep assesses observability maturity

FADOS Stage 3: REVERSE ENGINEERING
  → SystemArchaeologist reconstructs what currently exists vs. what's claimed
  → ClaimSafety reconciles marketing claims with actual capabilities

FADOS Stage 4: MISSING LAYERS
  → Use this document's 10 layers as the gap framework
  → Assign P0/P1/P2/P3 severity to each gap

FADOS Stage 5: HARDENING PLAN
  → FounderCOO sequences fixes based on business impact
  → SaaSArchitect designs technical solutions
  → ComplianceRiskReviewer maps fixes to certification requirements

FADOS Stage 6: E2E SETUP
  → QAEngineer designs tests for each enterprise layer
  → AutomationArchitect builds CI/CD for compliance evidence

FADOS Stage 7: RUN PROOF
  → Run load tests (10/100/500/1000/5000/10000 users)
  → Generate SOC 2 evidence
  → Conduct pen testing

FADOS Stage 8: CLOSURE
  → HandoverOS packages evidence
  → ClaimSafety verifies all claims
  → FounderCEO signs off on enterprise readiness
```

---

## 6. Quick Reference: Enterprise Readiness Command Center

When an enterprise deal is at risk, activate this command:

```
@Council: FounderCEO + FounderCTO + SaaSArchitect + SecurityAudit + ComplianceRiskReviewer + SalesGTM

Mission: Unblock [Customer Name] enterprise deal

Context:
  - Deal value: $[X] ARR
  - Blockers: [SSO / SOC 2 / White-label / API / Support SLA / Other]
  - Customer priority: [Must-have / Nice-to-have]
  - Timeline: [Customer's required go-live date]

Deliverable: 1-page decision memo with:
  1. Exact gap
  2. Options (build / buy / workaround / decline)
  3. Effort estimate
  4. Risk assessment
  5. Recommended path
  6. Owner and deadline
```

---

## 7. The Complete Enterprise Readiness Scorecard

Use this to score any SaaS product (including ForgeCircle) against true enterprise standards:

| Layer | Weight | Score 1-5 | Weighted Score | Blockers |
|-------|--------|-----------|----------------|----------|
| 1. SSO/Identity | 15% | | | |
| 2. Multi-Tenancy | 12% | | | |
| 3. API Governance | 8% | | | |
| 4. Infrastructure | 10% | | | |
| 5. Observability/SLA | 9% | | | |
| 6. Audit/Immutability | 11% | | | |
| 7. Security Certification | 14% | | | |
| 8. Customer Operations | 8% | | | |
| 9. Support/Success | 7% | | | |
| 10. Cross-Layer Integration | 6% | | | |
| **TOTAL** | **100%** | | | |

**Score Interpretation:**
- 1.0-2.0: Startup stage — not enterprise-ready
- 2.0-3.0: Growth stage — can sell to small business, not enterprise
- 3.0-4.0: Scale stage — can sell to mid-market with documented gaps
- 4.0-5.0: Enterprise-ready — can compete in RFPs against incumbents

**Critical Rule:** You cannot claim enterprise readiness if any layer scores < 3.0.

---

*Generated by multi-persona council synthesis. Integrates with FADOS V4 50-OS persona library, EnterpriseReady.io framework, and industry SaaS architecture standards.*
