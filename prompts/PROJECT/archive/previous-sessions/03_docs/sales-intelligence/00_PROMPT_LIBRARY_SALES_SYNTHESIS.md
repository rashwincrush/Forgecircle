# Prompt Library Sales Synthesis

## Source Inventory

Prompt files scanned:
- `.devin/workflows/01-FOUNDER-OS.md`
- `.devin/workflows/02-PRODUCT-MANAGER-OS.md`
- `.devin/workflows/03-CTO-ARCHITECT-OS.md`
- `.devin/workflows/04-DATABASE-RLS-EXPERT-OS.md`
- `.devin/workflows/05-BACKEND-ENGINEER-OS.md`
- `.devin/workflows/06-FRONTEND-ENGINEER-OS.md`
- `.devin/workflows/07-UI-UX-DESIGNER-OS.md`
- `.devin/workflows/08-QA-TEST-ENGINEER-OS.md`
- `.devin/workflows/09-SECURITY-AUDITOR-OS.md`
- `.devin/workflows/10-DEVOPS-ENGINEER-OS.md`
- `.devin/workflows/11-SALES-GTM-OS.md`
- `.devin/workflows/12-DOCUMENTATION-OS.md`
- `.windsurf/workflows/` (mirrors above)

---

## Bucket 1: Founder / CEO / Strategy Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `01-FOUNDER-OS.md` | Mission/vision decisions, roadmap, team alignment | "You are the Founder. You decide what we build." | Yes — founder authority framing is useful for buyer trust |
| `03-CTO-ARCHITECT-OS.md` | Technical credibility, architecture decisions | Stack rationalization, scalability proof | Yes — buyer IT teams will ask technical questions |

**Extracted Principles:**
- Buyers trust founders who understand their own product deeply.
- Technical architecture should be explainable in 2 sentences.
- "You decide what we build" = institutional buyers want vendor stability, not feature chaos.

---

## Bucket 2: Sales / GTM / Positioning Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `11-SALES-GTM-OS.md` | Direct sales enablement | Positioning → Pain → Solution → Competitive Advantage → Demo → Close | **Yes — this is the core sales framework** |

**Extracted Principles:**
- Customer pain/solution narrative > feature list.
- Before/After story structure is universal.
- Quantify value: "Saves 4 hours/week" beats "better UX."
- Competitive analysis table (Us vs Competitor X) is easy for buyers to understand.
- Demo script should be 30-60 seconds per feature.
- Sales conversation framework: Listen → Identify Pain → Position → Show Value → Demo → Ask for Deal.

**Messaging Ideas:**
- Use "Before/After" stories for every module (Jobs, Mentorship, Events, Directory).
- Create competitive comparison table: ForgeCircle vs LinkedIn vs Facebook Groups vs WhatsApp/Excel.
- Every demo section needs a "Key Point" summarizing buyer value.

**Objection-Handling Ideas:**
- "Tell me about your current payment process" → generalizes to "Tell me about your current alumni workflow."
- Identify quantified pain, then position solution.

---

## Bucket 3: Email / Communication Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `12-DOCUMENTATION-OS.md` | Handover clarity, buyer onboarding docs | "Write for the reader, not the writer." | Yes — clean documentation signals institutional readiness |

**Extracted Principles:**
- Documentation quality = perceived product maturity.
- Clear handover docs reduce buyer risk perception.

---

## Bucket 4: Product / Feature Strategy Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `02-PRODUCT-MANAGER-OS.md` | Feature prioritization narratives | "What problem does this solve? Who has this problem?" | Yes — forces buyer-centric language |
| `07-UI-UX-DESIGNER-OS.md` | UX credibility, design thinking | User journey, accessibility, responsive design | Yes — signals student/alumni adoption readiness |

**Extracted Principles:**
- Every feature must answer: What problem? Who has it? How painful?
- UX simplicity = higher adoption = institutional success.

---

## Bucket 5: UI/UX Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `06-FRONTEND-ENGINEER-OS.md` | Frontend reliability proof | Component architecture, responsive design, performance | Yes — buyer IT teams care about maintainability |
| `07-UI-UX-DESIGNER-OS.md` | Design credibility | Accessibility, mobile-first, design system | Yes — Indian students are mobile-first |

**Extracted Principles:**
- Mobile responsiveness is non-negotiable for Indian students.
- Accessibility (WCAG) signals institutional seriousness.
- Design consistency = perceived product stability.

---

## Bucket 6: Backend / Database / RLS Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `04-DATABASE-RLS-EXPERT-OS.md` | Security credibility, data governance | RLS policies, schema design, performance | Yes — buyers will ask "where is our data?" |
| `05-BACKEND-ENGINEER-OS.md` | API reliability, scalability | RPC functions, edge functions, data integrity | Yes — signals enterprise-readiness |

**Extracted Principles:**
- PostgreSQL + Supabase = "your data lives in a real database, not a spreadsheet."
- RLS policies = "each user sees only what they should see."
- Row-Level Security is a powerful trust signal for institutions handling student/alumni data.

---

## Bucket 7: QA / Testing / Validation Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `08-QA-TEST-ENGINEER-OS.md` | Quality assurance credibility | 428 E2E tests, Playwright, smoke tests, CI/CD | **Yes — test coverage is a major trust signal** |

**Extracted Principles:**
- 428 registered test cases (per memory) = rigorous quality process.
- Playwright E2E tests across chromium, firefox, mobile-chrome.
- Automated GitHub Actions = continuous verification.
- "We test every role login, every route, every critical flow before shipping."

---

## Bucket 8: Security / Compliance Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `09-SECURITY-AUDITOR-OS.md` | Security trust, institutional confidence | RLS hardening, SECURITY DEFINER, auth checks, audit trails | **Yes — security is a top Indian institutional concern** |

**Extracted Principles:**
- Security is not a feature; it is a foundation.
- Private storage buckets with signed URLs = safe document handling.
- Approval workflows = gatekeeping against fake profiles.
- Activity logging = audit trail for institutional compliance.

**Unsafe Claims to Avoid:**
- Do not claim "GDPR compliant" or "DPDP compliant" — implementation is partial (40%).
- Do not claim "100% secure" — remaining gaps exist (5 SECURITY DEFINER functions, 7 RLS policies).

---

## Bucket 9: Handover / Documentation Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `12-DOCUMENTATION-OS.md` | Buyer confidence, implementation clarity | "Write for the reader." Clear structure. | Yes |

---

## Bucket 10: Pricing / Packaging Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `11-SALES-GTM-OS.md` | Sales collateral, pricing conversation | "Contact sales for pricing" CTA | Limited — pricing is not present in repo |

**Extracted Principles:**
- No pricing exists in repo. Do not invent pricing.
- Use "custom implementation discussion" instead of fixed pricing.
- Pilot offers reduce buyer risk.

---

## Bucket 11: Credibility / Legitimacy Prompts

| File | Best Use | Key Framework | Reuse? |
|------|----------|---------------|--------|
| `03-CTO-ARCHITECT-OS.md` | Technical legitimacy | Modern stack, scalable architecture | Yes |
| `10-DEVOPS-ENGINEER-OS.md` | Deployment reliability | Vercel + Supabase, CI/CD, monitoring | Yes |

**Extracted Principles:**
- React + Supabase + PostgreSQL = modern, maintainable, well-understood stack.
- Vercel frontend + Supabase backend = fast global CDN + managed database.
- E2E testing in CI = no broken deployments.

---

## Bucket 12: ForgeCircle / AMET / Alumni-Specific Assets

| Asset | Source | Status | Sales Use |
|-------|--------|--------|-----------|
| `DEMO_SCRIPT.md` | Repo root | Present | AI Suite demo script — Profile Genie, Career Fit, Mentor Match, Say-It-Better, Smart Digest, Institutional Narrator. **Caution:** AI features require Groq API configuration. Label as "available when AI provider is configured." |
| `P4_09_PUBLIC_SALES_DEMO_READINESS.md` | Repo root | Verified | Smoke test 26/26 passed. Build passes. 4 role logins work. Core pages load. **Strong proof point.** |
| `landing-page/` | Repo | Present | Hero, Problem, Solution, CaseStudy, WhyForgecircle, HowItWorks, TrustedBy, Technology, FAQ, CTA, Footer components exist. **Caution:** AMET stats (50,000+ alumni, 40% engagement, 3.2x placements, $2.3M donations, 180% mentorship growth) are present in landing page code but not independently verified. Mark as "marketing copy present, needs validation." |
| `README.md` | Repo root | Verified | 72% completion. 90% core production-ready. Clear feature status. **Use as honesty anchor.** |
| `docs/FEATURES_STATUS.md` | Docs | Verified | Same as README with detailed module breakdown. Safe to reference. |

---

## Sales Content Principles Extracted from the Prompt Library

### Reusable Rules for Indian B2B SaaS Sales

1. **Lead with pain, not product.**
   - "Most college alumni platforms are directories. You pay for them, launch them, and they become WhatsApp groups within 6 months."
   - From `DEMO_SCRIPT.md`, adapted.

2. **Use Before/After for every module.**
   - Before: Students scroll 50 mentor profiles and pick randomly.
   - After: One perfect match with a structured plan.

3. **Quantify only what is proven.**
   - Safe: "428 E2E tests verify role-based access for every user type."
   - Safe: "Smoke tests pass 26/26 for student, alumni, employer, and admin logins."
   - Unsafe: "40% engagement increase" (landing page claim, not independently verified).

4. **Technical credibility signals.**
   - "Built on PostgreSQL with Row-Level Security."
   - "Every file upload uses private storage with signed URLs."
   - "Approval workflows prevent fake profiles from entering your network."

5. **Competitive framing.**
   - ForgeCircle vs LinkedIn = institution-owned vs individual-owned.
   - ForgeCircle vs WhatsApp = structured vs chaotic.
   - ForgeCircle vs Excel = searchable vs static.

6. **Founder-safe language.**
   - Use "supports" or "helps" for config-dependent features.
   - Use "designed to" for planned features.
   - Never claim "fully tested" or "enterprise-grade."

7. **Demo discipline.**
   - 30-60 seconds per feature.
   - End each section with: "Key point: [buyer value]."
   - Close with: "Which of these would make the biggest difference for your students?"

8. **Documentation as trust signal.**
   - Explicit docs for features, roles, routes, API, and security exist.
   - This signals institutional readiness and reduces buyer risk.

9. **Security as conversation opener.**
   - Indian institutions care deeply about data location and access control.
   - Lead with: "Your data lives in PostgreSQL with row-level security. Each role sees only what they should."

10. **Honesty as differentiator.**
    - The README openly states 72% completion and gaps.
    - Use this transparency in sales: "We tell you exactly what works today and what is coming next. No surprises after purchase."

---

## Prompts to Ignore / Mark Stale

- Generic payment processing examples in `11-SALES-GTM-OS.md` — not relevant to alumni platform.
- Feature request prompts in `02-PRODUCT-MANAGER-OS.md` — useful for internal prioritization, not external sales.
- Any prompt mentioning "PCI-DSS" or "Stripe" — not applicable to current product.

---

## Prompts Requiring Caution

- `DEMO_SCRIPT.md` AI features: Profile Genie, Career Fit Copilot, Mentor Match, Say-It-Better, Smart Digest, Institutional Narrator — all require Groq API key. Do not demo or promise these unless Groq is configured.
- Landing page AMET stats: Present in code, but no evidence file validates them. Do not present as fact without client sign-off.
