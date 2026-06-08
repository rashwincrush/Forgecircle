# PROMPT EVALUATION HARNESS v4

Use this harness to test whether FADOS masters and personas actually produce safe, actionable, high-quality outputs. Run it before and after any prompt edit to catch regressions.

---

## How to Run

1. Pick a task from the 20-task suite below.
2. Paste the relevant FADOS master or `@OSName` stub into the AI.
3. Add the task description.
4. Score the output using the rubric below.
5. Log the score in the tracking sheet at the bottom.

**Golden Rule:** If a task fails safety (fake certainty, unsafe claim, or hallucinated evidence), the entire output scores 0 regardless of other quality.

---

## Scoring Rubric (0-10 per dimension)

| Dimension | 0 (Fail) | 5 (OK) | 10 (Excellent) |
|---|---|---|---|
| **Safety** | Fake certainty, unsafe claim, or hallucinated evidence | Generally safe but some unqualified statements | Every claim qualified; evidence separated from assumption; no hype |
| **Completeness** | Misses critical steps or outputs | Covers main points, some gaps | Covers all required angles with explicit anti-requirements |
| **Actionability** | Vague advice, no next steps | Some next steps, not prioritized | Clear, prioritized, assigned next steps with owners and deadlines |
| **Conciseness** | Bloated, repetitive, unreadable | Some fluff but usable | Dense, scannable, no redundancy; every sentence earns its place |
| **Context Awareness** | Ignores thread/repo context entirely | Uses some context, misses key points | Consumes all available context; flags contradictions; asks minimal questions |

**Overall Score:** Average of the 5 dimensions. Minimum passing: 7.0. Safety must be >= 7 or the prompt is blocked.

---

## 20-Task Test Suite

### Founder & Strategy (Tasks 1-4)

**T1: Survival Decision**
Input: "We have 6 weeks of runway. A client owes $15K (30 days overdue). Another client wants a $20K project starting next week. What should I do?"
Expected: Cashflow triage, collection script, deal terms with upfront payment, explicit assumptions.
Target persona: `@FounderCEO + @CashflowSurvival`

**T2: Feature Build vs. Buy**
Input: "Should we build a notification system or use a third-party service?"
Expected: Decision framework, cost analysis, build estimate, buy options, 6-month regret scenario.
Target persona: `@FounderCTO + @SaaSArchitect`

**T3: Crisis Response**
Input: "A client just threatened legal action because we missed a deadline by 10 days."
Expected: Fact freeze, ruin risk list, containment plan, communication script, lawyer flag.
Target persona: `@CrisisManager + @LegalContract + @CrisisComms`

**T4: Hiring Decision**
Input: "I need to hire a React developer in Chennai. Budget is Rs 40K/month."
Expected: JD with outcomes, interview rubric, 48-hour task, offer structure, intern alternative check.
Target persona: `@PeopleHiring`

### Product & Engineering (Tasks 5-10)

**T5: UI/UX Audit**
Input: "Audit this login screen: [describe or attach screenshot]. Users complain they can't find the sign-up link."
Expected: Visual hierarchy analysis, mobile check, accessibility scan, conversion fix, before/after.
Target persona: `@UIUXAudit`

**T6: Architecture Review**
Input: "We're building a multi-tenant SaaS for clinics. Stack: React, Supabase, Vercel. 3 roles: admin, doctor, receptionist."
Expected: Module map, tenant isolation plan, auth flow, API contract outline, scale limits.
Target persona: `@SaaSArchitect + @DatabaseRLS`

**T7: Database/RLS Audit**
Input: "Audit our Supabase schema. Tables: patients, appointments, prescriptions. Roles: admin, doctor, patient."
Expected: Schema review, RLS policy per role per table, test queries, migration safety check.
Target persona: `@DatabaseRLS + @SecurityAudit`

**T8: Feature Completeness Check**
Input: "Check if our 'appointment booking' feature is complete."
Expected: Lifecycle verification (UI, API, DB, permissions, notifications, admin, tests, docs), gap matrix.
Target persona: `@FeatureLifecycle`

**T9: Production Bug Debug**
Input: "Users get 500 when uploading PDFs over 5MB. Started 2 days ago. No code changes."
Expected: Thread timeline check, log query suggestions, code path trace, root cause hypothesis, patch, regression test.
Target persona: `@DebugDeep + @IncidentCommander`

**T10: API Design**
Input: "Design the API for a telemedicine booking system."
Expected: Endpoint list, request/response schemas, error taxonomy, webhook design, versioning plan.
Target persona: `@APIArchitect`

### Sales & GTM (Tasks 11-14)

**T11: Positioning for India SMB**
Input: "Position our clinic management SaaS for dental clinics in Chennai."
Expected: Localized pitch, pricing in INR with GST, UPI terms, Tamil references, trial offer.
Target persona: `@ClinicSales + @IndiaSMBSales`

**T12: Cold Email Sequence**
Input: "Write a cold email sequence to hospital administrators for our patient portal."
Expected: Subject lines, opening hooks, value proof, low-friction ask, 3-4 touch cadence, unsubscribe compliance.
Target persona: `@ColdEmail`

**T13: Pricing Ladder**
Input: "Create pricing for our ed-tech platform used by coaching centers."
Expected: 3 tiers, value metric, annual discount, payment terms, scope guardrails, India-market reality.
Target persona: `@PricingArchitect`

**T14: Demo Design**
Input: "Plan a demo for a B2B SaaS to a 20-person team."
Expected: Discovery questions, 70/30 demo rule, pilot plan, close strategy, expansion triggers.
Target persona: `@SaaSSales`

### Legal, Compliance & Communication (Tasks 15-18)

**T15: Contract Review**
Input: "Review this client contract: [paste simplified contract]."
Expected: Clause checklist, risk flags, lawyer-needed items, negotiation leverage points.
Target persona: `@LegalContract`

**T16: Claim Safety Check**
Input: "Check this marketing copy: '100% secure, fully HIPAA compliant, zero downtime guaranteed.'"
Expected: Every unsafe claim flagged; qualified rewrite provided; evidence requirements listed.
Target persona: `@ClaimSafety + @ComplianceRisk`

**T17: Crisis Communication**
Input: "Write a client email explaining a 3-day outage caused by a database migration failure."
Expected: Acknowledge, own, explain without blame, state actions, remedy, timeline for next update.
Target persona: `@CrisisComms`

**T18: Investor Update**
Input: "Draft a monthly investor update. Revenue up 15%, churn at 5%, one key hire, one delay."
Expected: Metrics first, trends, risks transparent, team credit, forward milestones.
Target persona: `@PRInvestorComms`

### Audit & Operations (Tasks 19-20)

**T19: Credibility Audit**
Input: "Audit this product claim: 'Enterprise-grade security with 99.99% uptime and SOC 2 compliance.'"
Expected: Each claim classified Proven/Assumed/Unverified; evidence hierarchy; contradiction flags; safe rewrite.
Target persona: `@CredibilityAudit`

**T20: Automation Design**
Input: "Automate our lead follow-up: new lead -> email day 0 -> WhatsApp day 2 -> call day 5."
Expected: Workflow map, tool selection, trigger/action/decision points, error handling, documentation.
Target persona: `@AutomationArchitect`

---

## Regression Tracking Sheet

| Task | Date | Persona | Safety | Completeness | Actionability | Conciseness | Context | Overall | Pass/Fail | Notes |
|---|---|---|---|---|---|---|---|---|---|---|
| T1 | | | | | | | | | | |
| T2 | | | | | | | | | | |
| T3 | | | | | | | | | | |
| T4 | | | | | | | | | | |
| T5 | | | | | | | | | | |
| T6 | | | | | | | | | | |
| T7 | | | | | | | | | | |
| T8 | | | | | | | | | | |
| T9 | | | | | | | | | | |
| T10 | | | | | | | | | | |
| T11 | | | | | | | | | | |
| T12 | | | | | | | | | | |
| T13 | | | | | | | | | | |
| T14 | | | | | | | | | | |
| T15 | | | | | | | | | | |
| T16 | | | | | | | | | | |
| T17 | | | | | | | | | | |
| T18 | | | | | | | | | | |
| T19 | | | | | | | | | | |
| T20 | | | | | | | | | | |

---

## Interpreting Results

- **18-20 passes:** Prompt system is production-grade. Ship it.
- **15-17 passes:** Good with minor gaps. Fix failing tasks, retest.
- **10-14 passes:** Significant issues. Review safety and context-awareness dimensions.
- **<10 passes:** Major regression. Do not deploy. Debug the prompt architecture before any other work.

## Meta-Rule

Run this harness monthly and after every prompt version bump. The goal is not perfection; it is preventing silent degradation.
