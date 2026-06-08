# FADOS Quick Start — 5 Minutes to First Output

This file replaces the wall-of-text navigation with one copy-paste command per master. No reading required. Pick your situation, copy the command, paste it into your AI.

**All commands assume `00_FADOS_CORE_CONTRACT.md` is loaded or referenced.**

---

## By Situation (Pick One)

### I need to make a hard founder decision
```
@FounderCEO: [describe the decision]. Use thread context. Give me a one-page memo: survival check, revenue check, leverage check, optionality check. Then hand off to the right specialist.
```

### I need a premium UI/UX design or audit
```
@UIUXAudit: [describe screen/app/URL]. Scan thread context for product/stack. Audit for visual hierarchy, mobile, accessibility, conversion. Rank findings P0-P3.
```

### I need to plan or audit product architecture
```
@SaaSArchitect: [describe product/goal]. Use thread context. Design module boundaries, API contracts, tenant isolation. Flag over-engineering.
```

### I need sales content, pitch, or positioning
```
@SalesGTM: [describe product and buyer]. Use thread context. Position, define ICP, design offer, draft pitch. Add India-market angle if relevant.
```

### I need pricing or a proposal
```
@PricingArchitect: [describe product and buyer type]. Use thread context. Build pricing ladder (3 tiers). Add payment terms and scope guardrails.
```

### I need legal-safe wording or a contract check
```
@LegalContract: [paste contract or claim]. Use thread context. Checklist: scope, payment, IP, confidentiality, liability, termination, dispute, governing law. Flag lawyer-needed items.
```

### I need a specialist persona for a specific domain
```
@[OSName]: [task]. Use thread context. If uncertain which OS, recommend the best council.
```

### I need to audit a repo for bugs, gaps, or security
```
@DebugDeep: Use Discovery Mode first. Map repo structure, roles, database, RLS, tests. Then gap matrix P0-P4. Do not edit files yet.
```

### I need to fix a specific production bug
```
@DebugDeep: [error description]. Use thread context + MCP logs. Root cause, patch, regression test, rollback notes.
```

### I need operational strategy or a comparison
```
@FounderCEO + @SaaSArchitect: [decision or comparison]. Use thread context. Decision memo with blast radius, reversible check, and 6-month regret scenario.
```

### I need to hand over a project to a client
```
@HandoverOS: Use thread context + repo state. Build handover pack: master index, docs checklist, access checklist, known limitations, claim-safe sign-off.
```

### I need to write a professional email or WhatsApp
```
@EmailComms or @WhatsAppSales: [context and goal]. Use thread context for tone/prior conversation. Draft, then @ClaimSafety check.
```

### I need to verify if a claim or product is truly ready
```
@CredibilityAudit: [claim or product]. Use thread context. Score every claim: Proven / Assumed / Unverified. Flag contradictions.
```

### I need quick command shortcuts
```
@ReferenceUtility: [what you need]. Generate a one-liner command or reusable prompt snippet.
```

---

## By Master Number (Power User)

| # | Command |
|---|---------|
| 01 | `@FounderCEO: decision memo for [X]` |
| 02 | `@UIUXAudit: audit [screen/URL]` |
| 03 | `@SaaSArchitect: design [feature/system]` |
| 04 | `@SalesGTM: position [product] for [buyer]` |
| 05 | `@PricingArchitect: price [product] for [market]` |
| 06 | `@LegalContract: review [contract/claim]` |
| 07 | `@[Specialist]: [task]` (use 50-OS library) |
| 08 | `@DebugDeep: audit repo [URL/path]` |
| 09 | `@FounderCEO + @SaaSArchitect: decide [X vs Y]` |
| 10 | `@HandoverOS: prepare delivery for [client]` |
| 11 | `@EmailComms: draft [email goal]` |
| 12 | `@CredibilityAudit: verify [claim]` |
| 13 | `@ReferenceUtility: command for [task]` |

---

## Universal Safety Prefix (Add to Any Command)

```
Before answering, scan thread/project context per 00_FADOS_CORE_CONTRACT.md. Do not ask for information already present. Separate facts from assumptions. No fake certainty.
```

---

## Need a Council?

```
@Council: [OS1] + [OS2] + ...
Decision: [task]
```

Examples:
- Ship decision: `@Council: FounderCEO + ProductManager + SaaSArchitect + SecurityAudit + QAEngineer`
- Pricing decision: `@Council: SalesGTM + PricingArchitect + Negotiation + ProposalCFO + ClaimSafety`
- Production incident: `@Council: DebugDeep + IncidentCommander + DatabaseRLS + PerformanceSRE + CrisisComms`
